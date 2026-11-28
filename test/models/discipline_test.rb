# frozen_string_literal: true

require "test_helper"
require "whats_opt/discipline"

class DisciplineTest < ActiveSupport::TestCase
  test "should be created with a name" do
    disc = Discipline.create(name: "TEST")
    assert disc.valid?
    disc = Discipline.create()
    assert_not disc.valid?
  end

  test "should have a default kind" do
    disc = Discipline.create(name: "TEST")
    assert_equal WhatsOpt::Discipline::DISCIPLINE, disc.type
  end

  test "should be invalid" do
    assert_not Discipline.new(name: "te/st/").valid?
    assert_not Discipline.new(name: "1test").valid?
    assert Discipline.new(name: "__DRIVER__").valid?
    assert Discipline.new(name: "test.valid").valid?
    assert Discipline.new(name: "test valid").valid?
    assert Discipline.new(name: "test-valid").valid?
  end

  test "should not accept python code as name" do
    ["Foo);__import__('os').system('id')#", "Foo\nimport os", "Foo'", "Foo\"", "Foo\\", "1__DRIVER__", "__DRIVER__\nimport os"].each do |name|
      assert_not Discipline.new(name: name).valid?, name.inspect
    end
  end

  test "should have a valid type" do
    assert_not Discipline.new(name: "Disc", type: "analysis\nimport os").valid?
    WhatsOpt::Discipline::TYPES.each do |type|
      disc = Discipline.new(name: "Disc", type: type)
      disc.valid?
      assert_empty disc.errors[:type], type
    end
  end

  test "should have an endpoint with a valid host" do
    ["example.com", "192.168.0.1", "::1", "host-1.example.com"].each do |host|
      assert Endpoint.new(host: host).valid?, "#{host}"
    end
    ["exa'mple.com", "host\nimport os", "a b", "", "h');__import__('os').system('id')#"].each do |host|
      assert_not Endpoint.new(host: host).valid?, host.inspect
    end
  end

  def test_as_json
    disc = disciplines(:geometry)
    adapter = ActiveModelSerializers::SerializableResource.new(disc)
    assert_equal [:endpoint, :id, :name, :type], adapter.as_json.keys.sort
  end

  test "should have default opendmao implementation" do
    disc = Discipline.new(name: "NewDisc")
    assert disc.openmdao_impl
  end

  test "can have an endpoint" do
    disc = Discipline.new(name: "NewDisc")
    assert_difference("Endpoint.count") do
      disc.update!(endpoint_attributes: { host: "test", port: 30000 })
    end
  end

  test "should create ancestor when creating analysis_discipline" do
    disc = disciplines(:outermda_vacant_discipline)
    innermda = analyses(:singleton)
    outermda = analyses(:outermda)
    assert_difference("AnalysisDiscipline.count") do
      disc.create_sub_analysis_discipline!(innermda)
    end
    innermda.reload
    outermda.reload
    disc.reload
    assert innermda.has_parent?
    assert_equal outermda, innermda.ancestors.first
    assert_equal innermda.name, disc.name
  end

  test "should check sub_analysis connection" do
    disc = disciplines(:outermda_innermda_discipline)
    var = disc.variables.where(name: "z").take
    assert disc.is_sub_analysis_connected_by?(var)
  end
end
