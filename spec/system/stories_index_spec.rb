# frozen_string_literal: true

RSpec.describe "stories/index" do
  def updated_feed_entry(entry_id:, enclosure_url:)
    double(
      guid: entry_id,
      title: "Podcast Episode",
      url: "http://example.com/episode",
      published: Time.zone.now,
      content: "Show notes",
      enclosure_url:
    )
  end

  def serve_feed_with_entry(feed, delay: nil, **entry_options)
    server = FeedServer.new
    entry = updated_feed_entry(**entry_options)
    server.response = GenerateXml.call(feed, [entry])
    server.delay = delay
    feed.update!(url: server.url)

    # The local FeedServer binds to loopback, which the SSRF guard blocks.
    # Treat addresses as public so the refresh fetch can reach it.
    allow(PrivateAddressCheck)
      .to receive(:resolves_to_private_address?).and_return(false)
  end

  def spinning_refresh_icon?
    page.evaluate_script(<<~JS)
      getComputedStyle(
        document.querySelector(".story__refresh-form[aria-busy] .fa-refresh")
      ).animationName === "fa-spin"
    JS
  end

  it "spins the refresh icon while the refresh loads" do
    story = create(:story, title: "Podcast Episode", entry_id: "episode-1")
    serve_feed_with_entry(
      story.feed, delay: 1, entry_id: "episode-1", enclosure_url: nil
    )
    login_as(default_user)
    visit(news_path)
    find(".story__preview", text: "Podcast Episode").click

    find(".story__actions .story__refresh").click

    expect(page).to have_css(".story__refresh-form[aria-busy='true']")
    expect(spinning_refresh_icon?).to be(true)
    expect(page).to have_no_css(".story__refresh-form[aria-busy]")
  end

  it "marks a story as read when opened in a background tab with ctrl-click" do
    create(:story, title: "My Story")
    login_as(default_user)
    visit news_path

    find(".story__preview", text: "My Story").click(:control)

    expect(page.windows.size).to eq(2)
    expect(page).to have_css(".story--read")
  end

  def middle_click(element)
    page.driver.browser.action
        .move_to(element.native)
        .pointer_down(:middle)
        .pointer_up(:middle)
        .perform
  end

  it "marks a story as read when opened in a background tab with a " \
     "middle click" do
    create(:story, title: "My Story", permalink: archive_path)
    login_as(default_user)
    visit news_path

    middle_click(find(".story__preview", text: "My Story"))

    expect(page.windows.size).to eq(2)
    expect(page).to have_css(".story--read:not(.story--open)")
  end
end
