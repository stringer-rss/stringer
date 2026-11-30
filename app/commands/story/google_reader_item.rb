# frozen_string_literal: true

# Builds one story in Google Reader's JSON item format. The starred export and
# the Google Reader API share it, but pass different ids: the export keeps the
# original entry ids and feed URLs so other readers can match stories up,
# while the API uses Stringer's own ids so apps can refer back to them.
module GoogleReaderItem
  STARRED = "user/-/state/com.google/starred"
  READ = "user/-/state/com.google/read"

  class << self
    # `text_key` names the field that holds the story's text. FreshRSS uses
    # "content" in its exports but "summary" in its API, and apps like RSS
    # Guard only read "summary", so the API passes that.
    def call(story, id:, feed_stream_id:, text_key: :content)
      {
        id:,
        **about(story),
        **fetched_at(story),
        **links(story),
        text_key => { direction: "ltr", content: story.body },
        categories: categories(story),
        origin: origin(story.feed, feed_stream_id)
      }
    end

    # Google Reader gives times as a string of microseconds.
    def usec(time)
      ((Integer(time) * 1_000_000) + time.usec).to_s
    end

    private

    def about(story)
      {
        title: story.title,
        author: story.author,
        published: Integer(story.published)
      }.compact
    end

    # When Stringer fetched the story. Unsaved stories don't have a time yet.
    def fetched_at(story)
      return {} unless story.created_at

      usec = usec(story.created_at)
      { crawlTimeMsec: usec[0...-3], timestampUsec: usec }
    end

    def links(story)
      {
        alternate: [{ href: story.permalink, type: "text/html" }],
        enclosure: enclosure(story)
      }.compact
    end

    def enclosure(story)
      [{ href: story.enclosure_url }] if story.enclosure_url.present?
    end

    def categories(story)
      [
        (STARRED if story.is_starred),
        (READ if story.is_read),
        label(story.feed.group)
      ].compact
    end

    def label(group)
      "user/-/label/#{group.name}" if group
    end

    def origin(feed, stream_id)
      { streamId: stream_id, title: feed.name, htmlUrl: feed.site_url }
    end
  end
end
