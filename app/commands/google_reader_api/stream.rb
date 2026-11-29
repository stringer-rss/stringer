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

  def self.feed_id(feed) = "feed/#{feed.id}"

  def self.label(group) = "#{LABEL_PREFIX}#{group.name}"

  # The filters for a stream, or nil when Stringer has no such stream.
  def self.filters(stream_id, authorization)
    stream_id = normalize(stream_id)

    if STATES.key?(stream_id)
      STATES[stream_id]
    elsif (feed_id = stream_id[%r{\Afeed/(\d+)\z}, 1])
      { feed_id: Integer(feed_id) }
    elsif stream_id.start_with?(LABEL_PREFIX)
      group = group(stream_id, authorization)
      { group_id: group.id } if group
    end
  end

  # The group name in a label stream id, or nil for other streams.
  def self.label_name(stream_id)
    stream_id = normalize(stream_id)
    return unless stream_id.start_with?(LABEL_PREFIX)

    stream_id.delete_prefix(LABEL_PREFIX).presence
  end

  # The user's group for a label stream id, or nil.
  def self.group(stream_id, authorization)
    groups = authorization.scope(GroupRepository.list)
    name = label_name(stream_id)
    groups.find_by(name:) if name
  end

  # The feed ids in "feed/<id>" stream ids, leaving out anything else.
  def self.feed_ids(stream_ids)
    stream_ids.grep(%r{\Afeed/(\d+)\z}) { Integer(Regexp.last_match(1), 10) }
  end

  # The filters that leave out a stream's stories, as used by the "xt"
  # param. Only read and starred can be left out.
  def self.exclude_filters(stream_id)
    case normalize(stream_id)
    when READ then { is_read: false }
    when STARRED then { is_starred: false }
    else {}
    end
  end

  # Apps may send the user's id in place of "-", as in "user/1/label/Tech".
  def self.normalize(stream_id)
    stream_id.to_s.sub(%r{\Auser/[^/]+/}, "user/-/")
  end
end
