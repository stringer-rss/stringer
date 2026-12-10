# frozen_string_literal: true

# The action bar on a page of one feed's or one group's stories. Refresh
# reloads that page.
class Components::StorySourceActionBar < Components::Base
  include Components::IconButtons

  NAV_DATA = {
    controller: "hotkeys",
    action: "keydown@document->hotkeys#handleKeydown"
  }.freeze

  PRIMARY_BUTTONS = [
    {
      icon: "fa-star",
      id: "starred",
      href: "/starred",
      title: "partials.action_bar.starred_stories"
    },
    {
      icon: "fa-clock-o",
      id: "archive",
      href: "/archive",
      title: "partials.action_bar.archived_stories"
    },
    {
      icon: "fa-list",
      id: "feeds",
      href: "/feeds",
      title: "partials.action_bar.view_feeds"
    },
    {
      icon: "fa-folder",
      id: "groups",
      href: "/groups",
      title: "partials.action_bar.groups"
    },
    {
      icon: "fa-plus",
      id: "add-feed",
      href: "/feeds/new",
      hotkey: "a",
      title: "partials.action_bar.add_feed"
    }
  ].freeze

  attr_accessor :refresh_href

  def initialize(refresh_href:)
    super()
    self.refresh_href = refresh_href
  end

  def view_template
    nav(class: "action-bar__nav", data: NAV_DATA) do
      div { left_buttons }
      div { PRIMARY_BUTTONS.each { |button| primary_button(**button) } }
    end
  end

  private

  def left_buttons
    home_button
    whitespace
    mark_all_button
    whitespace
    refresh_button
  end

  def home_button
    title = t("partials.feed_action_bar.home")
    a(class: ICON_BUTTON, id: "home", href: "/news", title:) do
      i(class: "fa fa-reply")
    end
  end

  def mark_all_button
    title = t("partials.action_bar.mark_all")
    button(
      type: "button",
      class: ICON_BUTTON,
      id: "mark-all",
      title:,
      aria_label: title,
      data: hotkey("A"),
      **Components::MarkAllAsReadModal::OPEN_ATTRS
    ) { i(class: "fa fa-check") }
  end

  def refresh_button
    title = t("partials.action_bar.refresh")
    href = refresh_href
    a(class: ICON_BUTTON, id: "refresh", href:, title:, data: hotkey("r")) do
      i(class: "fa fa-refresh")
    end
  end

  def primary_button(icon:, title:, hotkey: nil, **attrs)
    whitespace
    data = hotkey ? hotkey(hotkey) : {}
    a(class: PRIMARY_ICON_BUTTON, title: t(title), data:, **attrs) do
      i(class: "fa #{icon}")
    end
  end

  def hotkey(key)
    { hotkeys_target: "click", hotkey: key }
  end
end
