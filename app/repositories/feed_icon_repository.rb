# frozen_string_literal: true

module FeedIconRepository
  # How long an icon, or a failed lookup, lasts before it's checked again.
  MAX_AGE = 30.days

  def self.stale?(feed)
    !FeedIcon.exists?(feed_id: feed.id, fetched_at: MAX_AGE.ago..)
  end

  def self.with_images
    FeedIcon.where.not(data: nil)
  end

  # Saves the icon, or records a failed lookup when `icon` is nil.
  def self.save(feed, icon)
    attributes = {
      content_type: icon&.content_type,
      data: icon&.data,
      fetched_at: Time.current
    }

    FeedIcon.find_or_initialize_by(feed_id: feed.id).update!(attributes)
  end
end
