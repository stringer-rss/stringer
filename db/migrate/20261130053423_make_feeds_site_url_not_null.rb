# frozen_string_literal: true

# Validating the check constraint first lets Postgres set NOT NULL without
# scanning the table again while it's locked.
class MakeFeedsSiteUrlNotNull < ActiveRecord::Migration[8.1]
  def up
    validate_check_constraint(:feeds, name: "feeds_site_url_null")
    change_column_null(:feeds, :site_url, false)
    remove_check_constraint(:feeds, name: "feeds_site_url_null")
  end

  def down
    add_check_constraint(
      :feeds,
      "site_url IS NOT NULL",
      name: "feeds_site_url_null",
      validate: false
    )
    change_column_null(:feeds, :site_url, true)
  end
end
