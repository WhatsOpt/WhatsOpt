# frozen_string_literal: true

require "test_helper"

class ContentSecurityPolicyTest < ActionDispatch::IntegrationTest
  REPORT_ONLY_KEY = "action_dispatch.content_security_policy_report_only"

  setup do
    sign_in users(:user1)
    @env_config = Rails.application.env_config
    @orig_report_only = @env_config[REPORT_ONLY_KEY]
  end

  teardown do
    @env_config[REPORT_ONLY_KEY] = @orig_report_only
  end

  def directives(header)
    header.split(";").to_h { |d| k, *v = d.strip.split(/\s+/); [k, v] }
  end

  test "should send a report only policy by default" do
    get mdas_url
    assert_response :success
    assert_nil response.headers["Content-Security-Policy"]
    csp = directives(response.headers["Content-Security-Policy-Report-Only"])
    assert_includes csp["script-src"], "'self'"
    assert_not_includes csp["script-src"], "'unsafe-inline'"
    assert_equal ["'none'"], csp["object-src"]
    assert_equal ["'self'"], csp["frame-ancestors"]
  end

  test "should tag the inline script with the policy nonce" do
    get mdas_url
    csp = directives(response.headers["Content-Security-Policy-Report-Only"])
    nonce = csp["script-src"].find { |s| s.start_with?("'nonce-") }
    assert nonce, "script-src should have a nonce"
    assert_select "script[nonce=?]", nonce.delete_prefix("'nonce-").delete_suffix("'")
    assert_select "script:not([nonce]):not([src])", count: 0  # no other inline script
  end

  test "should have no inline script without nonce in pages" do
    mda = analyses(:cicav)
    [mdas_url, mda_url(mda), edit_mda_url(mda), mda_operations_url(mda), operation_url(operations(:doe)),
     user_url(users(:user1)), api_doc_url, design_projects_url].each do |url|
      get url
      assert_response :success, url
      assert_select "script:not([nonce]):not([src])", { count: 0 }, "inline script without nonce in #{url}"
    end
  end

  test "should enforce the policy when not report only" do
    @env_config[REPORT_ONLY_KEY] = false
    get mdas_url
    assert_nil response.headers["Content-Security-Policy-Report-Only"]
    assert_includes directives(response.headers["Content-Security-Policy"])["object-src"], "'none'"
  end

  test "should allow inline script only for the standalone html export" do
    get mda_exports_new_url(mda_id: analyses(:cicav).id, format: :html)
    assert_response :success
    csp = directives(response.headers["Content-Security-Policy-Report-Only"])
    assert_includes csp["script-src"], "'unsafe-inline'"
    assert_not csp["script-src"].any? { |s| s.start_with?("'nonce-") }, "nonce would disable 'unsafe-inline'"
    get mda_url(analyses(:cicav))
    assert_not_includes directives(response.headers["Content-Security-Policy-Report-Only"])["script-src"], "'unsafe-inline'"
  end
end
