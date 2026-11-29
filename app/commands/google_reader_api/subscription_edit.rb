# frozen_string_literal: true

# Adds, removes and edits feeds, from the params apps send:
#
#   ac  "subscribe", "unsubscribe" or "edit"
#   s   one or more streams: "feed/<url>" to subscribe, "feed/<id>" otherwise
#   t   a new name for the feed
#   a   a label to move the feed into, created if it doesn't exist
#   r   a label to move the feed out of
#
# Returns whether it worked. Every feed has to be found for any to change.
module GoogleReaderAPI::SubscriptionEdit
  Stream = GoogleReaderAPI::Stream

  class << self
    def call(params, stream_ids, authorization)
      case params[:ac]
      when "subscribe" then subscribe(params, stream_ids, authorization)
      when "unsubscribe" then unsubscribe(stream_ids, authorization)
      when "edit" then edit(params, stream_ids, authorization)
      else
        authorization.skip # Nothing was looked up.
        false
      end
    end

    private

    def subscribe(params, stream_ids, authorization)
      # New feeds are created for the user, so there's no record to check.
      authorization.skip
      feeds =
        stream_ids.map do |stream_id|
          GoogleReaderAPI::Subscribe.call(stream_id, authorization)
        end
      return false if feeds.empty? || !feeds.all? { it&.persisted? }

      feeds.all? { |feed| change(feed, params, authorization) }
    end

    def unsubscribe(stream_ids, authorization)
      feeds = feeds(stream_ids, authorization)
      return false unless feeds

      feeds.each { |feed| FeedRepository.delete(feed.id) }
    end

    def edit(params, stream_ids, authorization)
      feeds = feeds(stream_ids, authorization)
      return false unless feeds

      feeds.all? { |feed| change(feed, params, authorization) }
    end

    # The user's feeds for the stream ids, or nil unless every one is found.
    def feeds(stream_ids, authorization)
      ids = Stream.feed_ids(stream_ids)
      feeds = authorization.scope(FeedRepository.fetch_by_ids(ids)).to_a
      return if ids.empty? || ids.size < stream_ids.size

      feeds if feeds.size == ids.uniq.size
    end

    def change(feed, params, authorization)
      name = { name: params[:t] }.compact_blank
      group = group_change(feed, params, authorization)

      FeedRepository.update(feed, name.merge(group))
    end

    # Moving into a label wins over moving out of one.
    def group_change(feed, params, authorization)
      add = Stream.label_name(params[:a])
      remove = Stream.label_name(params[:r])

      if add
        group = GroupRepository.find_or_create(authorization.user, add)
        { group_id: group.id }
      elsif remove && remove == feed.group_name
        { group_id: nil }
      else
        {}
      end
    end
  end
end
