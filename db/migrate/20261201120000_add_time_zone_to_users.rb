# frozen_string_literal: true

# Existing users get UTC, which is what they've been seeing. New users get
# their browser's time zone at signup, so the column keeps no default.
class AddTimeZoneToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column(:users, :time_zone, :string, default: "UTC", null: false)
    change_column_default(:users, :time_zone, from: "UTC", to: nil)
  end
end
