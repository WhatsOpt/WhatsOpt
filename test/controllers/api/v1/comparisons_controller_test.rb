# frozen_string_literal: true

require "test_helper"

class Api::V1::ComparisonsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @auth_headers = { "Authorization" => "Token " + TEST_API_KEY }
    @mda = analyses(:cicav)
    @mda_copy = @mda.create_copy!
    @mda_copy.reload
  end

  test "should compare two analyses" do
    get api_v1_mda_comparisons_new_url(@mda, with: @mda_copy), as: :json, headers: @auth_headers
    assert_response :success
    resp = response.body
    assert_not resp.empty?  # should get a diff as the copy set designvars back to parameters
  end

  test "should not compare with an analysis user cannot see" do
    private_mda = analyses(:fast)  # private, owned by user2
    get api_v1_mda_comparisons_new_url(@mda, with: private_mda), as: :json, headers: @auth_headers
    assert_response :unauthorized
    get api_v1_mda_comparisons_new_url(private_mda, with: @mda), as: :json, headers: @auth_headers
    assert_response :unauthorized
  end
end
