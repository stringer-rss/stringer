# frozen_string_literal: true

RSpec.describe ExportsController do
  describe "GET /export" do
    def page
      Capybara.string(response.body)
    end

    it "links to the feeds download" do
      login_as(default_user)

      get "/export"

      expect(page).to have_link("Download feeds", href: "/feeds/export")
    end

    it "links to the starred stories download" do
      login_as(default_user)

      get "/export"

      expect(page).to have_link("Download starred stories", href: /starred/)
    end
  end

  describe "GET /feeds/export" do
    def expected_xml
      <<~XML
        <?xml version="1.0"?>
        <opml version="1.0">
          <head>
            <title>Feeds from Stringer</title>
          </head>
          <body/>
        </opml>
      XML
    end

    it "returns an OPML file" do
      login_as(default_user)

      get "/feeds/export"

      expect(response.body).to eq(expected_xml)
    end

    it "responds with xml content type" do
      login_as(default_user)

      get "/feeds/export"

      expect(response.header["Content-Type"]).to include("application/xml")
    end

    it "responds with disposition attachment" do
      login_as(default_user)

      get "/feeds/export"

      expected =
        "attachment; filename=\"stringer.opml\"; filename*=UTF-8''stringer.opml"
      expect(response.header["Content-Disposition"]).to eq(expected)
    end
  end

  describe "GET /starred/export" do
    # An unstarred story, and a starred story that belongs to someone else.
    def create_other_stories
      create(:story)
      create(:story, :starred, feed: create(:feed, user: create(:user)))
    end

    it "returns only the user's starred stories" do
      login_as(default_user)
      starred = create(:story, :starred).tap { create_other_stories }

      get "/starred/export"

      items = response.parsed_body["items"]
      expect(items.pluck("id")).to eq([starred.entry_id])
    end

    it "responds with json content type" do
      login_as(default_user)

      get "/starred/export"

      expect(response.header["Content-Type"]).to include("application/json")
    end

    it "responds with disposition attachment" do
      login_as(default_user)

      get "/starred/export"

      expected =
        "attachment; filename=\"starred.json\"; filename*=UTF-8''starred.json"
      expect(response.header["Content-Disposition"]).to eq(expected)
    end
  end
end
