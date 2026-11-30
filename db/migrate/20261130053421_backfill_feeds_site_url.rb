# frozen_string_literal: true

# Starts every feed's site URL as its feed URL. The next fetch replaces it
# with the site's own link. The constraint is checked for new rows now and
# validated for existing ones in the next migration.
class BackfillFeedsSiteUrl < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  # The app's Feed model may change later, so use a bare one here.
  class MigrationFeed < ActiveRecord::Base
    self.table_name = "feeds"
  end

  def up
    MigrationFeed.where(site_url: nil).in_batches do |feeds|
      feeds.update_all("site_url = url")
    end
    add_check_constraint(
      :feeds,
      "site_url IS NOT NULL",
      name: "feeds_site_url_null",
      validate: false
    )
  end

  def down
    remove_check_constraint(:feeds, name: "feeds_site_url_null")
  end
end
