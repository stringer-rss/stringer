# frozen_string_literal: true

# Every feed, with its group as a label. `icon_url` builds the full link to
# an icon, since apps need the server's host and only the controller
# knows it.
module GoogleReaderAPI::SubscriptionList
  class << self
    def call(authorization, icon_url:)
      scoped = authorization.scope(FeedRepository.list)
      feeds = scoped.includes(:group, :usable_icon)

      { subscriptions: feeds.map { |feed| subscription(feed, icon_url) } }
    end

    private

    def subscription(feed, icon_url)
      {
        id: GoogleReaderAPI::Stream.feed_id(feed),
        title: feed.name,
        categories: categories(feed.group),
        url: feed.url,
        htmlUrl: feed.site_url,
        iconUrl: feed.usable_icon ? icon_url.call(feed.usable_icon) : ""
      }
    end

    def categories(group)
      return [] unless group

      [{ id: GoogleReaderAPI::Stream.label(group), label: group.name }]
    end
  end
end
