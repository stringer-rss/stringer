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
end
