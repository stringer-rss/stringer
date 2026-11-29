# frozen_string_literal: true

# Marks a stream's stories read: everything, a feed or a group. Apps send a
# time in microseconds ("ts") to limit it to stories fetched up to then, so
# stories that arrive while an app is syncing stay unread.
module GoogleReaderAPI::MarkAllAsRead
  class << self
    def call(stream_id:, fetched_until_usec:, authorization:)
      filters = GoogleReaderAPI::Stream.filters(stream_id, authorization)
      # Scoped before checking for an unknown stream, so the request still
      # counts as authorized when it changes nothing.
      stories = authorization.scope(
        StoryRepository.stream(**filters.to_h, **fetched(fetched_until_usec))
      )
      return unless filters

      StoryRepository.update_all(stories.unread, is_read: true)
    end

    private

    def fetched(until_usec)
      usec = Integer(until_usec.to_s, 10, exception: false)
      return {} unless usec

      { fetched: ..Time.zone.at(Rational(usec, 1_000_000)) }
    end
  end
end
