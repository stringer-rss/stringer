# frozen_string_literal: true

RSpec.describe GoogleReaderController do
  include GoogleReaderHelpers

  def starred = "user/-/state/com.google/starred"
  def read = "user/-/state/com.google/read"
  def liked = "user/-/state/com.google/like"
  def reading_list = "user/-/state/com.google/reading-list"
  def kept_unread = "user/-/state/com.google/kept-unread"

  def long_id(story)
    "tag:google.com,2005:reader/item/#{format('%016x', story.id)}"
  end

  def stream_ids(**params)
    api_get(google_reader_stream_items_ids_path, **params)
    json["itemRefs"].pluck("id")
  end

  def ids_of(*stories)
    stories.map { |story| story.id.to_s }
  end

  def long_ids_of(*stories)
    stories.map { |story| long_id(story) }
  end

  def items
    json["items"]
  end

  describe "#client_login" do
    def log_in(username, password)
      post(
        google_reader_client_login_path,
        params: { Email: username, Passwd: password }
      )
    end

    it "returns the token for a matching app password" do
      user = create(:user, username: "reader", app_password: "app-secret")

      log_in("reader", "app-secret")

      token = user.reload.google_reader_token
      expect(response.body).to eq("SID=#{token}\nLSID=null\nAuth=#{token}\n")
    end

    it "rejects a wrong app password" do
      create(:user, username: "reader", app_password: "app-secret")

      log_in("reader", "wrong")

      expect(response).to have_http_status(:unauthorized)
    end

    it "rejects the main password" do
      create(:user, username: "reader", password: "main", app_password: "app")

      log_in("reader", "main")

      expect(response.body).to eq("Error=BadAuthentication\n")
    end

    it "rejects users without an app password" do
      create(:user, username: "reader", password: "main")

      log_in("reader", "main")

      expect(response).to have_http_status(:unauthorized)
    end

    it "rejects an unknown username" do
      log_in("nobody", "app-secret")

      expect(response).to have_http_status(:unauthorized)
    end

    it "rejects a missing password" do
      create(:user, username: "reader", app_password: "app-secret")

      post(google_reader_client_login_path, params: { Email: "reader" })

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "authentication" do
    it "rejects requests without a token" do
      get(google_reader_user_info_path)

      expect(response).to have_http_status(:unauthorized)
    end

    it "rejects a wrong token" do
      api_user

      get(google_reader_user_info_path, headers: headers("wrong"))

      expect(response).to have_http_status(:unauthorized)
    end

    it "rejects a blank token for users without an app password" do
      create(:user)

      get(google_reader_user_info_path, headers: headers(""))

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "#token" do
    it "returns a hash of the login token" do
      api_get(google_reader_token_path)

      expected = Digest::SHA256.hexdigest("action:#{api_user.google_reader_token}")
      expect(response.body).to eq(expected)
    end

    it "returns a token that can't be used to log in" do
      api_get(google_reader_token_path)

      get(google_reader_user_info_path, headers: headers(response.body))

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "#user_info" do
    it "returns the user's id and name" do
      api_get(google_reader_user_info_path)

      expected = { "userId" => api_user.id.to_s }
      expect(json).to include(expected, "userName" => api_user.username)
    end
  end

  describe "#subscription_list" do
    def subscriptions
      api_get(google_reader_subscription_list_path)
      json["subscriptions"]
    end

    it "lists each feed's id, title and url" do
      feed = create(:feed, user: api_user)

      expected = { "id" => "feed/#{feed.id}", "title" => feed.name }
      expect(subscriptions.sole).to include(expected, "url" => feed.url)
    end

    it "links each feed to its site" do
      create(:feed, user: api_user, site_url: "https://example.com/")

      expect(subscriptions.sole["htmlUrl"]).to eq("https://example.com/")
    end

    it "links each feed's icon with a signed URL" do
      icon = create(:feed_icon, feed: create(:feed, user: api_user))

      get(subscriptions.sole["iconUrl"])

      expect(response.body).to eq(icon.data)
    end

    it "leaves the icon URL empty for feeds without an icon" do
      create(:feed, user: api_user)

      expect(subscriptions.sole["iconUrl"]).to eq("")
    end

    it "lists each feed's group as a label" do
      group = create(:feed, :with_group, user: api_user).group

      label = { "id" => "user/-/label/#{group.name}", "label" => group.name }
      expect(subscriptions.sole["categories"]).to eq([label])
    end

    it "lists feeds without a group with no labels" do
      create(:feed, user: api_user)

      expect(subscriptions.sole["categories"]).to eq([])
    end

    it "leaves out other users' feeds" do
      other_users_story

      expect(subscriptions).to eq([])
    end
  end

  describe "#tag_list" do
    it "lists starred and a label for each group" do
      group = create(:group, user: api_user)

      api_get(google_reader_tag_list_path)

      label = { "id" => "user/-/label/#{group.name}", "type" => "folder" }
      expect(json["tags"]).to eq([{ "id" => starred }, label])
    end
  end

  describe "#unread_count" do
    def counts
      api_get(google_reader_unread_count_path)
      json["unreadcounts"].to_h { |count| [count["id"], count["count"]] }
    end

    it "counts unread stories per feed, group and in total" do
      story = create(:story, :with_group)
      create(:story, feed: story.feed)
      label = "user/-/label/#{story.feed.group.name}"

      expected = { "feed/#{story.feed_id}" => 2, label => 2, reading_list => 2 }
      expect(counts).to eq(expected)
    end

    it "adds up feeds in the same group" do
      story = create(:story, :with_group)
      create(:story, feed: create(:feed, group: story.feed.group))

      expect(counts).to include("user/-/label/#{story.feed.group.name}" => 2)
    end

    it "leaves out read stories" do
      create(:story, :read)
      story = create(:story)

      expect(counts).to eq("feed/#{story.feed_id}" => 1, reading_list => 1)
    end

    it "includes when the newest unread story was fetched" do
      create(:story, created_at: Time.zone.at(1_700_000_000))

      api_get(google_reader_unread_count_path)

      times = json["unreadcounts"].pluck("newestItemTimestampUsec")
      expect(times).to eq(["1700000000000000"] * 2)
    end

    it "leaves out other users' stories" do
      other_users_story

      expect(counts).to eq({})
    end
  end

  describe "#stream_item_ids" do
    it "returns the reading list newest first by default" do
      older = create(:story)
      newer = create(:story)

      expect(stream_ids).to eq(ids_of(newer, older))
    end

    it "returns oldest first when asked" do
      older = create(:story)
      newer = create(:story)

      expect(stream_ids(r: "o")).to eq(ids_of(older, newer))
    end

    it "leaves out read stories when asked" do
      unread = create(:story)
      create(:story, :read)

      expect(stream_ids(xt: read)).to eq(ids_of(unread))
    end

    it "leaves out starred stories when asked" do
      create(:story, :starred)
      story = create(:story)

      expect(stream_ids(xt: starred)).to eq(ids_of(story))
    end

    it "ignores other states to leave out" do
      story = create(:story)

      expect(stream_ids(xt: liked)).to eq(ids_of(story))
    end

    it "returns only starred stories for the starred stream" do
      story = create(:story, :starred)
      create(:story)

      expect(stream_ids(s: starred)).to eq(ids_of(story))
    end

    it "returns only read stories for the read stream" do
      story = create(:story, :read)
      create(:story)

      expect(stream_ids(s: read)).to eq(ids_of(story))
    end

    it "requires a state when asked" do
      story = create(:story, :starred)
      create(:story)

      expect(stream_ids(it: starred)).to eq(ids_of(story))
    end

    it "returns a feed's stories" do
      story = create(:story)
      create(:story)

      expect(stream_ids(s: "feed/#{story.feed_id}")).to eq(ids_of(story))
    end

    it "returns a group's stories" do
      story = create(:story, :with_group)
      create(:story)

      label = "user/-/label/#{story.feed.group.name}"
      expect(stream_ids(s: label)).to eq(ids_of(story))
    end

    it "accepts the user's id in place of the dash" do
      story = create(:story, :starred)

      stream = "user/#{api_user.id}/state/com.google/starred"
      expect(stream_ids(s: stream)).to eq(ids_of(story))
    end

    it "returns nothing for an unknown label" do
      create(:story, :with_group)

      expect(stream_ids(s: "user/-/label/Nope")).to eq([])
    end

    it "returns nothing for an unknown stream" do
      create(:story)

      expect(stream_ids(s: liked)).to eq([])
    end

    it "leaves out other users' stories" do
      other_users_story

      expect(stream_ids).to eq([])
    end

    it "returns stories fetched between the given times" do
      create(:story, created_at: Time.zone.at(100))
      middle = create(:story, created_at: Time.zone.at(200))
      create(:story, created_at: Time.zone.at(300))

      expect(stream_ids(ot: 150, nt: 250)).to eq(ids_of(middle))
    end

    it "returns stories fetched since the oldest time" do
      create(:story, created_at: Time.zone.at(100))
      newer = create(:story, created_at: Time.zone.at(200))

      expect(stream_ids(ot: 150)).to eq(ids_of(newer))
    end

    it "returns stories fetched before the newest time" do
      older = create(:story, created_at: Time.zone.at(100))
      create(:story, created_at: Time.zone.at(200))

      expect(stream_ids(nt: 150)).to eq(ids_of(older))
    end

    it "ignores times that aren't numbers" do
      story = create(:story)

      expect(stream_ids(ot: "soon")).to eq(ids_of(story))
    end

    it "includes when each story was fetched" do
      create(:story, created_at: Time.zone.at(1_700_000_000))

      api_get(google_reader_stream_items_ids_path)

      expect(json["itemRefs"].sole["timestampUsec"]).to eq("1700000000000000")
    end

    it "pages through stories with a continuation" do
      stories = create_list(:story, 3)

      first_page = stream_ids(n: 2)
      second_page = stream_ids(n: 2, c: json["continuation"])

      expect(first_page + second_page).to eq(ids_of(*stories.reverse))
    end

    it "pages oldest first with a continuation" do
      stories = create_list(:story, 3)

      first_page = stream_ids(n: 2, r: "o")
      second_page = stream_ids(n: 2, r: "o", c: json["continuation"])

      expect(first_page + second_page).to eq(ids_of(*stories))
    end

    it "starts from the beginning for an unknown continuation" do
      story = create(:story)

      expect(stream_ids(c: "nonsense")).to eq(ids_of(story))
    end

    it "leaves out the continuation on the last page" do
      create(:story)

      stream_ids(n: 2)

      expect(json).not_to have_key("continuation")
    end

    it "uses the default count for a count that isn't a number" do
      create_list(:story, 2)

      expect(stream_ids(n: "lots").size).to eq(2)
    end

    it "returns at least one story" do
      create_list(:story, 2)

      expect(stream_ids(n: 0).size).to eq(1)
    end
  end

  describe "#stream_item_contents" do
    def contents(*ids)
      query = ids.map { |id| "i=#{CGI.escape(id.to_s)}" }.join("&")
      get("#{google_reader_stream_items_contents_path}?#{query}", headers:)
    end

    it "returns stories in Google Reader's item format" do
      story = create(:story, title: "Hello")

      contents(long_id(story))

      expected = { "id" => long_id(story), "title" => "Hello" }
      expect(items.sole).to include(expected)
    end

    it "accepts repeated ids in any form" do
      first, second, third = create_list(:story, 3)

      contents(first.id, long_id(second), format("%016x", third.id), "bogus")

      expect(items.pluck("id")).to eq(long_ids_of(third, second, first))
    end

    it "accepts ids in a form body" do
      first, second = create_list(:story, 2)
      body = "i=#{first.id}&i=#{second.id}"

      post(google_reader_stream_items_contents_path, params: body, headers:)

      expect(items.pluck("id")).to eq(long_ids_of(second, first))
    end

    it "puts the story's text in summary, as FreshRSS does" do
      story = create(:story, body: "<p>Hello</p>")

      contents(story.id)

      expected = { "direction" => "ltr", "content" => "<p>Hello</p>" }
      expect(items.sole).to include("summary" => expected)
    end

    it "includes the story's feed" do
      story = create(:story)

      contents(story.id)

      expected = { "streamId" => "feed/#{story.feed_id}" }
      expect(items.sole["origin"]).to include(expected)
    end

    it "includes the author" do
      story = create(:story, author: "Jane Smith")

      contents(story.id)

      expect(items.sole["author"]).to eq("Jane Smith")
    end

    it "leaves out the author when there isn't one" do
      contents(create(:story).id)

      expect(items.sole).not_to have_key("author")
    end

    it "links the story's feed to its site" do
      feed = create(:feed, site_url: "https://example.com/")

      contents(create(:story, feed:).id)

      expected = { "htmlUrl" => "https://example.com/" }
      expect(items.sole["origin"]).to include(expected)
    end

    it "includes the story's states" do
      story = create(:story, :read, :starred)

      contents(story.id)

      expect(items.sole["categories"]).to eq([starred, read])
    end

    it "leaves out other users' stories" do
      story = other_users_story

      contents(story.id)

      expect(items).to eq([])
    end
  end

  describe "#stream_contents" do
    it "returns the reading list when no stream is given" do
      story = create(:story)

      api_get(google_reader_stream_contents_path)

      items = [include("id" => long_id(story))]
      expect(json).to include("id" => reading_list, "items" => items)
    end

    it "returns the stream in the path" do
      story = create(:story, :starred)
      create(:story)

      api_get("#{google_reader_stream_contents_path}/#{starred}")

      expect(json).to include("id" => starred)
        .and include("items" => [include("id" => long_id(story))])
    end

    it "returns the stream in the s param" do
      story = create(:story)
      create(:story)

      api_get(google_reader_stream_contents_path, s: "feed/#{story.feed_id}")

      expect(items.pluck("id")).to eq(long_ids_of(story))
    end

    it "includes a continuation when there are more stories" do
      stories = create_list(:story, 2)

      api_get(google_reader_stream_contents_path, n: 1)

      expect(json["continuation"]).to eq(stories.last.id.to_s)
    end
  end

  describe "#edit_tag" do
    # Takes stories, or ids in any form.
    def edit_tag(stories, **params)
      ids = stories.map { |story| "i=#{CGI.escape(item_id(story))}" }
      tags = params.map { |key, tag| "#{key}=#{CGI.escape(tag)}" }
      body = [*ids, *tags, "T=x"].join("&")
      post(google_reader_edit_tag_path, params: body, headers:)
    end

    def item_id(story)
      story.is_a?(Story) ? story.id.to_s : story
    end

    it "marks stories read" do
      stories = create_list(:story, 2)

      edit_tag(stories, a: read)

      expect(stories.map { it.reload.is_read }).to eq([true, true])
    end

    it "responds with OK" do
      story = create(:story)

      edit_tag([story], a: read)

      expect(response.body).to eq("OK")
    end

    it "clears keep unread when marking read" do
      story = create(:story, keep_unread: true)

      edit_tag([story], a: read)

      expect(story.reload).to have_attributes(is_read: true, keep_unread: false)
    end

    it "marks stories unread" do
      story = create(:story, :read)

      expect { edit_tag([story], r: read) }
        .to change_record(story, :is_read).to(false)
    end

    it "stars stories" do
      story = create(:story)

      expect { edit_tag([story], a: starred) }
        .to change_record(story, :is_starred).to(true)
    end

    it "unstars stories" do
      story = create(:story, :starred)

      expect { edit_tag([story], r: starred) }
        .to change_record(story, :is_starred).to(false)
    end

    it "keeps stories unread" do
      story = create(:story, :read)

      edit_tag([story], a: kept_unread)

      expect(story.reload).to have_attributes(is_read: false, keep_unread: true)
    end

    it "stops keeping stories unread" do
      story = create(:story, keep_unread: true)

      expect { edit_tag([story], r: kept_unread) }
        .to change_record(story, :keep_unread).to(false)
    end

    it "accepts the user's id in place of the dash" do
      story = create(:story)

      edit_tag([story], a: "user/#{api_user.id}/state/com.google/read")

      expect(story.reload.is_read).to be(true)
    end

    it "ignores labels" do
      story = create(:story)

      expect { edit_tag([story], a: "user/-/label/Tech") }
        .not_to change_record(story, :updated_at)
    end

    it "accepts ids in the long form" do
      story = create(:story)

      edit_tag([long_id(story)], a: read)

      expect(story.reload.is_read).to be(true)
    end

    it "leaves other users' stories alone" do
      story = other_users_story

      expect { edit_tag([story], a: read) }
        .not_to change_record(story, :is_read)
    end
  end

  describe "#mark_all_as_read" do
    def mark_all_as_read(**params)
      post(
        google_reader_mark_all_as_read_path,
        params: { T: "x", **params },
        headers:
      )
    end

    it "marks every story read" do
      stories = create_list(:story, 2)

      mark_all_as_read(s: reading_list)

      expect(stories.map { it.reload.is_read }).to eq([true, true])
    end

    it "responds with OK" do
      api_user

      mark_all_as_read(s: reading_list)

      expect(response.body).to eq("OK")
    end

    it "marks a feed's stories read" do
      story = create(:story)
      other = create(:story)

      mark_all_as_read(s: "feed/#{story.feed_id}")

      expect([story, other].map { it.reload.is_read }).to eq([true, false])
    end

    it "marks a group's stories read" do
      story = create(:story, :with_group)
      other = create(:story)

      mark_all_as_read(s: "user/-/label/#{story.feed.group.name}")

      expect([story, other].map { it.reload.is_read }).to eq([true, false])
    end

    it "leaves stories fetched after the given time unread" do
      older = create(:story, created_at: Time.zone.at(100))
      newer = create(:story, created_at: Time.zone.at(200))

      mark_all_as_read(s: reading_list, ts: "150000000")

      expect([older, newer].map { it.reload.is_read }).to eq([true, false])
    end

    it "does nothing for an unknown stream" do
      story = create(:story)

      expect { mark_all_as_read(s: liked) }
        .not_to change_record(story, :is_read)
    end

    it "leaves other users' stories alone" do
      story = other_users_story

      expect { mark_all_as_read(s: reading_list) }
        .not_to change_record(story, :is_read)
    end
  end
end
