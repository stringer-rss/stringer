# frozen_string_literal: true

RSpec.describe "groups" do
  def visit_groups
    login_as(default_user)
    visit("/groups")
  end

  it "allows adding a group" do
    visit_groups

    fill_in("Name", with: "Tech")
    click_on("Add")

    expect(page).to have_field("Group name", with: "Tech")
  end

  it "allows renaming a group" do
    create(:group)
    visit_groups

    fill_in("Group name", with: "Code")
    click_on("Save name")

    expect(page).to have_text("Group renamed.")
  end

  it "allows deleting a group" do
    create(:group)
    visit_groups

    click_on("Delete group")

    expect(page).to have_text("Group deleted.")
  end

  it "is linked from the stories page" do
    login_as(default_user)
    visit("/")

    find_by_id("groups").click

    expect(page).to have_css("h1", text: "Groups")
  end

  it "links to a group's stories" do
    create(:story, feed: create(:feed, :with_group), title: "Hello there")
    visit_groups

    click_on("Read stories")

    expect(page).to have_text("Hello there")
  end
end
