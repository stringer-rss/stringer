# frozen_string_literal: true

RSpec.describe "exporting feeds" do
  def download(link, filename)
    click_on("Export")
    click_on(link)
    Downloads.content_for(page, filename)
  end

  it "allows exporting feeds" do
    login_as(default_user)
    feed = create(:feed, :with_group)

    xml = Capybara.string(download("Download feeds", "stringer.opml"))
    expect(xml).to have_css("outline[title='#{feed.name}']")
  end

  it "allows exporting starred stories" do
    login_as(default_user)
    story = create(:story, :starred)

    json = JSON.parse(download("Download starred stories", "starred.json"))
    expect(json["items"].pluck("id")).to eq([story.entry_id])
  end
end
