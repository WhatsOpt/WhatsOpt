# frozen_string_literal: true

require "whats_opt/variable"
require "whats_opt/python_utils"

EXCLUDED_CHARS = '\\.\\=\\:\\/\\(\\)\\-\\|'

module WhatsOpt
  module OpenmdaoVariable
    include WhatsOpt::Variable

    def init_py_value_from(val)
      if self.is_scalar? && val =~ /\[(.*)\]/
        val = $1
      end
      val
    end

    def py_varname
      self.name.tr(EXCLUDED_CHARS, "_")
    end

    def py_shortname
      if self.name =~ /^.*:(\w+)$/
        $1.tr(EXCLUDED_CHARS, "_")
      else
        self.py_varname
      end
    end

    def extended_desc
      desc = ""
      unless self.desc.blank?
        desc = self.desc
        desc += " (#{self.units})" unless self.units.blank?
      end
      desc
    end

    def default_py_type
      if self.type == INTEGER_T
        "np.int32"
      else
        "np.float64"
      end
    end

    def default_py_value(jax = false)
      if self.ndim == 0
        if self.type == FLOAT_T
          "1.0"
        else
          "1"
        end
      else
        ones_py_value(jax)
      end
    end

    def ones_py_value(jax = false)
      jnp_prefix = jax ? "j" : ""
      if self.type == FLOAT_T
        "#{jnp_prefix}np.ones(#{self.shape})"
      else
        "#{jnp_prefix}np.ones(#{self.shape}, dtype=#{jnp_prefix}np.int32)"
      end
    end

    def lower_py_value
      "-inf"
    end

    def upper_py_value
      "inf"
    end

    def cstr_init_py_value
      "0.0"
    end

    def cstr_lower_py_value
      "-inf"
    end

    def cstr_upper_py_value
      "inf"
    end

    def scaling_ref_py_value
      "1.0"
    end

    def scaling_ref0_py_value
      "0.0"
    end

    def scaling_res_ref_py_value
      "None"
    end

    def escaped_desc
      WhatsOpt::PythonUtils.escape_pystring(self.extended_desc)
    end

    def escaped_units
      WhatsOpt::PythonUtils.escape_pystring(self.units)
    end
  end
end
