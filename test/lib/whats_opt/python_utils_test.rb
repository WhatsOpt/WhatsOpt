# frozen_string_literal: true

require "test_helper"

class PythonUtilsTest < ActiveSupport::TestCase
  include WhatsOpt::PythonUtils

  setup do
  end

  test "should parse '[1,2,3]' as array of float" do
    assert_equal [1, 2, 3], str_to_ary("[1,2,3]")
  end

  test "should parse 'np.ones((2,3))' as array of float" do
    assert_equal [1.0] * 6, str_to_ary("np.ones((2,3))")
  end

  test "should raise exception when str is invalid" do
    assert_raises ArrayParseError do
      assert_equal [1.0] * 6, str_to_ary("[2,3")
    end
  end

  test "should parse various numeric expressions" do
    assert_equal [0.0, 0.0, 0.0], str_to_ary("np.zeros(3)")
    assert_equal [-1.5], str_to_ary("-1.5")
    assert_equal [3.14], str_to_ary("3.14")
    assert_equal [0.001, 2.0], str_to_ary("[1e-3, 2]")
    assert_equal [3.0, 3.0], str_to_ary("np.full(2, 3.0)")
    assert_equal [0.0, 0.5, 1.0], str_to_ary("np.linspace(0, 1, 3)")
    assert_equal [1.0, 2.0], str_to_ary("np.array([[1], [2]])")
  end

  test "should not execute shell command substitution" do
    Dir.mktmpdir do |dir|
      marker = File.join(dir, "marker")
      ["[\"$(touch #{marker})\"]", "$(touch #{marker})", "[`touch #{marker}`]", "[1]\nEOF\ntouch #{marker}\n"].each do |payload|
        assert_raises(ArrayParseError) { str_to_ary(payload) }
      end
      assert_not File.exist?(marker)
    end
  end

  test "should not evaluate arbitrary python code" do
    Dir.mktmpdir do |dir|
      marker = File.join(dir, "marker")
      os = "chr(111)+chr(115)"
      ["__import__('os').system('touch #{marker}')",
       "[__import__(#{os}).system('touch #{marker}')]",
       "np.array(open('/etc/passwd'))",
       "np.ones.__globals__",
       "np.load('#{marker}')"].each do |payload|
        assert_raises(ArrayParseError) { str_to_ary(payload) }
      end
      assert_not File.exist?(marker)
    end
  end

  test "should reject too large arrays" do
    assert_raises(ArrayParseError) { str_to_ary("np.ones((10**9,))") }
    assert_raises(ArrayParseError) { str_to_ary("np.zeros((100000, 100000))") }
    assert_raises(ArrayParseError) { str_to_ary("9**9**9") }
  end

  test "should recognize float literals" do
    ["1", "-1.5", "+.5", "1e-3", "2.5E+10"].each { |s| assert WhatsOpt::PythonUtils.float_literal?(s), "#{s}" }
    ["", "nan", "1.0\n+__import__('os').system('id')", "0x1A", "1_000", " 1.0", "1.0 "].each do |s|
      assert_not WhatsOpt::PythonUtils.float_literal?(s), s
    end
  end

  test "should recognize arrays of numbers only" do
    ["[]", "[1, 2.5]", "[[1, 2], [3e-2, -4]]", "[1,\n 2]"].each do |s|
      assert WhatsOpt::PythonUtils.numeric_array_literal?(s), "#{s}"
    end
    ["1", "[\"a\"]", "[1, null]", "[true]", "{\"a\": 1}", "[1]\n+__import__('os').system('id')",
     "[1, 2", "[e]", "[1e]"].each do |s|
      assert_not WhatsOpt::PythonUtils.numeric_array_literal?(s), s
    end
  end

  test "should escape strings to be safe python string literals" do
    payloads = ["plain", "it's", 'say "hi"', "back\\slash", "\\'+__import__('os').system('id'))#",
                "line1\nline2\r\n\ttab", "nul\x00 esc\x1b del\x7f", "unicode é ∂"]
    payloads.each do |s|
      escaped = WhatsOpt::PythonUtils.escape_pystring(s)
      assert_not_includes escaped, "\n"
      ["'", '"'].each do |q|
        out, err, status = Open3.capture3(PYTHON, "-c",
                                          "import ast, sys; sys.stdout.write(ast.literal_eval(sys.stdin.read()))",
                                          stdin_data: "#{q}#{escaped}#{q}")
        assert status.success?, "python error: #{err}"
        assert_equal s, out.force_encoding("UTF-8"), "escaped #{s.inspect} in #{q} quotes"
      end
    end
  end

  test "should escape dangerous python characters" do
    assert_equal "a__QUOTE__b", sanitize_pystring("a'b")
    assert_equal "a__HASHTAG__b", sanitize_pystring("a#b")
    assert_equal "a__DOUBLE_QUOTE__b", sanitize_pystring('a"b')
    assert_equal "a__BACKQUOTE__b", sanitize_pystring("a`b")
    assert_equal "a__EXCLAMATION__b", sanitize_pystring("a!b")
  end
end
