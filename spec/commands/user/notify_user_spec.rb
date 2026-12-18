# frozen_string_literal: true

RSpec.describe NotifyUser do
  def message = { title: "Hi", body: "Hello", path: "/account" }

  def notify(user)
    with_test_adapter { yield(-> { described_class.call(user, **message) }) }
  end

  it "queues a notification for each of the user's subscriptions" do
    user = create(:user)
    create_list(:push_subscription, 2, user:)

    notify(user) do |call|
      expect(call).to have_enqueued_job(CallableJob).exactly(2).times
    end
  end

  it "passes the subscription id and message to the job" do
    subscription = create(:push_subscription)
    job_args = [PushSubscription::Deliver, subscription.id, message]

    notify(subscription.user) do |call|
      expect(call).to have_enqueued_job(CallableJob).with(*job_args)
    end
  end

  it "skips subscriptions the user is logged out of" do
    subscription = create(:push_subscription, active: false)

    notify(subscription.user) do |call|
      expect(call).not_to have_enqueued_job
    end
  end

  it "skips other users' subscriptions" do
    create(:push_subscription)

    notify(create(:user)) { |call| expect(call).not_to have_enqueued_job }
  end
end
