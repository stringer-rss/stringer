# frozen_string_literal: true

# Builds the Google Reader JSON format that readers like FreshRSS and Inoreader
# use for exporting and importing starred items.
module ExportStarredStories
  class << self
    def call(stories)
      {
        id: GoogleReaderItem::STARRED,
        title: "Starred stories from Stringer",
        updated: Time.current.to_i,
        items: stories.map { |story| item(story) }
      }.to_json
    end

    private

    # Keeps the original entry ids and feed URLs, so other readers can match
    # the stories up with their own copies.
    def item(story)
      GoogleReaderItem.call(
        story,
        id: story.entry_id,
        feed_stream_id: "feed/#{story.feed.url}"
      )
    end
  end
end
