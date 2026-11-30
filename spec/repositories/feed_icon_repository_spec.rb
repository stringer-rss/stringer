# frozen_string_literal: true

RSpec.describe FeedIconRepository do
  def icon_data = FeedIcon.new(content_type: "image/png", data: "png")

  describe ".stale?" do
    it "is true when the feed has no icon row" do
      expect(described_class.stale?(create(:feed))).to be(true)
    end

    it "is false for a recent lookup" do
      icon = create(:feed_icon, fetched_at: 1.day.ago)

      expect(described_class.stale?(icon.feed)).to be(false)
    end

    it "is true for an old lookup" do
      icon = create(:feed_icon, fetched_at: 31.days.ago)

      expect(described_class.stale?(icon.feed)).to be(true)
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
