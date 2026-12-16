# frozen_string_literal: true

# Real VAPID keys, so specs can send push messages through the web-push gem to
# a push service stubbed with WebMock.
RSpec.configure do |config|
  config.before(:suite) do
    key = WebPush.generate_key
    web_push = Rails.configuration.x.web_push
    web_push.public_key = key.public_key
    web_push.private_key = key.private_key
    web_push.subject = "mailto:test@example.com"
  end
end
