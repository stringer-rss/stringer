# frozen_string_literal: true

RSpec.describe Components::StorySearch do
  def render_search(query)
    html = ApplicationController.render(
      described_class.new(path: "/archive", query:),
      layout: false
    )
    Capybara.string(html)
  end

  it "submits the search to the given path" do
    expect(render_search(nil))
      .to have_css("form[action='/archive'][method='get'] input[name='query']")
  end

  it "has no clear link without a search" do
    expect(render_search(nil)).to have_no_link("Clear search")
  end

  it "shows the search and a link to clear it" do
    expect(render_search("rails")).to have_field("query", with: "rails")
      .and have_link("Clear search", href: "/archive")
  end
end
