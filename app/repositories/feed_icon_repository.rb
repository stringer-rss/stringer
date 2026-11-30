# frozen_string_literal: true

module FeedIconRepository
  # How long an icon lasts before it's checked again.
  MAX_AGE = 30.days
  # Failed lookups are retried sooner, since a site may have been down or
  # turning requests away for a while.
  RETRY_AFTER = 1.day

  def self.stale?(feed)
    icons = FeedIcon.where(feed_id: feed.id)
    found = icons.where.not(data: nil).where(fetched_at: MAX_AGE.ago..)
    missing = icons.where(data: nil, fetched_at: RETRY_AFTER.ago..)

    !found.or(missing).exists?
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
