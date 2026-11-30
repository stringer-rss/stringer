# frozen_string_literal: true

# A feed's site icon. A row without data records a lookup that found no
# usable icon, so it isn't retried on every fetch.
class FeedIcon < ApplicationRecord
  belongs_to :feed
  has_one :user, through: :feed

  delegate :user_id, to: :feed
end
