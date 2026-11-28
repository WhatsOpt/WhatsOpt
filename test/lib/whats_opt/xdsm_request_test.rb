# frozen_string_literal: true

require "test_helper"
require "whats_opt/xdsm_request"

class XdsmRequestTest < ActiveSupport::TestCase
  LIMITS = { max_disciplines: 5, max_variables: 10, max_depth: 3 }.freeze

  def disc(name, nvars = 0, sub = nil)
    d = { "name" => name, "variables_attributes" => (1..nvars).map { |i| { "name" => "v#{i}", "io_mode" => "in" } } }
    d["sub_analysis_attributes"] = sub if sub
    d
  end

  def mda(*discs)
    { "name" => "Test", "disciplines_attributes" => discs }
  end

  # analysis with given nesting depth (1 = no sub-analysis)
  def nested(depth)
    depth == 1 ? mda(disc("D")) : mda(disc("D", 0, nested(depth - 1)))
  end

  test "should accept analyses within limits" do
    sellar = JSON.parse(sample_file("nested_sellar.json").read)
    assert_nil WhatsOpt::XdsmRequest.size_error(sellar, Rails.configuration.x.xdsm_limits)
    assert_nil WhatsOpt::XdsmRequest.size_error(mda(disc("A", 5), disc("B", 5)), LIMITS)
    assert_nil WhatsOpt::XdsmRequest.size_error(nested(3), LIMITS)
    assert_nil WhatsOpt::XdsmRequest.size_error({ "name" => "Empty" }, LIMITS)
  end

  test "should reject too many disciplines, including in sub-analyses" do
    assert_match(/disciplines exceeds 5/, WhatsOpt::XdsmRequest.size_error(mda(*(1..6).map { |i| disc("D#{i}") }), LIMITS))
    sub = mda(disc("S1"), disc("S2"), disc("S3"))
    assert_match(/disciplines exceeds 5/, WhatsOpt::XdsmRequest.size_error(mda(disc("A"), disc("B"), disc("C", 0, sub)), LIMITS))
  end

  test "should reject too many variables, including in sub-analyses" do
    assert_match(/variables exceeds 10/, WhatsOpt::XdsmRequest.size_error(mda(disc("A", 6), disc("B", 5)), LIMITS))
    assert_match(/variables exceeds 10/, WhatsOpt::XdsmRequest.size_error(mda(disc("A", 6, mda(disc("S", 5)))), LIMITS))
  end

  test "should reject too deep nesting" do
    assert_match(/depth exceeds 3/, WhatsOpt::XdsmRequest.size_error(nested(4), LIMITS))
  end

  test "should count disciplines given as a hash indexed by position" do
    attrs = { "name" => "T", "disciplines_attributes" => (1..6).to_h { |i| [i.to_s, disc("D#{i}")] } }
    assert_match(/disciplines exceeds 5/, WhatsOpt::XdsmRequest.size_error(attrs, LIMITS))
  end

  test "should compute a short cache key independent of hash keys order only" do
    a = { "name" => "T", "disciplines_attributes" => [{ "name" => "A", "type" => "analysis" }, { "name" => "B" }] }
    b = { "disciplines_attributes" => [{ "type" => "analysis", "name" => "A" }, { "name" => "B" }], "name" => "T" }
    reordered = { "name" => "T", "disciplines_attributes" => [{ "name" => "B" }, { "name" => "A", "type" => "analysis" }] }
    key = WhatsOpt::XdsmRequest.cache_key(a)
    assert_equal key, WhatsOpt::XdsmRequest.cache_key(b)
    assert_not_equal key, WhatsOpt::XdsmRequest.cache_key(reordered)  # disciplines order matters
    assert_match(/\Axdsm\/\h{64}\z/, key)
    assert_equal "A", a["disciplines_attributes"].first["name"]  # attrs not modified
  end
end
