# frozen_string_literal: true

RSpec.describe PushSubscription::Deliver do
  def deliver(subscription)
    described_class.call(
      subscription.id,
      title: "Hi",
      body: "Hello",
      path: "/account"
    )
  end

  def stub_push_service(subscription, status:)
    stub_request(:post, subscription.endpoint).to_return(status:)
  end

  it "sends the message to the push service" do
    subscription = create(:push_subscription)
    push_service = stub_push_service(subscription, status: 201)

    deliver(subscription)

    expect(push_service).to have_been_requested
  end

  it "does nothing when the subscription was removed" do
    subscription = create(:push_subscription)
    subscription.destroy!

    expect { deliver(subscription) }.not_to raise_error
  end

  it "does nothing when the user has logged out" do
    subscription = create(:push_subscription, active: false)
    push_service = stub_push_service(subscription, status: 201)

    deliver(subscription)

    expect(push_service).not_to have_been_requested
  end

  it "deletes the subscription when it has expired" do
    subscription = create(:push_subscription)
    stub_push_service(subscription, status: 410)

    deliver(subscription)

    expect(PushSubscription.exists?(subscription.id)).to be(false)
  end

  it "deletes the subscription when the push service does not know it" do
    subscription = create(:push_subscription)
    stub_push_service(subscription, status: 404)

    deliver(subscription)

    expect(PushSubscription.exists?(subscription.id)).to be(false)
  end

  it "deletes other users' rows for an expired endpoint" do
    subscription = create(:push_subscription)
    other = create(:push_subscription, endpoint: subscription.endpoint)
    stub_push_service(subscription, status: 410)

    deliver(subscription)

    expect(PushSubscription.exists?(other.id)).to be(false)
  end

  it "raises other push errors" do
    subscription = create(:push_subscription)
    stub_push_service(subscription, status: 403)

    expect { deliver(subscription) }.to raise_error(WebPush::Unauthorized)
  end
end
