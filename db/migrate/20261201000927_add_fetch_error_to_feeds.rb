# frozen_string_literal: true

class AddFetchErrorToFeeds < ActiveRecord::Migration[8.1]
  def change
    add_column(:feeds, :fetch_error, :string)
    add_column(:feeds, :fetch_error_message, :text)
  end
end
