# frozen_string_literal: true

class Components::StoriesActionBar < Components::Base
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
      hotkey: "f",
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

  def view_template
    nav(class: "action-bar__nav", data: NAV_DATA) do
      div do
        mark_all_button
        whitespace
        refresh_button
      end
      render(Components::LoggedInAs.new)
      div { PRIMARY_BUTTONS.each { |button| primary_button(**button) } }
    end
  end

  private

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
    data = hotkey("r")
    a(class: ICON_BUTTON, href: "/", id: "refresh", title:, data:) do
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
