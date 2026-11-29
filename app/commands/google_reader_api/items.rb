# frozen_string_literal: true

# A list of full stories, as the stream contents endpoints return them.
module GoogleReaderAPI::Items
  def self.call(stream_id, stories)
    {
      id: stream_id.presence || GoogleReaderAPI::Stream::READING_LIST,
      updated: Time.current.to_i,
      items: stories.map { |story| item(story) }
    }
  end

  def self.item(story)
    GoogleReaderItem.call(
      story,
      id: GoogleReaderAPI::ItemId.long(story.id),
      feed_stream_id: GoogleReaderAPI::Stream.feed_id(story.feed),
      text_key: :summary
    )
  end
end
