# frozen_string_literal: true

require "test_helper"

class ScalingTest < ActiveSupport::TestCase
  setup do
    @var = variables(:varx1_out)
  end

  test "could be a float" do
    s = Scaling.new(variable: @var, ref: 1e2, ref0: 3, res_ref: 4.4)
    assert s.valid?
  end

  test "could be an array" do
    s = Scaling.new(variable: @var, ref: [3, 2], ref0: [1e2, 4.5], res_ref: [2.5e4, 5])
    assert s.valid?
  end

  test "could not be nan" do
    s = Scaling.new(variable: @var, ref: "nan")
    assert_not s.valid?
  end

  test "could not be python code" do
    ["1\n+__import__('os').system('id')", "[\"__import__('os')\"]", "true"].each do |payload|
      [:ref, :ref0, :res_ref].each do |attr|
        assert_not Scaling.new(variable: @var, attr => payload).valid?, "#{attr}: #{payload.inspect}"
      end
    end
  end
end
