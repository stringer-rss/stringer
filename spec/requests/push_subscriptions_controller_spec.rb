# frozen_string_literal: true

RSpec.describe PushSubscriptionsController do
  def endpoint = "https://push.example.com/abc"

  def post_subscription(endpoint: self.endpoint)
    keys = { p256dh: "p256dh", auth: "auth" }
    params = { subscription: { endpoint:, keys: } }
    post(push_subscription_path, params:, as: :json)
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

    it "moves an existing subscription to the current user" do
      subscription = create(:push_subscription)
      user = create(:user)
      login_as(user)

      post_subscription(endpoint: subscription.endpoint)

      expect(subscription.reload.user).to eq(user)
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
end
