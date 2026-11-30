# frozen_string_literal: true

# Imports an OPML file sent as the request body, as the web import does, then
# fetches the user's feeds so the new ones get stories. Returns false when
# the file has no feeds, since the OPML parser doesn't raise on bad files.
module GoogleReaderAPI::SubscriptionImport
  def self.call(opml, authorization)
    # Feeds are created for the user, so there's no record to check.
    authorization.skip
    return false if OpmlParser.call(opml).empty?

    Feed::ImportFromOpml.call(opml, user: authorization.user)
    CallableJob.perform_later(Feed::FetchAllForUser, authorization.user)
    true
  end
end
