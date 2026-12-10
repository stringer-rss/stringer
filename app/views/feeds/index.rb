# frozen_string_literal: true

class Views::Feeds::Index < Views::Base
  LINK_PLACEHOLDER = "\0"

  attr_accessor :feeds

  def initialize(feeds:)
    super()
    self.feeds = feeds
  end

  def page_title = t("page_titles.feeds")

  def view_template
    div(class: "action-bar") { render(Components::FeedActionBar.new) }

    if feeds.empty?
      add_some_feeds
    else
      feed_list
    end
  end

  private

  def feed_list
    div(id: "feeds-container") do
      if feeds.any?(&:group)
        grouped_feed_lists
      else
        feed_items(feeds)
      end
    end
  end

  # Groups by name, then the feeds without a group.
  def grouped_feed_lists
    grouped, ungrouped = feeds.partition(&:group)
    by_group = grouped.group_by(&:group).sort_by { it.first.name.downcase }
    by_group.each { |group, members| feed_group(group, members) }
    feed_group(nil, ungrouped) if ungrouped.any?
  end

  def feed_group(group, members)
    section(class: "feed-group") do
      render(Components::FeedGroupHeading.new(group:, feeds: members))
      feed_items(members)
    end
  end

  def feed_items(members)
    ul(class: "feed-list") do
      members.each { |feed| render(Components::FeedItem.new(feed:)) }
    end
  end

  # Split the sentence around the link so the link can be a real tag
  # instead of HTML interpolated into the translation.
  def add_some_feeds
    message = t("feeds.index.add_some_feeds", add: LINK_PLACEHOLDER)
    before, after = message.split(LINK_PLACEHOLDER, 2)

    div(id: "add-some-feeds") do
      p do
        plain(before)
        a(href: "/feeds/new") { t("feeds.index.add") }
        plain(after.to_s)
      end
    end
  end
end
