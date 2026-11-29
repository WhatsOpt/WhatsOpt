# frozen_string_literal: true

require "test_helper"

class ApiDocsControllerTest < ActionDispatch::IntegrationTest
  test "should require sign in to see api doc" do
    get api_doc_url
    assert_redirected_to new_user_session_url
    get "/api_doc/v1/swagger.yaml"
    assert_response :redirect
    assert_equal "/users/sign_in", URI(response.location).path
  end

  test "should show api doc when signed in" do
    user = users(:user1)
    sign_in user
    get api_doc_url
    assert_response :success
    assert_select "#apidoc"
    assert_select "[data-api-key]", count: 0
    get "/api_doc/v1/swagger.yaml"
    assert_response :success
    assert_match(/openapi/, response.body)
    # Try it out must call this server (no CORS for other hosts)
    assert_equal [{ "url" => "/", "description" => "This server" }], YAML.safe_load(response.body)["servers"]
  end

  test "should not send CORS headers" do
    headers = { "Origin" => "https://evil.example" }
    get api_v1_versioning_url, as: :json, headers: headers.merge("Authorization" => "Token " + TEST_API_KEY)
    assert_response :success
    assert_nil response.headers["Access-Control-Allow-Origin"]
    post api_v1_mdas_url(format: "xdsm"), params: { analysis: { name: "Tiny" } }, as: :json, headers: headers
    assert_nil response.headers["Access-Control-Allow-Origin"]
  end
end
