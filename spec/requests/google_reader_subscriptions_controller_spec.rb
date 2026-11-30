# frozen_string_literal: true

RSpec.describe GoogleReaderSubscriptionsController do
  include GoogleReaderHelpers

  def stub_feed(url)
    stub_request(:get, url).to_return(status: 200, body: "<rss></rss>")
  end

  def feed_stream(feed)
    "feed/#{feed.id}"
  end

  def label_of(feed)
    "user/-/label/#{feed.group.name}"
  end

  describe "#quick_add" do
    around { |example| with_test_adapter(&example) }

    def quick_add(url)
      post(google_reader_quick_add_path, params: { quickadd: url }, headers:)
    end

    it "adds the feed" do
      stub_feed("http://example.com/")

      expect { quick_add("http://example.com/") }.to change(Feed, :count).by(1)
    end

    it "queues the feed to be fetched" do
      stub_feed("http://example.com/")

      expect { quick_add("http://example.com/") }
        .to enqueue_job(CallableJob).with(Feed::FetchOne, instance_of(Feed))
    end

    it "returns the new feed's stream id" do
      stub_feed("http://example.com/")

      quick_add("http://example.com/")

      expected = { "numResults" => 1, "streamId" => "feed/#{Feed.last.id}" }
      expect(json).to include(expected)
    end

    it "accepts a URL in a stream id" do
      stub_feed("http://example.com/")

      expect { quick_add("feed/http://example.com/") }
        .to change(Feed, :count).by(1)
    end

    it "says when no feed is found" do
      stub_request(:get, "http://example.com/").to_return(status: 404)

      quick_add("http://example.com/")

      expected = { "numResults" => 0, "error" => "No feed found at this URL" }
      expect(json).to include(expected)
    end

    it "says when the feed is already added" do
      create(:feed, user: api_user, url: "http://example.com/")
      stub_feed("http://example.com/")

      quick_add("http://example.com/")

      expect(json["error"]).to eq("Url has already been taken")
    end
  end

  describe "#subscription_edit" do
    around { |example| with_test_adapter(&example) }

    def edit(**params)
      streams = Array(params.delete(:s)).map { |s| "s=#{CGI.escape(s)}" }
      fields = params.map { |key, value| "#{key}=#{CGI.escape(value)}" }
      body = [*streams, *fields].join("&")
      post(google_reader_subscription_edit_path, params: body, headers:)
    end

    it "subscribes to a feed" do
      stub_feed("http://example.com/")

      expect { edit(ac: "subscribe", s: "feed/http://example.com/") }
        .to change(Feed, :count).by(1)
    end

    it "subscribes into a label" do
      stub_feed("http://example.com/")

      url = "feed/http://example.com/"
      edit(ac: "subscribe", s: url, a: "user/-/label/New")

      expect(Feed.last.group.name).to eq("New")
    end

    it "fails to subscribe when no feed is found" do
      stub_request(:get, "http://example.com/").to_return(status: 404)

      edit(ac: "subscribe", s: "feed/http://example.com/")

      expect(response).to have_http_status(:bad_request)
    end

    it "unsubscribes from feeds" do
      feeds = create_list(:feed, 2, user: api_user)

      edit(ac: "unsubscribe", s: feeds.map { feed_stream(it) })

      expect(Feed.where(id: feeds)).to be_empty
    end

    it "responds with OK" do
      feed = create(:feed, user: api_user)

      edit(ac: "unsubscribe", s: feed_stream(feed))

      expect(response.body).to eq("OK")
    end

    it "renames a feed" do
      feed = create(:feed, user: api_user)

      expect { edit(ac: "edit", s: feed_stream(feed), t: "New name") }
        .to change_record(feed, :name).to("New name")
    end

    it "moves a feed into an existing group" do
      feed = create(:feed, user: api_user)
      group = create(:group, user: api_user)

      edit(ac: "edit", s: feed_stream(feed), a: "user/-/label/#{group.name}")

      expect(feed.reload.group).to eq(group)
    end

    it "creates the group when moving into a new label" do
      feed = create(:feed, user: api_user)

      edit(ac: "edit", s: feed_stream(feed), a: "user/-/label/Brand new")

      expect(feed.reload.group.name).to eq("Brand new")
    end

    it "moves a feed out of its group" do
      feed = create(:feed, :with_group, user: api_user)

      expect { edit(ac: "edit", s: feed_stream(feed), r: label_of(feed)) }
        .to change_record(feed, :group_id).to(nil)
    end

    it "keeps the group when removing a different label" do
      feed = create(:feed, :with_group, user: api_user)

      expect { edit(ac: "edit", s: feed_stream(feed), r: "user/-/label/Nope") }
        .not_to change_record(feed, :group_id)
    end

    it "keeps the name when no title is given" do
      feed = create(:feed, user: api_user)

      expect { edit(ac: "edit", s: feed_stream(feed)) }
        .not_to change_record(feed, :name)
    end

    it "fails when a feed isn't found" do
      feed = create(:feed, user: api_user)

      edit(ac: "edit", s: [feed_stream(feed), "feed/0"], t: "New name")

      expect(feed.reload.name).not_to eq("New name")
    end

    it "fails without any feeds" do
      api_user

      edit(ac: "edit", t: "New name")

      expect(response).to have_http_status(:bad_request)
    end

    it "leaves other users' feeds alone" do
      feed = other_users_story.feed

      expect { edit(ac: "unsubscribe", s: feed_stream(feed)) }
        .not_to change(Feed, :count)
    end

    it "fails to subscribe without any feeds" do
      api_user

      edit(ac: "subscribe")

      expect(response).to have_http_status(:bad_request)
    end

    it "fails to unsubscribe from a feed given by URL" do
      feed = create(:feed, user: api_user)

      edit(ac: "unsubscribe", s: [feed_stream(feed), "feed/#{feed.url}"])

      expect(Feed.exists?(feed.id)).to be(true)
    end

    it "ignores an empty label" do
      feed = create(:feed, :with_group, user: api_user)

      expect { edit(ac: "edit", s: feed_stream(feed), a: "user/-/label/") }
        .not_to change_record(feed, :group_id)
    end

    it "fails for an unknown action" do
      api_user

      edit(ac: "explode")

      expect(response).to have_http_status(:bad_request)
    end
  end

  describe "#subscription_export" do
    it "returns the feeds as an OPML download" do
      feed = create(:feed, user: api_user)

      api_get(google_reader_subscription_export_path)

      expect(response.body).to include(%(xmlUrl="#{feed.url}"))
    end

    it "leaves out other users' feeds" do
      feed = other_users_story.feed

      api_get(google_reader_subscription_export_path)

      expect(response.body).not_to include(feed.url)
    end
  end

  describe "#subscription_import" do
    around { |example| with_test_adapter(&example) }

    def import(opml)
      post(google_reader_subscription_import_path, params: opml, headers:)
    end

    def opml
      <<~XML
        <?xml version="1.0"?>
        <opml version="1.0"><head><title>Feeds</title></head><body>
          <outline text="Tech" title="Tech">
            <outline type="rss" text="Blog" xmlUrl="https://example.com/feed"/>
          </outline>
        </body></opml>
      XML
    end

    it "adds the feeds in their groups" do
      import(opml)

      expect(api_user.feeds.sole).to have_attributes(group_name: "Tech")
    end

    it "fetches the user's feeds" do
      expect { import(opml) }
        .to enqueue_job(CallableJob).with(Feed::FetchAllForUser, api_user)
    end

    it "responds with OK" do
      import(opml)

      expect(response.body).to eq("OK")
    end

    it "fails for a file without feeds" do
      api_user

      import("not an OPML file")

      expect(response).to have_http_status(:bad_request)
    end
  end

  describe "#rename_tag" do
    def rename(from, to)
      params = { s: "user/-/label/#{from}", dest: "user/-/label/#{to}" }
      post(google_reader_rename_tag_path, params:, headers:)
    end

    it "renames the group" do
      group = create(:group, user: api_user, name: "Old")

      expect { rename("Old", "New") }.to change_record(group, :name).to("New")
    end

    it "fails when the new name is taken" do
      create(:group, user: api_user, name: "Old")
      create(:group, user: api_user, name: "New")

      rename("Old", "New")

      expect(response).to have_http_status(:bad_request)
    end

    it "fails for an unknown group" do
      api_user

      rename("Nope", "New")

      expect(response).to have_http_status(:bad_request)
    end

    it "fails when the new name isn't a label" do
      create(:group, user: api_user, name: "Old")

      params = { s: "user/-/label/Old", dest: "New" }
      post(google_reader_rename_tag_path, params:, headers:)

      expect(response).to have_http_status(:bad_request)
    end
  end

  describe "#disable_tag" do
    def disable(name)
      params = { s: "user/-/label/#{name}" }
      post(google_reader_disable_tag_path, params:, headers:)
    end

    it "deletes the group" do
      group = create(:group, user: api_user, name: "Old")

      disable("Old")

      expect(Group.exists?(group.id)).to be(false)
    end

    it "fails for a stream that isn't a label" do
      feed = create(:feed, :with_group, user: api_user)

      params = { s: feed_stream(feed) }
      post(google_reader_disable_tag_path, params:, headers:)

      expect(response).to have_http_status(:bad_request)
    end

    it "leaves the group's feeds ungrouped" do
      feed = create(:feed, :with_group, user: api_user)

      disable(feed.group.name)

      expect(feed.reload.group_id).to be_nil
    end

    it "fails for an unknown group" do
      api_user

      disable("Nope")

      expect(response).to have_http_status(:bad_request)
    end
  end
end
