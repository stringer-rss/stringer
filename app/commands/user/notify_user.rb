# frozen_string_literal: true

# Sends a push notification to each device the user turned notifications on
# for and is still logged in on. `path` is the page to open when the
# notification is clicked.
module NotifyUser
  def self.call(user, title:, body:, path:)
    PushSubscriptionRepository.list_active_for(user).each do |subscription|
      CallableJob.perform_later(
        PushSubscription::Deliver,
        subscription.id,
        title:,
        body:,
        path:
      )
    end
  end
end
