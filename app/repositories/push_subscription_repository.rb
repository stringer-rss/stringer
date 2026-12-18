# frozen_string_literal: true

module PushSubscriptionRepository
  def self.list_active_for(user)
    user.push_subscriptions.active
  end

  def self.find(id)
    PushSubscription.find_by(id:)
  end

  # Saves the browser's subscription for the user, turning it on. Returns
  # false when the subscription is invalid.
  def self.save(user, endpoint:, p256dh_key:, auth_key:)
    subscription = user.push_subscriptions.find_or_initialize_by(endpoint:)
    subscription.update!(p256dh_key:, auth_key:, active: true)
    true
  rescue ActiveRecord::RecordInvalid
    false
  end

  def self.delete_for(user, endpoint)
    user.push_subscriptions.destroy_by(endpoint:)
  end

  def self.delete_endpoint(endpoint)
    PushSubscription.where(endpoint:).delete_all
  end
end
