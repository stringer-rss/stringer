# frozen_string_literal: true

RSpec.describe PushSubscriptionRepository do
  def keys = { p256dh_key: "p256dh", auth_key: "auth" }

  describe ".list_active_for" do
    it "returns the user's active subscriptions" do
      subscription = create(:push_subscription)
      create(:push_subscription, user: subscription.user, active: false)
      create(:push_subscription)

      expect(described_class.list_active_for(subscription.user))
        .to eq([subscription])
    end
  end

  describe ".find" do
    it "returns the subscription" do
      subscription = create(:push_subscription)

      expect(described_class.find(subscription.id)).to eq(subscription)
    end

    it "returns nil when the subscription does not exist" do
      expect(described_class.find(0)).to be_nil
    end
  end

  describe ".save" do
    it "creates a subscription for the user" do
      user = create(:user)

      described_class.save(user, endpoint: "https://push.example.com", **keys)

      expect(user.push_subscriptions.sole).to have_attributes(keys)
    end

    it "updates the user's existing subscription and turns it on" do
      subscription = create(:push_subscription, active: false)
      endpoint = subscription.endpoint

      described_class.save(subscription.user, endpoint:, **keys)

      expect(subscription.reload).to have_attributes(active: true, **keys)
    end

    it "returns false when the subscription is invalid" do
      result = described_class.save(create(:user), endpoint: "", **keys)

      expect(result).to be(false)
    end
  end

  describe ".delete_for" do
    it "deletes the user's subscription" do
      subscription = create(:push_subscription)

      described_class.delete_for(subscription.user, subscription.endpoint)

      expect(PushSubscription.exists?(subscription.id)).to be(false)
    end

    it "leaves other users' subscriptions alone" do
      subscription = create(:push_subscription)

      described_class.delete_for(create(:user), subscription.endpoint)

      expect(PushSubscription.exists?(subscription.id)).to be(true)
    end
  end

  describe ".delete_endpoint" do
    it "deletes every user's subscription for the endpoint" do
      endpoint = "https://push.example.com/shared"
      create_list(:push_subscription, 2, endpoint:)

      described_class.delete_endpoint(endpoint)

      expect(PushSubscription.where(endpoint:)).to be_empty
    end

    it "leaves other endpoints alone" do
      subscription = create(:push_subscription)

      described_class.delete_endpoint("https://push.example.com/other")

      expect(PushSubscription.exists?(subscription.id)).to be(true)
    end
  end
end
