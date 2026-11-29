# frozen_string_literal: true

# Adds a feed by URL, as the "Add feed" page does: finds the feed now and
# fetches its stories in the background. Some apps put "feed/" before the
# URL, as in a stream id. Returns the feed, which has errors when it couldn't
# be saved, or nil when no feed was found at the URL.
module GoogleReaderAPI::Subscribe
  def self.call(url, authorization)
    # The feed is created for the user, so there's no record to check.
    authorization.skip
    url = url.to_s.delete_prefix("feed/")
    feed = Feed::Create.call(url, user: authorization.user) || nil
    return feed unless feed&.persisted?

    CallableJob.perform_later(Feed::FetchOne, feed)
    feed
  end
end
