# frozen_string_literal: true

# Sends one push notification. Takes the subscription's id rather than the
# record, so the job does nothing if the user turned notifications off before
# it ran. Subscriptions the push service no longer knows are deleted.
module PushSubscription::Deliver
  class << self
    def call(subscription_id, title:, body:, path:)
      subscription = PushSubscriptionRepository.find(subscription_id)
      return unless subscription

      send_message(subscription, JSON.generate({ title:, body:, path: }))
    rescue WebPush::ExpiredSubscription, WebPush::InvalidSubscription
      PushSubscriptionRepository.delete(subscription)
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
