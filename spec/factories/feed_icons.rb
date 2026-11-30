# frozen_string_literal: true

FactoryBot.define do
  factory(:feed_icon) do
    feed
    content_type { "image/png" }
    data { "\x89PNG\r\n\x1A\nimage".b }
    fetched_at { Time.current }

    trait :not_found do
      content_type { nil }
      data { nil }
    end
  end
end
