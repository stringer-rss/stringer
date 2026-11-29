# frozen_string_literal: true

# Adds a feed by URL and says how it went, in the shape FreshRSS uses.
module GoogleReaderAPI::QuickAdd
  NOT_FOUND = "No feed found at this URL"

  class << self
    def call(url, authorization)
      feed = GoogleReaderAPI::Subscribe.call(url, authorization)
      return added(url, feed) if feed&.persisted?

      { numResults: 0, query: url, error: feed&.error_messages || NOT_FOUND }
    end

    private

    def added(url, feed)
      {
        numResults: 1,
        query: url,
        streamId: GoogleReaderAPI::Stream.feed_id(feed),
        streamName: feed.name
      }
    end
  end
end
