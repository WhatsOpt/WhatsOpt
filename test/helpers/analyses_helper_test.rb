# frozen_string_literal: true

require "test_helper"

class AnalysesHelperTest < ActionView::TestCase
  include DesignProjectsHelper

  PAYLOAD = "<script>alert(1)</script>"
  ShowPolicy = Struct.new(:show?)

  # stub Pundit helper: viewer not allowed to see analyses
  def policy(_record)
    ShowPolicy.new(false)
  end

  test "should escape owner and co-owner logins" do
    mda = analyses(:cicav)
    mda.owner.update_columns(login: PAYLOAD)
    html = owners(mda)
    assert_not_includes html, PAYLOAD
    assert_includes html, "&lt;script&gt;alert(1)&lt;/script&gt;"
    assert_includes html, mda.co_owners.first.login
  end

  test "should escape operation names when not linked" do
    mda = analyses(:cicav)
    Operation.create!(analysis: mda, name: PAYLOAD, driver: "runonce", status: "DONE")
    html = link_to_final_operations_if_authorized(mda, nil)
    assert_not_includes html, PAYLOAD
    assert_includes html, "&lt;script&gt;"
  end

  test "should escape analysis names when not linked" do
    project = design_projects(:cicav_project)
    project.analyses.roots.first.update_columns(name: PAYLOAD)
    html = link_to_analyses_if_authorized(project)
    assert_not_includes html, PAYLOAD
    assert_includes html, "&lt;script&gt;"
  end
end
