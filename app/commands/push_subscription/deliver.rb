# frozen_string_literal: true

# Sends one push notification. Takes the subscription's id rather than the
# record, so the job does nothing if the user turned notifications off or
# logged out before it ran.
module PushSubscription::Deliver
  class << self
    def call(subscription_id, title:, body:, path:)
      subscription = PushSubscriptionRepository.find(subscription_id)
      return unless subscription&.active?

      send_message(subscription, JSON.generate({ title:, body:, path: }))
    rescue WebPush::ExpiredSubscription, WebPush::InvalidSubscription
      # The browser's subscription is gone, so it's gone for every user on it.
      PushSubscriptionRepository.delete_endpoint(subscription.endpoint)
    end

    private

    def send_message(subscription, message)
      WebPush.payload_send(
        message:,
        endpoint: subscription.endpoint,
        p256dh: subscription.p256dh_key,
        auth: subscription.auth_key,
        vapid: Rails.configuration.x.web_push.to_h
      )
    end
  end
end
