# frozen_string_literal: true

module Feed::FetchOne
  class << self
    def call(feed)
      raw_feed = fetch_raw_feed(feed)

      new_entries_from(feed, raw_feed).each do |entry|
        StoryRepository.add(entry, feed)
      end

      update_feed(feed, raw_feed)
      FeedRepository.mark_fetched(feed)
      fetch_icon(feed)
    rescue StandardError => e
      record_failure(feed, e)
    end

    private

    def record_failure(feed, error)
      category = Feed::ClassifyError.call(error)
      message = "#{error.class}: #{error.message}"
      FeedRepository.mark_failed(feed, error: category, message:)

      Rails.logger.error(
        "Failed to fetch #{feed.url} (#{category}): #{message}"
      )
    end

    def update_feed(feed, raw_feed)
      FeedRepository.update_last_fetched(feed, raw_feed.last_modified)
      FeedRepository.update_site_url(feed, raw_feed.url)
    end

    # In its own job, so a missing icon never marks the feed as failing.
    def fetch_icon(feed)
      return unless FeedIconRepository.stale?(feed)

      CallableJob.perform_later(Feed::FetchIcon, feed)
    end

    def fetch_raw_feed(feed)
      response = SafeFetch.body(feed.url)
      Feedjira.parse(response)
    end

    def new_entries_from(feed, raw_feed)
      Feed::FindNewStories.call(raw_feed, feed.id)
    end
  end
end
