# frozen_string_literal: true

RSpec.describe Components::FeedIcon do
  def render_icon(feed)
    html =
      ApplicationController.render(described_class.new(feed:), layout: false)
    Capybara.string(html)
  end

  it "shows the icon, with its fetch time in the URL" do
    icon = create(:feed_icon, fetched_at: Time.zone.at(100))

    src = "/feeds/#{icon.feed_id}/icon?v=100"
    expect(render_icon(icon.feed)).to have_css("img.feed-icon[src='#{src}']")
  end

  it "shows the default symbol when the lookup found no icon" do
    icon = create(:feed_icon, :not_found)

    expect(render_icon(icon.feed)).to have_css(".feed-icon--default .fa-rss")
  end

  it "shows the default symbol without a feed" do
    expect(render_icon(nil)).to have_css(".feed-icon--default .fa-rss")
  end
end
