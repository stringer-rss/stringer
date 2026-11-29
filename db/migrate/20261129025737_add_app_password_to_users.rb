# frozen_string_literal: true

class AddAppPasswordToUsers < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_column(:users, :app_password_digest, :string)
    add_column(:users, :google_reader_token, :string)
    add_index(
      :users,
      :google_reader_token,
      unique: true,
      algorithm: :concurrently
    )
  end
end
