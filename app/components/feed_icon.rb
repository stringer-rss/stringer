# frozen_string_literal: true

# A feed's site icon, or a generic feed symbol the same size when it has
# none, so feed names line up. The URL carries the fetch time, so browsers
# can cache it for good and still pick up a new icon.
class Components::FeedIcon < Components::Base
  attr_accessor :feed

  def initialize(feed:)
    super()
    self.feed = feed
  end

  def view_template
    icon = feed&.usable_icon
    return default_icon unless icon

    img(
      class: "feed-icon",
      src: feed_icon_path(feed, v: Integer(icon.fetched_at)),
      alt: "",
      width: 16,
      height: 16,
      loading: "lazy"
    )
  end

  private

  def default_icon
    span(class: "feed-icon feed-icon--default") do
      i(class: "fa fa-rss feed-icon__symbol", aria_hidden: "true")
    end
  end
end
