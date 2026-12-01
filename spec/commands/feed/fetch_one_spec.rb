# frozen_string_literal: true

RSpec.describe Feed::FetchOne do
  include ActiveSupport::Testing::TimeHelpers

  around { |example| with_test_adapter(&example) }

  def create_entry(**options)
    entry = {
      published: Time.zone.now,
      title: "Run LLMs on my own Mac fast and efficient",
      url: "https://www.secondstate.io/articles/fast-llm-inference",
      content: "",
      id: "test",
      **options
    }
    double(entry)
  end

  def stub_raw_feed(feed, entries: [])
    xml = GenerateXml.call(feed, entries)
    stub_request(:get, feed.url).to_return(status: 200, body: xml)
  end

  def stub_feed_with_link(feed, link)
    xml = <<~XML
      <rss version="2.0"><channel><title>Blog</title>
      <link>#{link}</link></channel></rss>
    XML
    stub_request(:get, feed.url).to_return(status: 200, body: xml)
  end

  it "saves the site's link" do
    feed = create(:feed)
    stub_feed_with_link(feed, "https://example.com/blog")

    expect { described_class.call(feed) }
      .to change_record(feed, :site_url).to("https://example.com/blog")
  end

  it "queues an icon lookup when the feed's icon is stale" do
    feed = create(:feed)
    stub_raw_feed(feed)

    expect { described_class.call(feed) }
      .to enqueue_job(CallableJob).with(Feed::FetchIcon, feed)
  end

  it "doesn't queue an icon lookup when the icon is recent" do
    feed = create(:feed_icon, fetched_at: 1.day.ago).feed
    stub_raw_feed(feed)

    expect { described_class.call(feed) }.not_to enqueue_job(CallableJob)
  end

  context "when no new posts have been added" do
    it "does not add any new posts" do
      feed = create(:feed)
      stub_raw_feed(feed)

      expect { described_class.call(feed) }.not_to change(feed.stories, :count)
    end

    it "does not add posts that are old" do
      feed = create(:feed)
      entry = create_entry(published: Time.zone.local(2013, 1, 1))
      stub_raw_feed(feed, entries: [entry])

      expect { described_class.call(feed) }.not_to change(feed.stories, :count)
    end
  end

  context "when new posts have been added" do
    it "only adds posts that are new" do
      feed = create(:feed)
      stub_raw_feed(feed, entries: [create_entry])

      expect { described_class.call(feed) }
        .to change(feed.stories, :count).by(1)
    end

    it "updates the last fetched time for the feed" do
      feed = create(:feed, last_fetched: Time.zone.local(2013, 1, 1))
      freeze_time
      stub_raw_feed(feed, entries: [create_entry])

      expect { described_class.call(feed) }
        .to change(feed, :last_fetched).to(Time.zone.now)
    end
  end

  context "feed status" do
    it "sets the status to green if things are all good" do
      feed = create(:feed)
      stub_raw_feed(feed)

      expect { described_class.call(feed) }.to change(feed, :status).to("green")
    end

    it "clears the last error when a fetch works again" do
      feed = create(:feed, fetch_error: "timeout", fetch_error_message: "x")
      stub_raw_feed(feed)

      described_class.call(feed)

      expect(feed.reload)
        .to have_attributes(fetch_error: nil, fetch_error_message: nil)
    end

    it "sets the status to red if things go wrong" do
      feed = create(:feed)
      stub_request(:get, feed.url).to_return(status: 404)

      expect { described_class.call(feed) }.to change(feed, :status).to("red")
    end

    it "saves the error's message" do
      feed = create(:feed)
      stub_request(:get, feed.url).to_return(status: 404)
      message = "SafeFetch::HttpError: HTTP 404"

      expect { described_class.call(feed) }
        .to change_record(feed, :fetch_error_message).to(message)
    end

    it "saves when the page isn't a feed" do
      feed = create(:feed)
      stub_request(:get, feed.url).to_return(status: 200, body: "<html/>")

      expect { described_class.call(feed) }
        .to change_record(feed, :fetch_error).to("not_a_feed")
    end

    it "logs the category and message when things go wrong" do
      feed = create(:feed)
      stub_request(:get, feed.url).to_return(status: 500)

      message = "(server_error): SafeFetch::HttpError: HTTP 500"
      expect { described_class.call(feed) }
        .to invoke(:error).on(Rails.logger).with(/#{Regexp.escape(message)}/)
    end
  end
end
