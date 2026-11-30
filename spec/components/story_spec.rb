# frozen_string_literal: true

RSpec.describe Components::Story do
  def render_story(story)
    html =
      ApplicationController.render(described_class.new(story:), layout: false)
    Capybara.string(html)
  end

  def story_li(story)
    render_story(story).find(".story")
  end

  it "sets the Stimulus controllers on the li" do
    li = story_li(create(:story))

    expect(li["data-controller"]).to eq("story")
  end

  def values(element)
    names = ["story-is-read", "story-keep-unread"]
    names.map { |name| element["data-#{name}-value"] }
  end

  it "sets the Stimulus values on the li" do
    story = create(:story, keep_unread: true)

    expect(values(story_li(story))).to eq(["false", "true"])
  end

  it "includes a hidden form for marking the story read" do
    story = create(:story)
    form = render_story(story).find("form.story__mark-read-form", visible: :all)

    expect([form[:action], form["data-story-target"]])
      .to eq(["/stories/#{story.id}/read", "markRead"])
  end

  it "doesn't nest the story's other forms inside the mark read form" do
    rendered = render_story(create(:story))

    expect(rendered).to have_no_css(
      "form.story__mark-read-form form",
      visible: :all
    )
  end

  it "keeps the story in place when a refresh fails" do
    li = story_li(create(:story))

    expect(li["data-action"]).to eq("turbo:frame-missing->story#frameMissing")
  end

  it "makes the li a story-list and unread-count target", :aggregate_failures do
    li = story_li(create(:story))

    expect(li["data-story-list-target"]).to eq("story")
    expect(li["data-unread-count-target"]).to eq("story")
  end

  it "adds the read and keepUnread classes from the story's state" do
    li = story_li(create(:story, :read, keep_unread: true))

    expect(li[:class]).to eq("story story--read story--keep-unread")
  end

  it "leaves off the state classes for an unread story" do
    expect(story_li(create(:story))[:class]).to eq("story")
  end

  it "wraps the contents in a Turbo Frame for the story" do
    story = create(:story)

    expect(render_story(story))
      .to have_css("li > turbo-frame#story_#{story.id}")
  end

  it "separates the headline from the lead with a space" do
    story = create(:story, title: "Headline", body: "Lead")

    expect(render_story(story).find(".story__details").text)
      .to eq("Headline — Lead")
  end

  it "escapes the headline" do
    story = create(:story, title: "&lt;b&gt;Bold&lt;/b&gt; &amp; more")

    expect(render_story(story)).to have_no_css(".story__details b")
      .and have_css(".story__title", text: "<b>Bold</b> & more")
  end

  it "escapes the lead" do
    story = create(:story, body: "&lt;i&gt;x&lt;/i&gt;")

    expect(render_story(story)).to have_no_css(".story__details i")
      .and have_css(".story__lead", text: "<i>x</i>")
  end

  it "renders the stored title and body as HTML" do
    story = create(:story, title: "<em>Title</em>", body: "<p>Body text</p>")

    expect(render_story(story))
      .to have_css(".story__body h1 a em", text: "Title")
      .and have_css(".story__body p", text: "Body text")
  end

  it "keeps feed markup beyond Rails' default allowlist" do
    body = "<table><tr><td>Cell</td></tr></table><video src='v.mp4'></video>"

    expect(render_story(create(:story, body:)))
      .to have_css(".story__content table td", text: "Cell")
      .and have_css(".story__content video[src='v.mp4']", visible: :all)
  end

  it "keeps YouTube embeds in the body" do
    src = "https://www.youtube.com/embed/abc"
    body = %(<iframe src="#{src}"></iframe><iframe src="https://x.com"></iframe>)

    expect(render_story(create(:story, body:)))
      .to have_css(".story__content iframe", count: 1, visible: :all)
      .and have_css(".story__content iframe[src='#{src}']", visible: :all)
  end

  it "strips scripts from the body when rendering" do
    body = "<p>Text</p><script>alert(1)</script>"

    expect(render_story(create(:story, body:)))
      .to have_no_css(".story__content script", visible: :all)
  end

  it "links to the permalink as the b and v hotkey target" do
    story = create(:story, permalink: "https://example.com/post")
    link = render_story(story).find("a.story__permalink")

    expect([link[:href], link["data-hotkey"], link["data-story-target"]])
      .to eq(["https://example.com/post", "b v", "permalink"])
  end

  it "gives the keep unread button the m hotkey" do
    button = render_story(create(:story)).find(".story__keep-unread")

    expect(button["data-hotkey"]).to eq("m")
  end

  it "gives the action bar star button the s hotkey" do
    button = render_story(create(:story)).find(".story__actions .story__star")

    expect(button["data-hotkey"]).to eq("s")
  end

  it "shows a download link when there is an enclosure" do
    story = create(:story, enclosure_url: "https://example.com/a.mp3")

    expect(render_story(story)).to have_link(href: "https://example.com/a.mp3")
  end

  it "shows no download link without an enclosure" do
    expect(render_story(create(:story))).to have_no_css(".story__enclosure")
  end

  it "fills in the star and keep unread icons from the story" do
    story = create(:story, is_starred: true, keep_unread: true)

    expect(render_story(story))
      .to have_css(".story__star .fa-star", count: 2)
      .and have_css(".story__keep-unread .fa-check")
  end

  it "shows empty star and keep unread icons by default" do
    expect(render_story(create(:story)))
      .to have_css(".story__star .fa-star-o", count: 2)
      .and have_css(".story__keep-unread .fa-square-o")
  end

  it "posts the refresh form to the story's refresh path" do
    story = create(:story)
    form = render_story(story).find("form.story__refresh-form")

    expect(form[:action]).to eq("/stories/#{story.id}/refresh")
  end

  # Midday UTC is the same date in the machine's local zone, which
  # SampleStory uses.
  it "renders tutorial sample stories" do
    travel_to(Time.utc(2026, 6, 15, 12))
    sample = SampleStory.new("Feed Name", "Sample title")

    expect(render_story(sample))
      .to have_css("turbo-frame#story_#{sample.id}")
      .and have_css(".story__published", text: "Monday, June 15")
  end

  it "shows the author" do
    story = create(:story, author: "Jane Smith")

    expect(render_story(story))
      .to have_css(".story__author", text: "by Jane Smith")
  end

  it "leaves out the author when there isn't one" do
    expect(render_story(create(:story))).to have_no_css(".story__author")
  end

  it "shows the feed's icon" do
    story = create(:story)
    create(:feed_icon, feed: story.feed)

    expect(render_story(story)).to have_css(".story__source img.feed-icon")
  end
end
