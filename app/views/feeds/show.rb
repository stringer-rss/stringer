# frozen_string_literal: true

class Views::Feeds::Show < Views::Base
  attr_accessor :feed, :stories, :unread_stories

  def initialize(feed:, stories:, unread_stories:)
    super()
    self.feed = feed
    self.stories = stories
    self.unread_stories = unread_stories
  end

  def page_title = feed.name

  def unread_count = unread_stories.count

  def view_template
    refresh_href = "/feed/#{feed.id}"
    div(class: "action-bar") do
      render(Components::StorySourceActionBar.new(refresh_href:))
    end
    render(Components::MarkAllAsReadModal.new(stories: unread_stories))

    div(class: "source-heading") { feed.name }

    render(Components::StoryList.new(stories:, title: site_title))
  end
end
