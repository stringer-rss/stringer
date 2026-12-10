# frozen_string_literal: true

RSpec.describe GroupsController do
  describe "#index" do
    it "lists the user's groups" do
      login_as(default_user)
      create(:group, name: "Tech")

      get "/groups"

      expect(rendered).to have_field("group_name", with: "Tech")
    end

    it "does not list other users' groups" do
      login_as(default_user)
      create(:group, name: "Theirs", user: create(:user))

      get "/groups"

      expect(rendered).to have_no_field("group_name", with: "Theirs")
    end

    it "links each group to its stories" do
      login_as(default_user)
      group = create(:group)

      get "/groups"

      expect(rendered).to have_link("Read stories", href: "/groups/#{group.id}")
    end

    it "says when there are no groups" do
      login_as(default_user)

      get "/groups"

      expect(rendered).to have_css("#no-groups")
    end

    it "titles the page with the page name and site name" do
      login_as(default_user)

      get "/groups"

      expect(rendered).to have_title("Groups | stringer", exact: true)
    end
  end

  describe "#show" do
    it "shows the group's unread stories" do
      login_as(default_user)
      feed = create(:feed, :with_group)
      create(:story, feed:, title: "In the group")

      get "/groups/#{feed.group_id}"

      expect(rendered).to have_css(".story", text: "In the group")
    end

    it "leaves out stories from other feeds" do
      login_as(default_user)
      group = create(:group)
      create(:story, title: "Elsewhere")

      get "/groups/#{group.id}"

      expect(rendered).to have_no_css(".story", text: "Elsewhere")
    end

    it "leaves out read stories" do
      login_as(default_user)
      feed = create(:feed, :with_group)
      create(:story, :read, feed:)

      get "/groups/#{feed.group_id}"

      expect(rendered).to have_css("#zen")
    end

    it "leaves out other users' feeds in the group" do
      login_as(default_user)
      group = create(:group)
      create(:story, feed: create(:feed, group:, user: create(:user)))

      get "/groups/#{group.id}"

      expect(rendered).to have_css("#zen")
    end

    it "shows the group's name" do
      login_as(default_user)
      group = create(:group, name: "Tech")

      get "/groups/#{group.id}"

      expect(rendered).to have_css(".source-heading", text: "Tech")
    end

    it "titles the page with the group's name" do
      login_as(default_user)
      group = create(:group, name: "Tech")

      get "/groups/#{group.id}"

      expect(rendered).to have_title("Tech | stringer", exact: true)
    end

    it "refreshes to the same page" do
      login_as(default_user)
      group = create(:group)

      get "/groups/#{group.id}"

      expect(rendered).to have_css("#refresh[href='/groups/#{group.id}']")
    end

    it "does not show another user's group" do
      login_as(default_user)
      group = create(:group, user: create(:user))

      get "/groups/#{group.id}"

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "#create" do
    it "creates a group for the user" do
      login_as(default_user)

      post("/groups", params: { group_name: "Tech" })

      expect(default_user.groups.pluck(:name)).to eq(["Tech"])
    end

    it "shows a success message" do
      login_as(default_user)

      post("/groups", params: { group_name: "Tech" })
      follow_redirect!

      expect(rendered).to have_css(".alert--success", text: "Group added.")
    end

    it "does not create a group with a blank name" do
      login_as(default_user)

      expect { post("/groups", params: { group_name: " " }) }
        .not_to change(Group, :count)
    end

    it "explains when the name is blank" do
      login_as(default_user)

      post("/groups", params: { group_name: " " })
      follow_redirect!

      text = "Give the group a name."
      expect(rendered).to have_css(".alert--danger", text:)
    end

    it "explains when the name is taken" do
      login_as(default_user)
      create(:group, name: "Tech")

      post("/groups", params: { group_name: "Tech" })
      follow_redirect!

      expect(rendered).to have_css(".alert--danger", text: /already have/)
    end
  end

  describe "#update" do
    def rename(group, name)
      put("/groups/#{group.id}", params: { group_name: name })
    end

    it "renames the group" do
      login_as(default_user)
      group = create(:group, name: "Tech")

      expect { rename(group, "Code") }.to change_record(group, :name).to("Code")
    end

    it "shows a success message" do
      login_as(default_user)
      group = create(:group)

      rename(group, "Code")
      follow_redirect!

      expect(rendered).to have_css(".alert--success", text: "Group renamed.")
    end

    it "explains when the name is taken" do
      login_as(default_user)
      create(:group, name: "Code")

      rename(create(:group), "Code")
      follow_redirect!

      expect(rendered).to have_css(".alert--danger", text: /already have/)
    end

    it "does not rename another user's group" do
      login_as(default_user)
      group = create(:group, user: create(:user))

      expect { rename(group, "Code") }.not_to change_record(group, :name)
    end
  end

  describe "#destroy" do
    it "deletes the group" do
      login_as(default_user)
      group = create(:group)

      expect { delete("/groups/#{group.id}") }.to delete_record(group)
    end

    it "leaves the group's feeds ungrouped" do
      login_as(default_user)
      feed = create(:feed, :with_group)

      expect { delete("/groups/#{feed.group_id}") }
        .to change_record(feed, :group_id).to(nil)
    end

    it "shows a success message" do
      login_as(default_user)
      group = create(:group)

      delete("/groups/#{group.id}")
      follow_redirect!

      expect(rendered).to have_css(".alert--success", text: /Group deleted/)
    end

    it "does not delete another user's group" do
      login_as(default_user)
      group = create(:group, user: create(:user))

      expect { delete("/groups/#{group.id}") }.not_to change(Group, :count)
    end
  end
end
