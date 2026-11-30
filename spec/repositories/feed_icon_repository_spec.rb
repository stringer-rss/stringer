# frozen_string_literal: true

RSpec.describe FeedIconRepository do
  def icon_data = FeedIcon.new(content_type: "image/png", data: "png")

  describe ".stale?" do
    def stale?(*traits, fetched_at:)
      icon = create(:feed_icon, *traits, fetched_at:)
      described_class.stale?(icon.feed)
    end

    it "is true when the feed has no icon row" do
      expect(described_class.stale?(create(:feed))).to be(true)
    end

    it "is false for an icon found within 30 days" do
      expect(stale?(fetched_at: 29.days.ago)).to be(false)
    end

    it "is true for an icon found over 30 days ago" do
      expect(stale?(fetched_at: 31.days.ago)).to be(true)
    end

    it "is false for a failed lookup within a day" do
      expect(stale?(:not_found, fetched_at: 1.hour.ago)).to be(false)
    end

    it "is true for a failed lookup over a day ago" do
      expect(stale?(:not_found, fetched_at: 2.days.ago)).to be(true)
    end
  end

  describe ".save" do
    it "saves the icon" do
      feed = create(:feed)

      described_class.save(feed, icon_data)

      expect(feed.reload.icon).to have_attributes(content_type: "image/png")
    end

    it "replaces an earlier lookup" do
      feed = create(:feed_icon, :not_found).feed

      expect { described_class.save(feed, icon_data) }
        .not_to change(FeedIcon, :count)
    end

    it "records a failed lookup" do
      feed = create(:feed)

      described_class.save(feed, nil)

      expect(feed.reload.icon).to have_attributes(data: nil)
    end
  end
end
