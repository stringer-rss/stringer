# frozen_string_literal: true

# Saves and removes the current browser's push subscription. Called from the
# notifications toggle on the account page.
class PushSubscriptionsController < ApplicationController
  skip_before_action(:authenticate_user, only: :sync)

  def create
    authorization.skip

    if PushSubscriptionRepository.save(current_user, **subscription_params)
      head(:created)
    else
      head(:unprocessable_content)
    end
  end

  def destroy
    authorization.skip

    endpoint = params.expect(:endpoint)
    PushSubscriptionRepository.delete_for(current_user, endpoint)
    head(:no_content)
  end

  # Called on page load after someone logs in or out, and by the
  # notifications toggle. Responds with whether the current user gets
  # notifications on this browser.
  def sync
    authorization.skip

    endpoint = params.expect(:endpoint)
    user_ids = current_user.logged_in? ? [current_user.id] : []
    active = PushSubscription.sync(endpoint:, user_ids:)

    render(json: { active: active.exists? })
  end

  private

  # Takes the shape of the browser's `PushSubscription.toJSON()`.
  def subscription_params
    subscription =
      params.expect(subscription: [:endpoint, { keys: [:p256dh, :auth] }])

    {
      endpoint: subscription[:endpoint],
      p256dh_key: subscription.dig(:keys, :p256dh),
      auth_key: subscription.dig(:keys, :auth)
    }
  end
end
