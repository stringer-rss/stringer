# frozen_string_literal: true

RSpec.describe "stories/index" do
  it "displays the stories" do
    create(:story, title: "My Story")
    login_as(default_user)

    visit news_path

    expect(page).to have_text("My Story")
  end

  it "does not display read stories" do
    create(:story, :read, title: "My Story")
    login_as(default_user)

    visit news_path

    expect(page).to have_no_text("My Story")
  end

  it "marks all stories as read" do
    create(:story, title: "My Story")
    login_as(default_user)
    visit news_path

    find_by_id("mark-all").click
    confirm_mark_all

    expect(page).to have_text("You've reached RSS Zero")
  end

  it "keeps stories unread when mark all is cancelled" do
    create(:story, title: "My Story")
    login_as(default_user)
    visit news_path

    find_by_id("mark-all").click
    # Bootstrap ignores Cancel until the modal has faded in and taken focus.
    find("#mark-all-modal:focus")
    within("#mark-all-modal") { click_on("Cancel") }

    expect(page).to have_no_css("#mark-all-modal")
  end

  it "refreshes the page" do
    login_as(default_user)
    visit news_path
    create(:story, title: "My Story")

    click_on "Refresh"

    expect(page).to have_text("My Story")
  end

  it "displays the story body when the row is clicked" do
    create(:story, title: "My Story", body: "My Body")
    login_as(default_user)
    visit news_path

    find(".story-preview", text: "My Story").click

    expect(page).to have_text("My Body")
  end

  it "closes the open story when another is clicked", :aggregate_failures do
    create(:story, title: "First Story")
    create(:story, title: "Second Story")
    login_as(default_user)
    visit news_path

    find(".story-preview", text: "First Story").click
    find(".story-preview", text: "Second Story").click

    expect(page).to have_css("li.story.open", count: 1)
    expect(find("li.story.open")).to have_text("Second Story")
  end

  def star_story(story_title)
    visit(news_path)

    find(".story-preview", text: story_title).click
    find(".story-actions .story-starred").click
  end

  it "stars from the preview row without opening the story" do
    create(:story, title: "My Story")
    login_as(default_user)
    visit(news_path)

    find(".story-preview .story-starred").click

    expect(page)
      .to have_css(".story-starred .fa-star", count: 2, visible: :all)
      .and have_no_css("li.story.open")
  end

  it "allows marking a story as starred" do
    create(:story, title: "My Story")
    login_as(default_user)

    star_story("My Story")
    expect(page).to have_css(".story-actions .story-starred .fa-star")

    visit(starred_path)
    expect(page).to have_text("My Story")
  end

  it "allows marking a story as unstarred" do
    create(:story, :starred, title: "My Story")
    login_as(default_user)

    star_story("My Story")
    expect(page).to have_css(".story-actions .story-starred .fa-star-o")

    visit(starred_path)
    expect(page).to have_no_text("My Story")
  end

  def mark_story_unread(story_title)
    visit(news_path)

    find(".story-preview", text: story_title).click
    find(".story-actions .story-keep-unread").click
    expect(page).to have_css(".story-actions .story-keep-unread .fa-check")
  end

  it "allows marking a story as unread" do
    create(:story, :starred, title: "My Story")
    login_as(default_user)
    mark_story_unread("My Story")

    visit(news_path)

    expect(page).to have_text("My Story")
  end

  def open_story_and_find_unread_icon(story_title)
    find(".story-preview", text: story_title).click
    find(".story-actions .story-keep-unread i")
  end

  it "changes the keep unread icon on toggle", :aggregate_failures do
    create(:story, title: "My Story")
    login_as(default_user)
    visit(news_path)
    find(".story-preview", text: "My Story").click
    icon = ".story-actions .story-keep-unread"

    expect(page).to have_css("#{icon} .fa-square-o")

    find(icon).click
    expect(page).to have_css("#{icon} .fa-check")

    find(icon).click
    expect(page).to have_css("#{icon} .fa-square-o")
  end

  it "persists keep unread state across page reload" do
    create(:story, title: "My Story")
    login_as(default_user)
    visit(news_path)

    find(".story-preview", text: "My Story").click
    find(".story-actions .story-keep-unread").click
    expect(page).to have_css(".story-actions .story-keep-unread .fa-check")
    visit(news_path)

    icon = open_story_and_find_unread_icon("My Story")
    expect(icon[:class]).to include("fa-check")
  end

  it "displays a download link for stories with enclosures" do
    create(
      :story,
      title: "Podcast Episode",
      enclosure_url: "http://example.com/episode.mp3"
    )
    login_as(default_user)
    visit(news_path)

    find(".story-preview", text: "Podcast Episode").click

    expect(page).to have_link(href: "http://example.com/episode.mp3")
  end

  it "does not display a download link for stories without enclosures" do
    create(:story, title: "Regular Story")
    login_as(default_user)
    visit(news_path)

    find(".story-preview", text: "Regular Story").click

    expect(page).to have_no_css("a.story-enclosure")
  end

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

  it "refreshes a story from its feed", :aggregate_failures do
    story = create(
      :story,
      title: "Podcast Episode",
      entry_id: "episode-1",
      enclosure_url: "http://example.com/dead.mp3"
    )
    serve_feed_with_entry(
      story.feed,
      entry_id: "episode-1",
      enclosure_url: "http://example.com/fixed.mp3"
    )
    login_as(default_user)
    visit(news_path)

    find(".story-preview", text: "Podcast Episode").click
    find(".story-actions .story-refresh").click

    expect(page).to have_link(href: "http://example.com/fixed.mp3")
    expect(page).to have_no_link(href: "http://example.com/dead.mp3")
  end

  def spinning_refresh_icon?
    page.evaluate_script(<<~JS)
      getComputedStyle(
        document.querySelector(".story-refresh-form[aria-busy] .fa-refresh")
      ).animationName === "fa-spin"
    JS
  end

  it "spins the refresh icon while the refresh loads", :aggregate_failures do
    story = create(:story, title: "Podcast Episode", entry_id: "episode-1")
    serve_feed_with_entry(
      story.feed, delay: 1, entry_id: "episode-1", enclosure_url: nil
    )
    login_as(default_user)
    visit(news_path)
    find(".story-preview", text: "Podcast Episode").click

    find(".story-actions .story-refresh").click

    expect(page).to have_css(".story-refresh-form[aria-busy='true']")
    expect(spinning_refresh_icon?).to be(true)
    expect(page).to have_no_css(".story-refresh-form[aria-busy]")
  end

  it "marks a story as read when opened" do
    create(:story, title: "My Story")
    login_as(default_user)
    visit news_path

    find(".story-preview", text: "My Story").click
    expect(page).to have_css(".story.read")
  end

  it "persists read state across page reload", :aggregate_failures do
    create(:story, title: "My Story")
    login_as(default_user)
    visit news_path

    find(".story-preview", text: "My Story").click
    expect(page).to have_css(".story.read")

    visit news_path
    expect(page).to have_no_text("My Story")
  end

  it "marks a story as read when opened in a background tab with ctrl-click",
     :aggregate_failures do
    create(:story, title: "My Story")
    login_as(default_user)
    visit news_path

    find(".story-preview", text: "My Story").click(:control)

    expect(page.windows.size).to eq(2)
    expect(page).to have_css(".story.read")
  end

  def middle_click(element)
    page.driver.browser.action
        .move_to(element.native)
        .pointer_down(:middle)
        .pointer_up(:middle)
        .perform
  end

  it "marks a story as read when opened in a background tab with a " \
     "middle click",
     :aggregate_failures do
    create(:story, title: "My Story", permalink: archive_path)
    login_as(default_user)
    visit news_path

    middle_click(find(".story-preview", text: "My Story"))

    expect(page.windows.size).to eq(2)
    expect(page).to have_css(".story.read:not(.open)")
  end

  it "displays stories in newest-first order by default" do
    create(:story, title: "Older Story", published: 2.days.ago)
    create(:story, title: "Newer Story", published: 1.day.ago)
    login_as(default_user)

    visit news_path

    titles = all(".story-title").map(&:text)
    expect(titles).to eq(["Newer Story", "Older Story"])
  end

  it "displays stories in oldest-first order when configured" do
    default_user.update!(stories_order: "asc")
    create(:story, title: "Older Story", published: 2.days.ago)
    create(:story, title: "Newer Story", published: 1.day.ago)
    login_as(default_user)

    visit news_path

    titles = all(".story-title").map(&:text)
    expect(titles).to eq(["Older Story", "Newer Story"])
  end

  it "groups stories by feed when the user enables grouping" do
    default_user.update!(group_stories: true)
    feed_few = create(:feed)
    feed_many = create(:feed)
    create(:story, feed: feed_few, title: "Lonely", published: 1.day.ago)
    create(:story, feed: feed_many, title: "Pair A", published: 2.days.ago)
    create(:story, feed: feed_many, title: "Pair B", published: 3.days.ago)
    login_as(default_user)

    visit news_path

    titles = all(".story-title").map(&:text)
    expect(titles).to eq(["Pair A", "Pair B", "Lonely"])
  end

  it "shows the unread count in the page title" do
    create(:story, title: "My Story")
    login_as(default_user)

    visit news_path

    expect(page).to have_title("(1)")
  end

  it "clears the unread count in the title when the last story is read",
     :aggregate_failures do
    create(:story, title: "My Story")
    login_as(default_user)
    visit news_path
    expect(page).to have_title("(1) Stories | stringer", exact: true)

    find(".story-preview", text: "My Story").click

    expect(page).to have_title("Stories | stringer", exact: true)
  end

  it "allows viewing a story with hot keys" do
    create(:story, title: "My Story", body: "My Body")
    login_as(default_user)
    visit news_path

    send_keys("j")

    expect(page).to have_text("My Body")
  end
end
