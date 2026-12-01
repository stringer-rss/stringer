# frozen_string_literal: true

class FeedRepository
  extend UrlHelpers

  MIN_YEAR = 1970

  def self.fetch(id)
    Feed.find(id)
  end

  def self.fetch_by_ids(ids)
    Feed.where(id: ids)
  end

  def self.update_feed(feed, name, url, group_id = nil)
    feed.name = name
    feed.url = url
    feed.group_id = group_id
    feed.save
  end

  def self.update(feed, attributes)
    feed.update(attributes)
  end

  # Keeps the current site URL when the feed's link is missing or isn't an
  # http(s) URL. Relative links are resolved against the feed URL.
  def self.update_site_url(feed, link)
    site_url = safe_normalize_url(link, feed.url)
    feed.update(site_url:) if site_url
  end

  def self.update_last_fetched(feed, timestamp)
    return unless valid_timestamp?(timestamp, feed.last_fetched)

    feed.last_fetched = timestamp
    feed.save
  end

  def self.delete(feed_id)
    Feed.destroy(feed_id)
  end

  def self.mark_fetched(feed)
    feed.update(status: :green, fetch_error: nil, fetch_error_message: nil)
  end

  def self.mark_failed(feed, error:, message:)
    feed.update(status: :red, fetch_error: error, fetch_error_message: message)
  end

  def self.list
    Feed.order(Feed.arel_table[:name].lower)
  end

  def self.in_group
    Feed.where.not(group_id: nil)
  end

  def self.valid_timestamp?(new_timestamp, current_timestamp)
    new_timestamp && new_timestamp.year >= MIN_YEAR &&
      (current_timestamp.nil? || new_timestamp > current_timestamp)
  end
end
