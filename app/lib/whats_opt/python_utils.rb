# frozen_string_literal: true

require "open3"
require "json"

module WhatsOpt
  module PythonUtils
    PYTHON = APP_CONFIG["python_cmd"] || "python"

    class ArrayParseError < StandardError
    end

    # Python program parsing an array expression read from stdin.
    # The expression is never evaluated as code: it is parsed with ast and only
    # a strict subset (numbers, lists/tuples, basic arithmetic, a few numpy
    # constructors) is interpreted.
    PARSE_ARRAY_SCRIPT = <<~'PYTHON'
      import ast, json, math, sys
      import numpy as np

      MAX_SIZE = 100000
      MAX_EXPONENT = 64

      class Invalid(Exception):
          pass

      def check_size(n):
          if not (0 <= n <= MAX_SIZE):
              raise Invalid("array too large (max %d elements)" % MAX_SIZE)

      def as_int(v):
          if isinstance(v, (int, np.integer)) and not isinstance(v, bool):
              return int(v)
          raise Invalid("integer expected")

      def as_shape(v):
          if isinstance(v, (list, tuple)):
              shape = [as_int(d) for d in v]
          else:
              shape = [as_int(v)]
          size = 1
          for d in shape:
              if d < 0:
                  raise Invalid("negative dimension")
              size *= d
              check_size(size)
          return tuple(shape)

      def as_num(v):
          if isinstance(v, (int, float, np.integer, np.floating)) and not isinstance(v, bool):
              return v
          raise Invalid("number expected")

      def np_array(*args):
          if len(args) != 1:
              raise Invalid("np.array expects one argument")
          a = np.asarray(args[0], dtype=float)
          check_size(a.size)
          return a

      def np_ones(*args):
          if len(args) != 1:
              raise Invalid("np.ones expects one argument")
          return np.ones(as_shape(args[0]))

      def np_zeros(*args):
          if len(args) != 1:
              raise Invalid("np.zeros expects one argument")
          return np.zeros(as_shape(args[0]))

      def np_full(*args):
          if len(args) != 2:
              raise Invalid("np.full expects two arguments")
          return np.full(as_shape(args[0]), float(as_num(args[1])))

      def np_linspace(*args):
          if len(args) not in (2, 3):
              raise Invalid("np.linspace expects two or three arguments")
          num = as_int(args[2]) if len(args) == 3 else 50
          check_size(num)
          return np.linspace(float(as_num(args[0])), float(as_num(args[1])), num)

      def np_arange(*args):
          if not 1 <= len(args) <= 3:
              raise Invalid("np.arange expects one to three arguments")
          vals = [float(as_num(a)) for a in args]
          start, stop, step = (0.0, vals[0], 1.0) if len(vals) == 1 else (vals + [1.0])[:3]
          if step == 0 or not all(math.isfinite(x) for x in (start, stop, step)):
              raise Invalid("invalid np.arange arguments")
          check_size(max(0, math.ceil((stop - start) / step)))
          return np.arange(start, stop, step)

      def np_eye(*args):
          if len(args) != 1:
              raise Invalid("np.eye expects one argument")
          n = as_int(args[0])
          check_size(n * n if n >= 0 else -1)
          return np.eye(n)

      FUNCS = {
          "array": np_array,
          "ones": np_ones,
          "zeros": np_zeros,
          "full": np_full,
          "linspace": np_linspace,
          "arange": np_arange,
          "eye": np_eye,
      }

      def binop(op, l, r):
          l, r = as_num(l), as_num(r)
          if isinstance(op, ast.Add):
              return l + r
          if isinstance(op, ast.Sub):
              return l - r
          if isinstance(op, ast.Mult):
              return l * r
          if isinstance(op, ast.Div):
              return l / r
          if isinstance(op, ast.Pow):
              if abs(r) > MAX_EXPONENT:
                  raise Invalid("exponent too large")
              return l ** r
          raise Invalid("unsupported operator")

      def ev(node):
          if isinstance(node, ast.Expression):
              return ev(node.body)
          if isinstance(node, ast.Constant):
              if isinstance(node.value, (int, float)) and not isinstance(node.value, bool):
                  return node.value
              raise Invalid("unsupported constant")
          if isinstance(node, ast.UnaryOp) and isinstance(node.op, (ast.UAdd, ast.USub)):
              v = as_num(ev(node.operand))
              return v if isinstance(node.op, ast.UAdd) else -v
          if isinstance(node, ast.BinOp):
              return binop(node.op, ev(node.left), ev(node.right))
          if isinstance(node, (ast.List, ast.Tuple)):
              check_size(len(node.elts))
              return [ev(e) for e in node.elts]
          if isinstance(node, ast.Call):
              f = node.func
              if (isinstance(f, ast.Attribute) and isinstance(f.value, ast.Name)
                      and f.value.id in ("np", "numpy") and f.attr in FUNCS
                      and not node.keywords):
                  return FUNCS[f.attr](*[ev(a) for a in node.args])
              raise Invalid("unsupported function call")
          raise Invalid("unsupported expression: %s" % type(node).__name__)

      try:
          src = sys.stdin.read()
          if len(src) > 100000:
              raise Invalid("expression too long")
          value = np.asarray(ev(ast.parse(src.strip(), mode="eval")), dtype=float).reshape((-1,))
          check_size(value.size)
          print(json.dumps(value.tolist()))
      except (Invalid, SyntaxError, ValueError, TypeError, ZeroDivisionError, OverflowError, RecursionError, MemoryError) as e:
          sys.stderr.write("Invalid array expression: %s\n" % e)
          sys.exit(1)
    PYTHON

    def str_to_ary(str)
      # No shell involved: argument vector invocation, value passed as data on stdin
      out, err, status = Open3.capture3(PYTHON, "-c", PARSE_ARRAY_SCRIPT, stdin_data: str.to_s)
      raise ArrayParseError.new(err) unless status.success?
      JSON.parse(out.chomp)
    rescue JSON::ParserError => e
      raise ArrayParseError.new(e.message)
    end

    def sanitize_pystring(str)
      str = str.gsub(/"/, "__DOUBLE_QUOTE__")
      str = str.gsub(/'/, "__QUOTE__")
      str = str.gsub(/`/, "__BACKQUOTE__")
      str = str.gsub(/#/, "__HASHTAG__")
      str = str.gsub(/!/, "__EXCLAMATION__")
      str
    end
  end
end
