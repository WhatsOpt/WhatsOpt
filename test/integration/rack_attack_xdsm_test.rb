# frozen_string_literal: true

require "test_helper"

class RackAttackXdsmTest < ActionDispatch::IntegrationTest
  XDSM_ATTRS = { name: "Tiny", disciplines_attributes: [
    { name: "__DRIVER__", variables_attributes: [{ name: "x", io_mode: "out" }, { name: "y", io_mode: "in" }] },
    { name: "Disc", variables_attributes: [{ name: "x", io_mode: "in" }, { name: "y", io_mode: "out" }] }
  ] }.freeze

  setup do
    # test env uses a null cache store which makes throttling inert
    @orig_store = Rack::Attack.cache.store
    Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new
    @limits = Rails.configuration.x.xdsm_limits
    @orig_limits = @limits.dup
    @auth_headers = { "Authorization" => "Token " + TEST_API_KEY }
  end

  teardown do
    Rack::Attack.reset!
    Rack::Attack.cache.store = @orig_store
    @limits.replace(@orig_limits)
  end

  test "should throttle xdsm requests per ip" do
    @limits.merge!(requests_per_minute: 2)
    2.times do
      post api_v1_mdas_url(format: "xdsm"), params: { analysis: XDSM_ATTRS }, as: :json
      assert_response :success
    end
    post api_v1_mdas_url(format: "xdsm"), params: { analysis: XDSM_ATTRS }, as: :json
    assert_response :too_many_requests
    # other requests are not affected
    get api_v1_mdas_url, as: :json, headers: @auth_headers
    assert_response :success
  end

  test "should reject xdsm request with too large body before parsing" do
    @limits.merge!(max_body_bytes: 100)
    post api_v1_mdas_url(format: "xdsm"), params: { analysis: XDSM_ATTRS }, as: :json
    assert_response :content_too_large
    assert_match(/should not exceed 100 bytes/, JSON.parse(response.body)["message"])
    # also with format given as query parameter
    post api_v1_mdas_url + "?format=xdsm", params: { analysis: XDSM_ATTRS }, as: :json
    assert_response :content_too_large
    # authenticated analysis creation (wop push) is not affected
    post api_v1_mdas_url, params: { analysis: XDSM_ATTRS }, as: :json, headers: @auth_headers
    assert_response :success
  end
end
