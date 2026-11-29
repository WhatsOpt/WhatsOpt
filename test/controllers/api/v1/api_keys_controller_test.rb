# frozen_string_literal: true

require "test_helper"

class Api::V1::UsersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user1 = users(:user1)
    @auth_headers = { "Authorization" => "Token " + TEST_API_KEY }
  end

  test "should reset api key and return it once" do
    put api_v1_user_api_key_url(@user1), as: :json, headers: @auth_headers
    assert_response :success
    new_key = JSON.parse(response.body)["api_key"]
    assert_match(/\A\h{32}\z/, new_key)
    # only the digest is stored
    assert_equal User.digest_api_key(new_key), @user1.reload.api_key_digest
    assert_not @user1.attributes.values.include?(new_key)
    # old key no longer works, new one does
    put api_v1_user_api_key_url(@user1), as: :json, headers: @auth_headers
    assert_response :unauthorized
    put api_v1_user_api_key_url(@user1), as: :json, headers: { "Authorization" => "Token " + new_key }
    assert_response :success
  end

  test "should reset api key from signed in session" do
    sign_in @user1
    put api_v1_user_api_key_url(@user1), as: :json
    assert_response :success
    assert_equal User.digest_api_key(JSON.parse(response.body)["api_key"]), @user1.reload.api_key_digest
  end

  test "should not reset api key of another user" do
    put api_v1_user_api_key_url(users(:user2)), as: :json, headers: @auth_headers
    assert_response :unauthorized
  end
end
