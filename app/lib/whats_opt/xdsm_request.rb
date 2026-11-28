# frozen_string_literal: true

require "digest"
require "json"
require "deepsort"

module WhatsOpt
  # Guards of the anonymous XDSM endpoint (POST /api/v1/analyses.xdsm)
  module XdsmRequest
    # Return an error message if analysis attributes exceed limits, nil otherwise
    def self.size_error(attrs, limits)
      counts = { disciplines: 0, variables: 0 }
      _check(attrs, limits, counts, 1)
    end

    # Short fixed-size cache key independent of hash keys order.
    # Arrays are not sorted: disciplines order matters in XDSM.
    def self.cache_key(attrs)
      "xdsm/" + Digest::SHA256.hexdigest(attrs.deep_dup.deep_sort!(array: false).to_json)
    end

    def self._check(attrs, limits, counts, depth)
      return "Analysis nesting depth exceeds #{limits[:max_depth]}" if depth > limits[:max_depth]
      _list(attrs["disciplines_attributes"]).each do |disc|
        next unless disc.is_a?(Hash)
        counts[:disciplines] += 1
        return "Number of disciplines exceeds #{limits[:max_disciplines]}" if counts[:disciplines] > limits[:max_disciplines]
        counts[:variables] += _list(disc["variables_attributes"]).size
        return "Number of variables exceeds #{limits[:max_variables]}" if counts[:variables] > limits[:max_variables]
        sub = disc["sub_analysis_attributes"]
        if sub.is_a?(Hash)
          err = _check(sub, limits, counts, depth + 1)
          return err if err
        end
      end
      nil
    end

    # nested attributes are either an array or a hash indexed by position
    def self._list(val)
      case val
      when Array then val
      when Hash then val.values
      else []
      end
    end
  end
end
