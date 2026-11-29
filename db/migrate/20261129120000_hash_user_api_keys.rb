# frozen_string_literal: true

require "digest"

# Store only a SHA-256 digest of API keys. Existing keys keep working
# (their digest is computed here), but they can no longer be displayed.
class HashUserApiKeys < ActiveRecord::Migration[8.0]
  class MigrationUser < ActiveRecord::Base
    self.table_name = "users"
  end

  def up
    add_column :users, :api_key_digest, :string
    MigrationUser.reset_column_information
    MigrationUser.where.not(api_key: [nil, ""]).find_each do |user|
      user.update_columns(api_key_digest: Digest::SHA256.hexdigest(user.api_key))
    end
    add_index :users, :api_key_digest, unique: true
    remove_column :users, :api_key
  end

  # Plain keys cannot be recovered: after rollback users have to reset their key
  def down
    add_column :users, :api_key, :string
    remove_index :users, :api_key_digest
    remove_column :users, :api_key_digest
  end
end
