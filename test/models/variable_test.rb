# frozen_string_literal: true

require "test_helper"

class VariableTest < ActiveSupport::TestCase
  test "should have shape and type default attributes resp 1 and Float" do
    var = Variable.new(name: "test", io_mode: Variable::IN)
    assert_equal Variable::DEFAULT_SHAPE, var.shape
    assert_equal Variable::DEFAULT_TYPE, var.type
    assert var.active
  end

  test "should have a known type" do
    disc = disciplines(:geometry)
    [Variable::FLOAT_T, Variable::INTEGER_T, Variable::STRING_T].each do |type|
      var = Variable.new(name: "test", io_mode: Variable::IN, discipline: disc, type: type)
      var.valid?
      assert_empty var.errors[:type], type
    end
    assert_not Variable.new(name: "test", io_mode: Variable::IN, discipline: disc, type: "Float\nimport os").valid?
  end

  test "should be invalid if bad-formed shape" do
    var = Variable.new(name: "test", io_mode: Variable::IN, shape: "shape")
    assert_not var.valid?
  end

  test "should be valid if well-formed shape and have the right dim" do
    var = Variable.new(name: "test", io_mode: Variable::IN, shape: "3")
    assert_not var.valid?
    var = Variable.new(name: "test", io_mode: Variable::IN, shape: "1")
    var.valid?
    assert var.active
    assert_equal 1, var.dim
    var = Variable.new(name: "test", io_mode: Variable::IN, shape: "(12,)")
    assert var.valid?
    assert_equal 12, var.dim
    var = Variable.new(name: "test", io_mode: Variable::IN, shape: "(5, 6)")
    assert var.valid?
    assert_equal 5 * 6, var.dim
    var = Variable.new(name: "test", io_mode: Variable::IN, shape: "(5, 6, 7)")
    assert var.valid?
    assert_equal 5 * 6 * 7, var.dim
  end

  def test_should_have_a_valid_py_default_value_taking_into_account_type_and_shape
    var = variables(:var_scalar_float)
    assert_equal "1.0", var.default_py_value
    var = variables(:var_scalar_int)
    assert_equal "1", var.default_py_value
    var = variables(:var_array_float)
    assert_equal "np.ones((3,))", var.default_py_value
    var = variables(:var_nparray_float)
    assert_equal "np.ones((3, 5))", var.default_py_value
    var = variables(:var_string)
    assert_equal "test_init_string", var.parameter.init
  end

  def test_as_json
    var = variables(:varx1_out)
    adapter = ActiveModelSerializers::SerializableResource.new(var)
    assert_equal [:active, :distributions_attributes, :io_mode, :name, :parameter_attributes, :shape, :type, :units], adapter.as_json.keys.sort
    assert_equal({ init: "3.14", lower: "1", upper: "10" }, adapter.as_json[:parameter_attributes])
  end

  test "may have several outgoings when output" do
    var = variables(:varz_design_out)
    assert_equal 2, var.outgoing_connections.count
  end

  test "should have one incoming when input" do
    var = variables(:varyg_aero_in)
    assert var.incoming_connection
  end

  test "should delete only one var if connected to another discipline" do
    varin = variables(:varyg_aero_in)
    assert_difference("Variable.count", -1) do
      varin.destroy!
    end
    vars = Variable.where(name: varin.name)
    assert_equal 1, vars.size
    assert_equal "Geometry", vars.first.discipline.name
  end

  test "should delete and delete connected if only connected from driver once analysis is refreshed" do
    varin = variables(:varx1_geo_in)
    analysis = varin.discipline.analysis
    assert_difference("Variable.count", -2) do
      varin.destroy!
      analysis.refresh_connections
    end
    assert_not Variable.of_analysis(analyses(:cicav)).find_by_name(varin.name)
  end

  test "should delete and delete connected if only connected to driver once analysis is refreshed" do
    var = variables(:varobj_geo_out)
    analysis = var.discipline.analysis
    assert_difference("Variable.count", -2) do
      var.destroy!
      analysis.refresh_connections
    end
    assert_not Variable.of_analysis(analyses(:cicav)).find_by_name(var.name)
  end

  test "should have vectorized shape" do
    var = Variable.new(name: "test", io_mode: Variable::IN, shape: "1")
    assert_equal "(1, 1)", var.vectorized_shape
    var = Variable.new(name: "test", io_mode: Variable::IN, shape: "(1,)")
    assert_equal "(1, 1)", var.vectorized_shape
    var = Variable.new(name: "test", io_mode: Variable::IN, shape: "(4,)")
    assert_equal "(1, 4)", var.vectorized_shape
    var = Variable.new(name: "test", io_mode: Variable::IN, shape: "(1, 1)")
    assert_equal "(1, 1)", var.vectorized_shape
    var = Variable.new(name: "test", io_mode: Variable::IN, shape: "(2, 1)")
    assert_equal "Cannot vectorize", var.vectorized_shape
    var = Variable.new(name: "test", io_mode: Variable::IN, shape: "(1, 1, 1)")
    assert_equal "Cannot vectorize", var.vectorized_shape
  end

  test "should have first dim" do
    var = Variable.new(name: "test", io_mode: Variable::IN, shape: "1")
    assert_equal 0, var.first_dim
    var = Variable.new(name: "test", io_mode: Variable::IN, shape: "(1,)")
    assert_equal 1, var.first_dim
    var = Variable.new(name: "test", io_mode: Variable::IN, shape: "(4,)")
    assert_equal 4, var.first_dim
    var = Variable.new(name: "test", io_mode: Variable::IN, shape: "(1, 1)")
    assert_equal 1, var.first_dim
    var = Variable.new(name: "test", io_mode: Variable::IN, shape: "(2, 1)")
    assert_equal 2, var.first_dim
    var = Variable.new(name: "test", io_mode: Variable::IN, shape: "(1, 1, 1)")
    assert_equal 1, var.first_dim
  end
end
