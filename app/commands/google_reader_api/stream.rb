# frozen_string_literal: true

# Google Reader names each list of stories with a stream id, like
# "feed/12", "user/-/label/Tech" or "user/-/state/com.google/starred". This
# turns one into the story filters StoryRepository.stream takes.
module GoogleReaderAPI::Stream
  READING_LIST = "user/-/state/com.google/reading-list"
  STARRED = GoogleReaderItem::STARRED
  READ = GoogleReaderItem::READ
  KEPT_UNREAD = "user/-/state/com.google/kept-unread"
  LABEL_PREFIX = "user/-/label/"

  STATES = {
    READING_LIST => {},
    STARRED => { is_starred: true },
    READ => { is_read: true }
  }.freeze

  class << self
    def feed_id(feed) = "feed/#{feed.id}"

    def label(group) = "#{LABEL_PREFIX}#{group.name}"

    # The filters for a stream, or nil when Stringer has no such stream.
    def filters(stream_id, authorization)
      stream_id = normalize(stream_id)

      if STATES.key?(stream_id)
        STATES[stream_id]
      elsif (feed_id = stream_id[%r{\Afeed/(\d+)\z}, 1])
        { feed_id: Integer(feed_id) }
      elsif stream_id.start_with?(LABEL_PREFIX)
        group_filters(stream_id.delete_prefix(LABEL_PREFIX), authorization)
      end
    end

    # The filters that leave out a stream's stories, as used by the "xt"
    # param. Only read and starred can be left out.
    def exclude_filters(stream_id)
      case normalize(stream_id)
      when READ then { is_read: false }
      when STARRED then { is_starred: false }
      else {}
      end
    end

    # Apps may send the user's id in place of "-", as in "user/1/label/Tech".
    def normalize(stream_id)
      stream_id.to_s.sub(%r{\Auser/[^/]+/}, "user/-/")
    end

    private

    def group_filters(name, authorization)
      group = authorization.scope(GroupRepository.list).find_by(name:)
      { group_id: group.id } if group
    end
  end
end
