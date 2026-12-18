# frozen_string_literal: true

RSpec.describe PushSubscriptionsController do
  def endpoint = "https://push.example.com/abc"

  def post_subscription(endpoint: self.endpoint)
    keys = { p256dh: "p256dh", auth: "auth" }
    params = { subscription: { endpoint:, keys: } }
    post(push_subscription_path, params:, as: :json)
  end

  def sync_subscription(endpoint)
    post(sync_push_subscription_path, params: { endpoint: }, as: :json)
  end

  def delete_subscription(endpoint)
    delete(push_subscription_path, params: { endpoint: }, as: :json)
  end

  describe "#create" do
    it "responds with created" do
      login_as(create(:user))

      post_subscription

      expect(response).to have_http_status(:created)
    end

    it "saves the subscription for the current user" do
      user = create(:user)
      login_as(user)

      post_subscription

      expected = { endpoint:, p256dh_key: "p256dh", auth_key: "auth" }
      expect(user.push_subscriptions.sole).to have_attributes(expected)
    end

    it "keeps other users' subscriptions for the same browser" do
      subscription = create(:push_subscription, endpoint:)
      login_as(create(:user))

      post_subscription

      expect(PushSubscription.where(endpoint:))
        .to include(subscription).and(have_attributes(count: 2))
    end

    it "turns the current user's subscription back on" do
      subscription = create(:push_subscription, endpoint:, active: false)
      login_as(subscription.user)

      post_subscription

      expect(subscription.reload.active).to be(true)
    end

    it "responds with an error when the subscription is invalid" do
      login_as(create(:user))

      post_subscription(endpoint: "")

      expect(response).to have_http_status(:unprocessable_content)
    end

    it "redirects when not logged in" do
      create(:user)

      post_subscription

      expect(response).to redirect_to(login_path)
    end
  end

  describe "#destroy" do
    it "responds with no content" do
      subscription = create(:push_subscription)
      login_as(subscription.user)

      delete_subscription(subscription.endpoint)

      expect(response).to have_http_status(:no_content)
    end

    it "removes the current user's subscription" do
      subscription = create(:push_subscription)
      login_as(subscription.user)

      delete_subscription(subscription.endpoint)

      expect(PushSubscription.exists?(subscription.id)).to be(false)
    end

    it "leaves other users' subscriptions alone" do
      subscription = create(:push_subscription)
      login_as(create(:user))

      delete_subscription(subscription.endpoint)

      expect(PushSubscription.exists?(subscription.id)).to be(true)
    end
  end

  describe "#sync" do
    it "turns on the current user's subscription for the browser" do
      subscription = create(:push_subscription, active: false)
      login_as(subscription.user)

      sync_subscription(subscription.endpoint)

      expect(subscription.reload.active).to be(true)
    end

    it "responds that the current user's subscription is on" do
      subscription = create(:push_subscription, active: false)
      login_as(subscription.user)

      sync_subscription(subscription.endpoint)

      expect(response.parsed_body).to eq("active" => true)
    end

    it "turns off other users' subscriptions for the browser" do
      subscription = create(:push_subscription)
      login_as(create(:user))

      sync_subscription(subscription.endpoint)

      expect(subscription.reload.active).to be(false)
    end

    it "responds that the subscription is off for another user" do
      subscription = create(:push_subscription)
      login_as(create(:user))

      sync_subscription(subscription.endpoint)

      expect(response.parsed_body).to eq("active" => false)
    end

    it "turns off every subscription for the browser when logged out" do
      subscription = create(:push_subscription)

      sync_subscription(subscription.endpoint)

      expect(subscription.reload.active).to be(false)
    end
  end
end
