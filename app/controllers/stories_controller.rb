# frozen_string_literal: true

class StoriesController < ApplicationController
  def index
    order = current_user.stories_order
    scope =
      if current_user.group_stories
        StoryRepository.unread_grouped_by_feed(order:)
      else
        StoryRepository.unread(order:)
      end

    stories = authorization.scope(scope)
    render(Views::Stories::Index.new(stories:))
  end

  def refresh
    story = authorization.check(StoryRepository.fetch(params[:id]))

    # The refresh form submits inside the story's Turbo Frame, which swaps in
    # this response. On failure, render the story unchanged so the frame
    # still finds its content.
    status = RefreshFromFeed.call(story) ? :ok : :unprocessable_content
    render(Components::StoryFrame.new(story:), layout: false, status:)
  end

  # Responds with a Turbo Stream that replaces both of the story's star
  # buttons.
  def star
    story = authorization.check(StoryRepository.fetch(params[:id]))
    story.update!(is_starred: params[:starred] == "true")

    render_replacements(Components::StoryStar.replacements(story))
  end

  # Keeping a story unread also marks it unread; turning it off marks it
  # read. Responds with a Turbo Stream that replaces the keep unread button.
  def keep_unread
    story = authorization.check(StoryRepository.fetch(params[:id]))
    keep_unread = params[:keep_unread] == "true"
    story.update!(keep_unread:, is_read: !keep_unread)

    render_replacements(Components::StoryKeepUnread.replacements(story))
  end

  # Marks the story read when it opens, unless it's kept unread. Responds
  # with a Turbo Stream that replaces the keep unread form with the saved
  # state, which the story controller copies onto the story.
  def read
    story = authorization.check(StoryRepository.fetch(params[:id]))
    story.update!(is_read: true) unless story.keep_unread

    render_replacements(Components::StoryKeepUnread.replacements(story))
  end

  def mark_all_as_read
    stories = authorization.scope(Story.where(id: params[:story_ids]))
    MarkAllAsRead.call(stories.ids)

    redirect_to("/news")
  end

  def archived
    stories = StoryRepository.read(params[:page], query: search_query)
    stories = authorization.scope(stories)
    render(Views::Stories::Archived.new(stories:, query: search_query))
  end

  def starred
    stories = StoryRepository.starred(params[:page], query: search_query)
    stories = authorization.scope(stories)
    render(Views::Stories::Starred.new(stories:, query: search_query))
  end

  private

  def search_query
    params[:query].to_s.strip.presence
  end

  def render_replacements(replacements)
    render(
      Components::ReplaceStream.new(replacements),
      layout: false,
      content_type: "text/vnd.turbo-stream.html"
    )
  end
end
