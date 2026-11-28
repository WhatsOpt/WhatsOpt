# frozen_string_literal: true

class Endpoint < ApplicationRecord
  belongs_to :service, polymorphic: true
  after_initialize :ensure_port

  # Host is rendered in generated code: hostname, IPv4 or IPv6 address only
  validates :host, presence: true, format: { with: /\A[a-zA-Z0-9.:-]+\z/, message: "%{value} is not a valid host." }

  private
    def ensure_port
      self.port = 31400 if self.port.blank?
    end
end
