# frozen_string_literal: true

class Solver < ActiveRecord::Base
  has_one :openmdao_analysis_impl

  after_initialize :set_defaults

  # Name is rendered in generated code (from openmdao.api import <name>)
  validates :name, inclusion: { in: OpenmdaoAnalysisImpl::NONLINEAR_SOLVERS + OpenmdaoAnalysisImpl::LINEAR_SOLVERS }

  def runonce?
    name == "NonlinearRunOnce" || name == "LinearRunOnce"
  end

  def direct?
    name == "DirectSolver"
  end

  def reckless?
    name == "RecklessNonlinearBlockGS"
  end

  def build_copy
    self.dup
  end

  private
    def set_defaults
      self.atol ||= 1e-8
      self.rtol ||= 1e-8
      self.maxiter ||= 10
      self.iprint  ||= 1
      self.err_on_non_converge = true if err_on_non_converge.nil?
    end
end
