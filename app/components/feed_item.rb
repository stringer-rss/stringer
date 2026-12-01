# frozen_string_literal: true

class Components::FeedItem < Components::Base
  include Phlex::Rails::Helpers::ButtonTo

  attr_accessor :feed

  def initialize(feed:)
    super()
    self.feed = feed
  end

  def view_template
    li(class: "feed", id: "feed-#{feed.id}", data: { id: feed.id }) do
      div(class: "feed__line") do
        div(class: "feed__title-container") { title }
        div(class: "feed__actions") { actions }
      end
    end
  end

  private

  def title
    p(class: ["feed__title", ("feed__title--unread" if unread?)]) do
      status_icon
      whitespace
      render(Components::FeedIcon.new(feed:))
      a(href: "/feed/#{feed.id}") do
        plain("(#{feed.unread_stories_count}) ") if unread?
        plain(feed.name)
      end
    end
  end

  def status_icon
    i(class: status_classes, aria_hidden: "true", title: status_text.to_s)
    span(class: "sr-only") { status_text } if status_text
  end

  def status_classes
    status = feed.status
    ["fa fa-circle feed__status", ("feed__status--#{status}" if status)]
  end

  def actions
    last_updated
    read_link
    edit_link
    delete_button
  end

  def read_link
    span(class: "feed__visit") do
      a(
        class: "fa fa-external-link",
        aria_label: "visit feed site",
        href: feed.url
      )
    end
  end

  def edit_link
    span(class: "feed__edit") do
      a(class: "fa fa-edit", aria_label: "Edit", href: "/feeds/#{feed.id}/edit")
    end
  end

  def last_updated
    div(class: "feed__last-updated") do
      span(class: "feed__last-updated-label") do
        t("partials.feed.last_updated")
      end
      whitespace
      span(class: "feed__last-updated-time") { last_fetched }
    end
  end

  def last_fetched
    return t("partials.feed.last_fetched.never") unless feed.last_fetched

    I18n.l(feed.last_fetched)
  end

  def delete_button
    options = { method: :delete, class: "feed__remove" }
    button_to("/feeds/#{feed.id}", **options, aria: { label: "Delete" }) do
      a(class: "fa fa-times")
    end
  end

  def unread?
    feed.unread_stories_count.positive?
  end

  def status_text
    return t("partials.feed.status_bubble.green") if feed.green?

    fetch_error_text if feed.red?
  end

  # Feeds that failed before reasons were saved have no fetch_error.
  def fetch_error_text
    t(feed.fetch_error || "other", scope: "feeds.fetch_errors")
  end
end
