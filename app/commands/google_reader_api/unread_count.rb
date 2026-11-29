# frozen_string_literal: true

# Unread counts for each feed and group with unread stories, plus the total.
module GoogleReaderAPI::UnreadCount
  MAX = 1000

  # How many unread stories, and when the newest one was fetched.
  Count =
    Data.define(:count, :newest) do
      def +(other)
        Count.new(count + other.count, [newest, other.newest].max)
      end
    end

  class << self
    def call(authorization)
      feed_counts = feed_counts(authorization)
      feeds = feeds(authorization, feed_counts.keys)
      counts = {
        **feed_stream_counts(feeds, feed_counts),
        **label_counts(feeds, feed_counts),
        **total(feed_counts)
      }

      { max: MAX, unreadcounts: counts.map { |id, count| json(id, count) } }
    end

    private

    def feed_counts(authorization)
      stories = authorization.scope(StoryRepository.stream)
      counts = StoryRepository.unread_counts_by_feed(stories)
      counts.to_h { |id, count, newest| [id, Count.new(count, newest)] }
    end

    def feeds(authorization, ids)
      authorization.scope(FeedRepository.fetch_by_ids(ids)).includes(:group)
    end

    def feed_stream_counts(feeds, feed_counts)
      feeds.to_h do |feed|
        [GoogleReaderAPI::Stream.feed_id(feed), feed_counts[feed.id]]
      end
    end

    def label_counts(feeds, feed_counts)
      feeds.select(&:group).group_by(&:group).to_h do |group, group_feeds|
        count = group_feeds.map { |feed| feed_counts[feed.id] }.reduce(:+)
        [GoogleReaderAPI::Stream.label(group), count]
      end
    end

    def total(feed_counts)
      return {} if feed_counts.empty?

      { GoogleReaderAPI::Stream::READING_LIST => feed_counts.values.reduce(:+) }
    end

    def json(id, count)
      {
        id:,
        count: count.count,
        newestItemTimestampUsec: GoogleReaderItem.usec(count.newest)
      }
    end
  end
end
