# frozen_string_literal: true

require "test_helper"

class ParameterTest < ActiveSupport::TestCase
  setup do
    @var = variables(:varx1_out)
  end

  test "could be a float" do
    p = Parameter.new(variable: @var, init: 1e2, lower: 3, upper: 4.4)
    assert p.valid?
  end

  test "could be an array" do
    p = Parameter.new(variable: @var, init: [3, 2], lower: [1e2, 4.5], upper: [2.5e4, 5])
    assert p.valid?
  end

  test "could be nan" do
    p = Parameter.new(variable: @var, init: "nan")
    assert p.valid?
  end

  test "could be inf" do
    p = Parameter.new(variable: @var, init: "inf")
    assert p.valid?
  end

  test "could be -inf" do
    p = Parameter.new(variable: @var, init: "-inf")
    assert p.valid?
  end

  test "could not be a numpy operation" do
    p = Parameter.new(variable: @var, init: "np.zeros(2,3)")
    assert_not p.valid?
  end

  test "could be an array of nans" do
    assert Parameter.new(variable: @var, init: "[nan, nan]").valid?
    assert Parameter.new(variable: @var, init: "[[nan, nan], [nan, nan]]").valid?
  end

  test "could not be python code" do
    ["1\n+__import__('os').system('id')",
     "[nan]\n+__import__('os').system('id')",
     "[\"__import__('os').system('id')\"]",
     "\"str\"", "true", "{\"a\": 1}"].each do |payload|
      [:init, :lower, :upper].each do |attr|
        p = Parameter.new(variable: @var, attr => payload)
        assert_not p.valid?, "#{attr}: #{payload.inspect}"
      end
    end
  end
end
