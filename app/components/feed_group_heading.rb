# frozen_string_literal: true

# A group's name and unread count above its feeds on the feeds page, linking
# to the group's stories. Without a group it heads the ungrouped feeds.
class Components::FeedGroupHeading < Components::Base
  attr_accessor :group, :feeds

  def initialize(group:, feeds:)
    super()
    self.group = group
    self.feeds = feeds
  end

  def view_template
    h2(class: classes) do
      if group
        a(href: "/groups/#{group.id}", class: "feed-group__link") { label }
      else
        label
      end
    end
  end

  private

  def classes
    ["feed-group__heading", ("feed-group__heading--unread" if unread?)]
  end

  def label
    plain("(#{unread_count}) ") if unread?
    plain(group ? group.name : t("feeds.index.ungrouped"))
  end

  def unread_count
    feeds.sum(&:unread_stories_count)
  end

  def unread?
    unread_count.positive?
  end
end
