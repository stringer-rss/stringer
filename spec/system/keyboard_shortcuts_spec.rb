# frozen_string_literal: true

RSpec.describe "keyboard shortcuts" do
  after { visit(logout_path) }

  def create_story_and_visit(title:)
    create(:story, title:, permalink: archive_path)
    visit(news_path)
  end

  it "opens story in new tab with b" do
    login_as(default_user)
    create_story_and_visit(title: "My Story")
    send_keys("j")

    send_keys("b")

    expect(page.windows.size).to eq(2)
  end

  it "opens story in new tab with v" do
    login_as(default_user)
    create_story_and_visit(title: "My Story")
    send_keys("j")

    send_keys("v")

    expect(page.windows.size).to eq(2)
  end
end
