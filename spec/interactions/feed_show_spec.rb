# frozen_string_literal: true

RSpec.describe "feeds/show" do
  def create_and_visit_feed(story_title: nil)
    feed = create(:feed)
    create(:story, feed:, title: story_title) if story_title
    visit("/feed/#{feed.id}")
    feed
  end

  it "displays the feed name" do
    login_as(default_user)

    feed = create_and_visit_feed

    expect(page).to have_text(feed.name)
  end

  it "displays stories for the feed" do
    login_as(default_user)

    create_and_visit_feed(story_title: "My Story")

    expect(page).to have_text("My Story")
  end

  it "marks all stories as read" do
    login_as(default_user)
    create_and_visit_feed(story_title: "My Story")

    find_by_id("mark-all").click
    confirm_mark_all

    expect(page).to have_text("You've reached RSS Zero")
  end

  it "refreshes the feed" do
    login_as(default_user)
    feed = create_and_visit_feed
    create(:story, feed:, title: "New Story")

    find_by_id("refresh").click

    expect(page).to have_text("New Story")
  end

  it "marks all stories as read with A hotkey" do
    login_as(default_user)
    create_and_visit_feed(story_title: "My Story")

    send_keys("A")
    confirm_mark_all

    expect(page).to have_text("You've reached RSS Zero")
  end

  it "refreshes the feed with r hotkey" do
    login_as(default_user)
    feed = create_and_visit_feed
    create(:story, feed:, title: "New Story")

    send_keys("r")

    expect(page).to have_text("New Story")
  end

  it "navigates to add feed with a hotkey" do
    login_as(default_user)
    create_and_visit_feed

    send_keys("a")

    expect(page).to have_current_path(feeds_new_path)
  end

  it "displays read stories for the feed" do
    login_as(default_user)
    feed = create(:feed)
    create(:story, :read, feed:, title: "Read Story")

    visit("/feed/#{feed.id}")

    expect(page).to have_text("Read Story")
  end

  it "navigates home with the home button" do
    login_as(default_user)
    create_and_visit_feed

    find_by_id("home").click

    expect(page).to have_current_path(news_path)
  end

  it "shows the unread count in the page title" do
    login_as(default_user)
    create_and_visit_feed(story_title: "My Story")

    expect(page).to have_title("(1)")
  end

  it "only marks stories from the current feed as read" do
    login_as(default_user)
    other_feed = create(:feed)
    create(:story, feed: other_feed, title: "Other Story")
    create_and_visit_feed(story_title: "Feed Story")

    find_by_id("mark-all").click
    confirm_mark_all
    visit(news_path)

    expect(page).to have_text("Other Story")
  end
end
