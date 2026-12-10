# frozen_string_literal: true

class Views::Groups::Show < Views::Base
  attr_accessor :group, :stories

  def initialize(group:, stories:)
    super()
    self.group = group
    self.stories = stories
  end

  def page_title = group.name

  def unread_count = stories.count

  def view_template
    action_bar
    render(Components::MarkAllAsReadModal.new(stories:))

    div(class: "source-heading") { group.name }

    if stories.empty?
      render(Components::Zen.new)
    else
      render(Components::StoryList.new(stories:, title: site_title))
    end
  end

  private

  def action_bar
    refresh_href = "/groups/#{group.id}"
    div(class: "action-bar") do
      render(Components::StorySourceActionBar.new(refresh_href:))
    end
  end
end
