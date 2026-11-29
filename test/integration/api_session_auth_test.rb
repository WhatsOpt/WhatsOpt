# frozen_string_literal: true

require "test_helper"

# Browser frontend calls the API with the session cookie (no API key in pages)
class ApiSessionAuthTest < ActionDispatch::IntegrationTest
  setup do
    @user1 = users(:user1)
    @mda = analyses(:cicav)
  end

  def with_forgery_protection
    orig = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    yield
  ensure
    ActionController::Base.allow_forgery_protection = orig
  end

  def page_csrf_token
    get mdas_url
    css_select('meta[name="csrf-token"]').first["content"]
  end

  test "should require a session or an api key" do
    get api_v1_mdas_url, as: :json
    assert_response :unauthorized
  end

  test "should accept signed in session" do
    sign_in @user1
    get api_v1_mdas_url, as: :json
    assert_response :success
    assert_equal 3, JSON.parse(response.body).size  # user1 owns 3 analyses
  end

  test "should reject session of a deactivated user" do
    sign_in @user1
    @user1.update_columns(deactivated: true)
    get api_v1_mdas_url, as: :json
    assert_response :unauthorized
  end

  test "should require csrf token for session authenticated updates" do
    with_forgery_protection do
      sign_in @user1
      token = page_csrf_token
      put api_v1_mda_url(@mda), params: { analysis: { name: "NoCsrf" }, requested_at: Time.now }, as: :json
      assert_response :unauthorized
      assert_not_equal "NoCsrf", @mda.reload.name
      put api_v1_mda_url(@mda), params: { analysis: { name: "WithCsrf" }, requested_at: Time.now }, as: :json,
                                headers: { "X-CSRF-Token" => token }
      assert_response :success
      assert_equal "WithCsrf", @mda.reload.name
    end
  end

  test "should not need csrf token with api key" do
    with_forgery_protection do
      put api_v1_mda_url(@mda), params: { analysis: { name: "WithKey" }, requested_at: Time.now }, as: :json,
                                headers: { "Authorization" => "Token " + TEST_API_KEY }
      assert_response :success
    end
  end

  test "should not embed api key in pages" do
    sign_in @user1
    [mdas_url, mda_url(@mda), edit_mda_url(@mda), mda_operations_url(@mda), operation_url(operations(:doe)),
     user_url(@user1), api_doc_url].each do |url|
      get url
      assert_response :success, url
      assert_select "[data-api-key]", { count: 0 }, url
      assert_not_includes response.body, TEST_API_KEY, url
      assert_not_includes response.body, @user1.api_key_digest, url
    end
  end
end
