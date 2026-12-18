# frozen_string_literal: true

# A browser has one push subscription, so users who share a browser share its
# endpoint. Each gets their own row, and `active` turns off when they log out.
class SharePushSubscriptionsBetweenUsers < ActiveRecord::Migration[8.1]
  def change
    add_column(
      :push_subscriptions,
      :active,
      :boolean,
      null: false,
      default: true,
    )
    remove_index(:push_subscriptions, :endpoint, unique: true)
    add_index(:push_subscriptions, [:endpoint, :user_id], unique: true)
  end
end
