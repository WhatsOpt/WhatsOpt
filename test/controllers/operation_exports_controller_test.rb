# frozen_string_literal: true

require "test_helper"

class OperationExportsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in users(:user1)
  end

  test "should export operation cases" do
    get operation_exports_new_url(operations(:doe))
    assert_response :success
  end

  test "should not export cases of an analysis user cannot see" do
    ope = operations(:inprogress2)  # operation of fast, private, owned by user2
    get operation_exports_new_url(ope)
    assert_redirected_to root_path
    assert_equal "You are not authorized to perform this action.", flash[:error]
  end
end
