# frozen_string_literal: true

RSpec.describe Components::MarkAllAsReadModal do
  def render_modal(stories)
    html = ApplicationController.render(
      described_class.new(stories:),
      layout: false
    )
    Capybara.string(html)
  end

  it "posts to the mark all as read path" do
    form = render_modal([]).find("form", visible: :all)

    expect(form[:action]).to eq("/stories/mark_all_as_read")
  end

  it "includes a hidden field for each story" do
    stories = create_pair(:story)
    fields = render_modal(stories).all("[name='story_ids[]']", visible: :all)

    expect(fields.map(&:value)).to eq(stories.map { |story| story.id.to_s })
  end

  it "asks before marking stories as read" do
    title = render_modal([]).find_by_id("mark-all-modal-title", visible: :all)

    expect(title.text(:all)).to eq("Mark all stories as read?")
  end

  it "has a cancel button that closes the modal" do
    button = render_modal([]).find("button", text: "Cancel", visible: :all)

    attrs = { command: button[:command], commandfor: button[:commandfor] }

    expect(attrs).to eq(command: "close", commandfor: "mark-all-modal")
  end
end
