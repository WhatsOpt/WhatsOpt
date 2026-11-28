# frozen_string_literal: true

APP_CONFIG = YAML.load(ERB.new(File.read("#{Rails.root}/config/configuration.yml")).result, aliases: true)[Rails.env]

# Limits of the anonymous XDSM endpoint (POST /api/v1/analyses.xdsm used by `wop show`),
# overridable with xdsm_limits in configuration.yml
Rails.application.config.x.xdsm_limits = {
  max_body_bytes: 5.megabytes,
  max_disciplines: 500,
  max_variables: 20_000,
  max_depth: 10,
  requests_per_minute: 30
}.merge((APP_CONFIG && APP_CONFIG["xdsm_limits"] || {}).symbolize_keys)

# Bounded cache dedicated to XDSM results (Rails.cache is left to Rack::Attack counters)
Rails.application.config.x.xdsm_cache = if Rails.env.test?
  ActiveSupport::Cache::NullStore.new
else
  ActiveSupport::Cache::MemoryStore.new(size: 64.megabytes, expires_in: 1.day)
end
