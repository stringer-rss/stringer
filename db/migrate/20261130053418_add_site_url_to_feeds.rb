# frozen_string_literal: true

class AddSiteUrlToFeeds < ActiveRecord::Migration[8.1]
  def change
    add_column(:feeds, :site_url, :text)
  end
end
