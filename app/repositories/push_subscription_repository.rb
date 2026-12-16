# frozen_string_literal: true

module PushSubscriptionRepository
  def self.list_for(user)
    user.push_subscriptions
  end

  def self.find(id)
    PushSubscription.find_by(id:)
  end

  # Saves the browser's subscription for the user, taking it over from whoever
  # had it before. Returns false when the subscription is invalid.
  def self.save(user, endpoint:, p256dh_key:, auth_key:)
    subscription = PushSubscription.find_or_initialize_by(endpoint:)
    subscription.update!(user:, p256dh_key:, auth_key:)
    true
  rescue ActiveRecord::RecordInvalid
    false
  end

  def self.delete_for(user, endpoint)
    user.push_subscriptions.destroy_by(endpoint:)
  end

  def self.delete(subscription)
    subscription.destroy!
  end
end
