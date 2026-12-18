# frozen_string_literal: true

module ConfigHelpers
  # Turns on the service worker, and with it push notifications, for the
  # block. It's off in the test environment.
  def with_service_worker
    Rails.configuration.x.service_worker = true
    yield
  ensure
    Rails.configuration.x.service_worker = false
  end

  # Removes the VAPID public key for the block, which turns off push
  # notifications.
  def without_public_key
    web_push = Rails.configuration.x.web_push
    public_key = web_push.public_key
    web_push.public_key = nil
    yield
  ensure
    web_push.public_key = public_key
  end
end
