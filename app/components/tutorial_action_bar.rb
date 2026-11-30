# frozen_string_literal: true

class Components::TutorialActionBar < Components::Base
  include Components::IconButtons

  def view_template
    nav(class: "action-bar__nav") do
      div { left_buttons }
      render(Components::LoggedInAs.new)
      div { right_buttons }
    end
  end

  private

  def left_buttons
    title = t("partials.action_bar.mark_all")
    a(class: ICON_BUTTON, id: "mark-all", title:) { i(class: "fa fa-check") }
    whitespace
    title = t("partials.action_bar.refresh")
    a(class: ICON_BUTTON, href: "/", id: "refresh", title:) do
      i(class: "fa fa-refresh")
    end
  end

  def right_buttons
    title = t("partials.action_bar.view_feeds")
    a(class: PRIMARY_ICON_BUTTON, id: "feeds", href: "/feeds", title:) do
      i(class: "fa fa-list")
    end
    whitespace
    title = t("partials.action_bar.add_feed")
    a(class: PRIMARY_ICON_BUTTON, id: "add-feed", href: "/feeds/new", title:) do
      i(class: "fa fa-plus")
    end
  end
end
