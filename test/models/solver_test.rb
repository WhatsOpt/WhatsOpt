# frozen_string_literal: true

require "test_helper"

class SolverTest < ActiveSupport::TestCase
  test "should be created solver with defaults" do
    solver = Solver.new
    assert_equal 1e-8, solver.atol
    assert_equal 1e-8, solver.rtol
    assert_equal 10, solver.maxiter
    assert_equal 1, solver.iprint
    assert_equal true, solver.err_on_non_converge
  end

  test "should have a known name" do
    assert Solver.new(name: "NonlinearBlockGS").valid?
    assert Solver.new(name: "DirectSolver").valid?
    assert_not Solver.new(name: "NonlinearBlockGS\nimport os").valid?
  end
end
