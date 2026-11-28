# frozen_string_literal: true

require "test_helper"
require "mkmf" # for find_executable
MakeMakefile::Logging.instance_variable_set(:@log, File.open(File::NULL, "wb"))
require "fileutils"

class ExportsControllerTest < ActionDispatch::IntegrationTest
  def thrift?
    @found ||= find_executable("thrift")
  end

  setup do
    sign_in users(:user1)
    @mda = analyses(:cicav)
  end

  test "should get openmdao zip archive given an mda_id" do
    skip "Apache Thrift not installed" unless thrift?
    get mda_exports_new_url(mda_id: @mda.id, format: :openmdao)
    assert_response :success
  end

  test "should get gemseo zip archive given an mda_id" do
    skip "Apache Thrift not installed" unless thrift?
    get mda_exports_new_url(mda_id: @mda.id, format: :gemseo)
    assert_response :success
  end

  test "should get cmdows file given an mda_id" do
    mda = analyses(:singleton)
    get mda_exports_new_url(mda_id: mda.id, format: :cmdows)
    assert_response :success
  end

  test "should not export an analysis user cannot see" do
    private_mda = analyses(:fast)  # private, owned by user2
    [:openmdao, :gemseo, :cmdows, :html].each do |format|
      get mda_exports_new_url(mda_id: private_mda.id, format: format)
      assert_redirected_to root_path
      assert_equal "You are not authorized to perform this action.", flash[:error]
    end
  end

  test "should redicrect in case of cmdows validation failed" do
    get mda_exports_new_url(mda_id: @mda.id, format: :cmdows)
    assert_response :redirect
  end
end
