# frozen_string_literal: true

# Builds the Google Reader JSON format that readers like FreshRSS and Inoreader
# use for exporting and importing starred items.
module ExportStarredStories
  STARRED = "user/-/state/com.google/starred"
  READ = "user/-/state/com.google/read"

  class << self
    def call(stories)
      {
        id: STARRED,
        title: "Starred stories from Stringer",
        updated: Time.current.to_i,
        items: stories.map { |story| item(story) }
      }.to_json
    end

    private

    def item(story)
      {
        id: story.entry_id,
        title: story.title,
        published: Integer(story.published),
        alternate: [{ href: story.permalink, type: "text/html" }],
        content: { direction: "ltr", content: story.body },
        enclosure: enclosure(story),
        categories: categories(story),
        origin: origin(story.feed)
      }.compact
    end

    def enclosure(story)
      [{ href: story.enclosure_url }] if story.enclosure_url.present?
    end

    def categories(story)
      [STARRED, (READ if story.is_read), label(story.feed.group)].compact
    end

    def label(group)
      "user/-/label/#{group.name}" if group
    end

    # Stringer doesn't store the site's home page, so htmlUrl uses the feed's.
    def origin(feed)
      { streamId: "feed/#{feed.url}", title: feed.name, htmlUrl: feed.url }
    end
  end
end
