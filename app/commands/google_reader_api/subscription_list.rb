# frozen_string_literal: true

# Every feed, with its group as a label.
module GoogleReaderAPI::SubscriptionList
  class << self
    def call(authorization)
      feeds = authorization.scope(FeedRepository.list).includes(:group)

      { subscriptions: feeds.map { |feed| subscription(feed) } }
    end

    private

    # Stringer doesn't store the site's home page, so htmlUrl uses the feed's.
    def subscription(feed)
      {
        id: GoogleReaderAPI::Stream.feed_id(feed),
        title: feed.name,
        categories: categories(feed.group),
        url: feed.url,
        htmlUrl: feed.url,
        iconUrl: ""
      }
    end

    def categories(group)
      return [] unless group

      [{ id: GoogleReaderAPI::Stream.label(group), label: group.name }]
    end
  end
end
