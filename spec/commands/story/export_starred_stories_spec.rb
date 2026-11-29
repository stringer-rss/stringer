# frozen_string_literal: true

RSpec.describe ExportStarredStories do
  def export(stories)
    JSON.parse(described_class.call(stories))
  end

  def item_for(story)
    export([story])["items"].sole
  end

  def tech_story
    build(:story, feed: build(:feed, group: build(:group, name: "Tech")))
  end

  it "describes the list as starred items" do
    expected = {
      "id" => "user/-/state/com.google/starred",
      "title" => "Starred stories from Stringer"
    }
    expect(export([])).to include(expected)
  end

  it "includes the story's id and title" do
    story = build(:story, title: "A story")

    expected = { "id" => story.entry_id, "title" => "A story" }
    expect(item_for(story)).to include(expected)
  end

  it "includes when the story was published" do
    story = build(:story)

    expect(item_for(story)["published"]).to eq(Integer(story.published))
  end

  it "links to the story" do
    story = build(:story, permalink: "https://example.com/a")

    expected = [{ "href" => "https://example.com/a", "type" => "text/html" }]
    expect(item_for(story)["alternate"]).to eq(expected)
  end

  it "includes the story's content" do
    story = build(:story, body: "<p>Hello</p>")

    expected = { "direction" => "ltr", "content" => "<p>Hello</p>" }
    expect(item_for(story)["content"]).to eq(expected)
  end

  it "includes the story's feed" do
    feed = build(:feed)

    expected = { "streamId" => "feed/#{feed.url}", "htmlUrl" => feed.url }
    expect(item_for(build(:story, feed:))["origin"]).to include(expected)
  end

  it "marks unread stories as starred only" do
    categories = item_for(build(:story, :starred))["categories"]

    expect(categories).to eq(["user/-/state/com.google/starred"])
  end

  it "marks read stories as read" do
    categories = item_for(build(:story, :read))["categories"]

    expect(categories).to include("user/-/state/com.google/read")
  end

  it "labels stories with their feed's group" do
    categories = item_for(tech_story)["categories"]

    expect(categories).to include("user/-/label/Tech")
  end

  it "includes the enclosure when there is one" do
    story = build(:story, enclosure_url: "https://example.com/a.mp3")

    expected = [{ "href" => "https://example.com/a.mp3" }]
    expect(item_for(story)["enclosure"]).to eq(expected)
  end

  it "leaves out the enclosure when there isn't one" do
    expect(item_for(build(:story))).not_to have_key("enclosure")
  end
end
