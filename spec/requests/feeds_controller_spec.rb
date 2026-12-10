# frozen_string_literal: true

RSpec.describe FeedsController do
  include ActiveJob::TestHelper

  describe "#index" do
    def create_feed_in(group_name)
      create(:feed, group: create(:group, name: group_name))
    end

    def headings
      rendered.all("h2").map(&:text)
    end

    it "renders a list of feeds" do
      login_as(default_user)
      create_pair(:feed)

      get "/feeds"

      expect(rendered).to have_css(".feed", count: 2)
    end

    it "shows each feed's icon" do
      login_as(default_user)
      create(:feed_icon)

      get "/feeds"

      expect(rendered).to have_css("li.feed img.feed-icon")
    end

    it "titles the page with the page name and site name" do
      login_as(default_user)

      get "/feeds"

      expect(rendered).to have_title("Feeds | stringer", exact: true)
    end

    it "lists feeds without headings when none are in a group" do
      login_as(default_user)
      create(:feed)

      get "/feeds"

      expect(rendered).to have_no_css(".feed-group")
    end

    it "lists feeds under their group's heading" do
      login_as(default_user)
      create(:feed, name: "Blog", group: create(:group, name: "Tech"))

      get "/feeds"

      expect(rendered).to have_css(".feed-group", text: /Tech.*Blog/m)
    end

    it "orders groups by name" do
      login_as(default_user)
      create_feed_in("beta")
      create_feed_in("Alpha")

      get "/feeds"

      expect(headings).to eq(["Alpha", "beta"])
    end

    it "puts feeds without a group last" do
      login_as(default_user)
      create(:feed)
      create_feed_in("Tech")

      get "/feeds"

      expect(headings).to eq(["Tech", "Ungrouped"])
    end

    it "links each group heading to the group's stories" do
      login_as(default_user)
      feed = create(:feed, :with_group)

      get "/feeds"

      expect(rendered).to have_link(href: "/groups/#{feed.group_id}")
    end

    it "shows a group's unread count in its heading" do
      login_as(default_user)
      create_pair(:story, feed: create_feed_in("Tech"))

      get "/feeds"

      expect(rendered)
        .to have_css(".feed-group__heading--unread", text: "(2) Tech")
    end

    it "does not link the ungrouped heading" do
      login_as(default_user)
      create(:feed)
      create(:feed, :with_group)

      get "/feeds"

      expect(rendered).to have_no_link("Ungrouped")
    end

    it "displays message to add feeds if there are none" do
      login_as(default_user)

      get "/feeds"

      expect(rendered).to have_css("#add-some-feeds")
    end

    it "displays the unread count for feeds with unread stories" do
      login_as(default_user)
      feed = create(:feed, name: "Unicorns")
      create(:story, feed:)

      get "/feeds"

      expect(rendered).to have_link("(1) Unicorns")
    end

    it "displays the feed status" do
      login_as(default_user)
      create(:feed, status: :green)

      get "/feeds"

      expect(rendered).to have_css(".sr-only", text: "Success!")
    end

    it "explains why a failing feed failed" do
      login_as(default_user)
      create(:feed, status: :red, fetch_error: "not_found")

      get "/feeds"

      text = "The feed wasn't found on the server"
      expect(rendered).to have_css(%(.feed__status[title="#{text}"]))
    end

    it "gives a general reason when the failure's cause wasn't saved" do
      login_as(default_user)
      create(:feed, status: :red)

      get "/feeds"

      text = "Something went wrong fetching the feed"
      expect(rendered).to have_css(".sr-only", text:)
    end

    it "displays when the feed was last fetched" do
      login_as(default_user)
      create(:feed, last_fetched: Time.zone.local(2026, 1, 2, 3, 4))

      get "/feeds"

      expect(rendered)
        .to have_css(".feed__last-updated-time", text: "Jan 02, 03:04")
    end

    it "displays when the feed was last fetched in the user's time zone" do
      login_as(default_user)
      default_user.update!(time_zone: "Asia/Tokyo")
      create(:feed, last_fetched: Time.utc(2026, 1, 2, 3, 4))

      get "/feeds"

      expect(rendered).to have_text("Jan 02, 12:04")
    end
  end

  describe "#show" do
    it "displays a list of stories" do
      login_as(default_user)
      story = create(:story)

      get "/feed/#{story.feed_id}"

      expect(rendered).to have_css("#stories")
    end

    it "shows the unread count in the page title" do
      login_as(default_user)
      story = create(:story)

      get "/feed/#{story.feed_id}"

      expect(rendered).to have_title("(1) #{story.feed.name} | stringer")
    end

    it "leaves the unread count out of the title when all stories are read" do
      login_as(default_user)
      story = create(:story, :read)

      get "/feed/#{story.feed_id}"

      title = "#{story.feed.name} | stringer"
      expect(rendered).to have_title(title, exact: true)
    end

    it "raises an error if the feed belongs to another user" do
      login_as(create(:user))
      feed = create(:feed)

      expect { get("/feed/#{feed.id}") }
        .to raise_error(Authorization::NotAuthorizedError)
    end
  end

  describe "#edit" do
    it "displays the feed edit form" do
      login_as(default_user)
      feed = create(:feed, name: "Rainbows/unicorns", url: "http://example.com/feed")

      get "/feeds/#{feed.id}/edit"

      expect(rendered).to have_field("feed_name", with: "Rainbows/unicorns")
    end

    it "displays a group select with the feed's group selected" do
      login_as(default_user)
      feed = create(:feed, :with_group)

      get "/feeds/#{feed.id}/edit"

      expect(rendered).to have_select("group_id", selected: feed.group.name)
    end

    it "shows why the last fetch failed" do
      login_as(default_user)
      feed = create(:feed, fetch_error: "timeout", fetch_error_message: "Boom")

      get "/feeds/#{feed.id}/edit"

      expect(rendered).to have_css(".alert--danger", text: /failed: The server/)
        .and have_css(".alert__detail", text: "Boom")
    end

    it "shows no error notice for a working feed" do
      login_as(default_user)
      feed = create(:feed, status: :green)

      get "/feeds/#{feed.id}/edit"

      expect(rendered).to have_no_text("Last fetch failed")
    end
  end

  describe "#update" do
    def params(feed, **overrides)
      {
        feed_id: feed.id,
        feed_name: feed.name,
        feed_url: feed.url,
        group_id: feed.group_id,
        **overrides
      }
    end

    it "updates a feed given the id" do
      login_as(default_user)
      feed = create(:feed, url: "http://example.com/atom", id: "12")

      feed_url = "http://example.com/feed"

      expect { put("/feeds/#{feed.id}", params: params(feed, feed_url:)) }
        .to change_record(feed, :url).to(feed_url)
    end

    def put_feed(feed, **overrides)
      put("/feeds/#{feed.id}", params: params(feed, **overrides))
    end

    it "updates a feed group given the id" do
      login_as(default_user)
      feed = create(:feed, url: "http://example.com/atom")
      group = create(:group)

      expect { put_feed(feed, group_id: group.id) }
        .to change_record(feed, :group_id).to(group.id)
    end

    it "ungroups a feed given a blank group id" do
      login_as(default_user)
      feed = create(:feed, :with_group)

      expect { put_feed(feed, group_id: "") }
        .to change_record(feed, :group_id).to(nil)
    end

    it "raises an error when the group belongs to another user" do
      login_as(default_user)
      feed = create(:feed)
      group = create(:group, user: create(:user))

      expect { put_feed(feed, group_id: group.id) }
        .to raise_error(Authorization::NotAuthorizedError)
    end

    it "does not store a url with a disallowed scheme" do
      login_as(default_user)
      feed = create(:feed, url: "http://example.com/atom")
      feed_url = "javascript:alert(document.domain)"

      expect { put("/feeds/#{feed.id}", params: params(feed, feed_url:)) }
        .not_to change_record(feed, :url)
    end

    it "reports the failure instead of claiming success" do
      login_as(default_user)
      feed = create(:feed, url: "http://example.com/atom")
      feed_url = "javascript:alert(document.domain)"

      put("/feeds/#{feed.id}", params: params(feed, feed_url:))

      expect(rendered).to have_css(".alert--danger")
    end
  end

  describe "#destroy" do
    it "deletes a feed given the id" do
      login_as(default_user)
      feed = create(:feed)

      expect { delete("/feeds/#{feed.id}") }.to delete_record(feed)
    end

    it "shows a success message on the feeds page" do
      login_as(default_user)
      feed = create(:feed)

      delete("/feeds/#{feed.id}")
      follow_redirect!

      expect(rendered).to have_css(".alert--success", text: "Feed deleted.")
    end
  end

  describe "#new" do
    it "displays a new feed form" do
      login_as(default_user)

      get "/feeds/new"

      expect(rendered).to have_css("form#add-feed-setup")
    end
  end

  describe "#create" do
    context "when the feed url is valid" do
      feed_url = "http://example.com/"

      around { |example| with_test_adapter(&example) }

      it "adds the feed and queues it to be fetched" do
        login_as(default_user)
        stub_request(:get, feed_url).to_return(status: 200, body: "<rss></rss>")

        expect { post("/feeds", params: { feed_url: }) }
          .to change(Feed, :count).by(1)
      end

      it "queues the feed to be fetched" do
        login_as(default_user)
        stub_request(:get, feed_url).to_return(status: 200, body: "<rss></rss>")

        expect { post("/feeds", params: { feed_url: }) }
          .to enqueue_job(CallableJob).with(Feed::FetchOne, instance_of(Feed))
      end
    end

    context "when the feed url is invalid" do
      feed_url = "http://not-a-valid-feed.com/"

      it "does not add the feed" do
        login_as(default_user)
        stub_request(:get, feed_url).to_return(status: 404)
        post("/feeds", params: { feed_url: })

        expect(rendered).to have_css(".alert--danger")
      end
    end

    context "when the feed url is malformed" do
      it "shows the feed not found error" do
        login_as(default_user)
        feed_url = "\"https://example.com/feed.atom"

        post("/feeds", params: { feed_url: })

        expect(rendered).to have_text("We couldn't find that feed")
      end
    end

    context "when the feed document declares a disallowed self url" do
      feed_url = "http://example.com/"
      hostile_atom = <<~XML
        <?xml version="1.0" encoding="utf-8"?>
        <feed xmlns="http://www.w3.org/2005/Atom">
          <title>Hostile</title>
          <link rel="self" href="javascript:alert(document.domain)"/>
        </feed>
      XML

      it "does not add the feed" do
        login_as(default_user)
        stub_request(:get, feed_url).to_return(status: 200, body: hostile_atom)

        expect { post("/feeds", params: { feed_url: }) }
          .not_to change(Feed, :count)
      end

      it "explains the real reason rather than 'already subscribed'" do
        login_as(default_user)
        stub_request(:get, feed_url).to_return(status: 200, body: hostile_atom)

        post("/feeds", params: { feed_url: })

        text = "must be an http or https address"
        expect(rendered).to have_css(".alert--danger", text:)
      end
    end

    context "when the feed url is one we already subscribe to" do
      feed_url = "http://example.com/"

      it "does not add the feed" do
        login_as(default_user)
        create(:feed, url: feed_url)
        stub_request(:get, feed_url).to_return(status: 200, body: "<rss></rss>")

        post("/feeds", params: { feed_url: })

        expect(rendered).to have_css(".alert--danger")
      end
    end
  end
end
