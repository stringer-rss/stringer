# frozen_string_literal: true

class Feed < ApplicationRecord
  has_many :stories, -> { order(published: :desc) }, dependent: :delete_all
  has_many :unread_stories, -> { unread }, class_name: "Story"
  has_one :icon, class_name: "FeedIcon", dependent: :delete
  # Whether the feed has an icon, and when it was fetched, without loading
  # the image. Preload it for lists of feeds or stories.
  has_one :usable_icon,
          -> { where.not(data: nil).select(:id, :feed_id, :fetched_at) },
          class_name: "FeedIcon",
          inverse_of: false
  belongs_to :group
  belongs_to :user

  delegate :name, to: :group, prefix: true, allow_nil: true

  validates :url, presence: true, uniqueness: { scope: :user_id }
  validates :user_id, presence: true

  # The site's home page starts as the feed URL until a fetch finds the
  # site's own link.
  before_save { self.site_url = url if site_url.blank? }

  # Only on change, so rows stored before this validation existed can still
  # record status and last_fetched updates.
  validate :url_scheme_is_allowed, if: :url_changed?

  enum :status, { green: 0, yellow: 1, red: 2 }

  scope :with_unread_stories_counts,
        lambda {
          left_joins(:unread_stories)
            .select("feeds.*, count(stories.id) as unread_stories_count")
            .group("feeds.id")
        }

  def status_bubble
    return "yellow" if status == "red" && stories.any?

    status
  end

  def as_fever_json
    {
      id:,
      favicon_id: usable_icon&.id || 0,
      title: name || "",
      url:,
      site_url:,
      is_spark: 0,
      last_updated_on_time: last_fetched.to_i
    }
  end

  private

  # Mirrors SafeFetch so we never store a url we would refuse to fetch. This
  # also keeps `javascript:` out of the feed link rendered on /feeds and out
  # of the urls handed to Fever clients and OPML exports.
  def url_scheme_is_allowed
    return if url.blank?
    return if SafeFetch::ALLOWED_SCHEMES.include?(SafeFetch.scheme(url))

    errors.add(:url, "must be an http or https address")
  end
end
