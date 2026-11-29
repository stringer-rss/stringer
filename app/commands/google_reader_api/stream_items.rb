# frozen_string_literal: true

# One page of a stream's stories, from the params apps send:
#
#   s   the stream id (reading list when missing)
#   xt  a state to leave out, like read
#   it  a state to require, like starred
#   ot  the oldest fetch time to include, in seconds
#   nt  only stories fetched before this time, in seconds
#
# Despite the names, "ot" is a start time and "nt" an end time, as in
# FreshRSS and FeedHQ. Apps send "ot" to ask for anything since a date.
#   n   how many stories, up to MAX_COUNT
#   r   "o" for oldest first; newest first otherwise
#   c   the continuation from the previous page
#
# Returns the stories and the continuation for the next page, if any. The
# continuation is the last story's id.
module GoogleReaderAPI::StreamItems
  DEFAULT_COUNT = 20
  MAX_COUNT = 1000

  Page = Data.define(:stories, :continuation)

  class << self
    def call(params, authorization)
      filters = filters(params, authorization)
      # Scoped before checking for an unknown stream, so the request still
      # counts as authorized when it returns nothing.
      stories = authorization.scope(StoryRepository.stream(**filters.to_h))
      return Page.new(stories: [], continuation: nil) unless filters

      page(stories, params, count(params[:n]))
    end

    private

    def filters(params, authorization)
      stream = params[:s].presence || GoogleReaderAPI::Stream::READING_LIST
      filters = GoogleReaderAPI::Stream.filters(stream, authorization)
      return unless filters

      filters
        .merge(GoogleReaderAPI::Stream.filters(params[:it], authorization).to_h)
        .merge(GoogleReaderAPI::Stream.exclude_filters(params[:xt]))
        .merge(fetched(params))
    end

    def fetched(params)
      after = time(params[:ot])
      before = time(params[:nt])
      return {} unless after || before

      { fetched: after...before }
    end

    def time(seconds)
      seconds = Integer(seconds, 10, exception: false) if seconds
      Time.zone.at(seconds) if seconds
    end

    def count(value)
      count = Integer(value.to_s, 10, exception: false) || DEFAULT_COUNT
      count.clamp(1, MAX_COUNT)
    end

    # Loads one extra story to tell whether there's another page.
    def page(stories, params, count)
      stories = StoryRepository.page_by_id(
        stories,
        order: params[:r] == "o" ? :asc : :desc,
        after_id: Integer(params[:c].to_s, 10, exception: false),
        limit: count + 1
      ).includes(feed: :group).to_a
      return Page.new(stories:, continuation: nil) if stories.size <= count

      stories = stories.first(count)
      Page.new(stories:, continuation: stories.last.id.to_s)
    end
  end
end
