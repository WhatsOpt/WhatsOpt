# frozen_string_literal: true

# Be sure to restart your server when you modify this file.

# Application-wide content security policy, a second line of defence against XSS
# (pages embed the user API key).
# See the Securing Rails Applications Guide for more information:
# https://guides.rubyonrails.org/security.html#content-security-policy-header

Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    # unsafe_eval: required by Plotly WebGL traces (scatter3d, parcoords) and swagger-ui
    policy.script_src  :self, :unsafe_eval
    # inline style attributes are used in views and injected by Plotly and Bootstrap
    policy.style_src   :self, :unsafe_inline
    policy.img_src     :self, :data, :blob
    policy.font_src    :self, :data
    policy.connect_src :self
    policy.object_src  :none
    policy.base_uri    :self
    policy.form_action :self
    policy.frame_ancestors :self

    if Rails.env.development? && defined?(Shakapacker)
      dev_server = Shakapacker.dev_server
      policy.script_src(*policy.script_src, "#{dev_server.protocol}://#{dev_server.host_with_port}")
      policy.connect_src(*policy.connect_src, "#{dev_server.protocol}://#{dev_server.host_with_port}",
                         "ws://#{dev_server.host_with_port}", "wss://#{dev_server.host_with_port}")
    end
  end

  # Inline scripts must be tagged with the request nonce (javascript_tag nonce: true)
  config.content_security_policy_nonce_generator = ->(_request) { SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[script-src]

  # Browsers only report violations unless csp_report_only is false in configuration.yml
  config.content_security_policy_report_only = APP_CONFIG.fetch("csp_report_only", true)
end
