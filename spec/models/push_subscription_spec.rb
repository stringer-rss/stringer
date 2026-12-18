# frozen_string_literal: true

RSpec.describe PushSubscription do
  def without_public_key
    web_push = Rails.configuration.x.web_push
    public_key = web_push.public_key
    web_push.public_key = nil
    yield
  ensure
    web_push.public_key = public_key
  end

  it { is_expected.to belong_to(:user).required }
  it { is_expected.to validate_presence_of(:endpoint) }
  it { is_expected.to validate_presence_of(:p256dh_key) }
  it { is_expected.to validate_presence_of(:auth_key) }

  it do
    create(:push_subscription)

    expect(build(:push_subscription))
      .to validate_uniqueness_of(:endpoint).scoped_to(:user_id)
  end

  describe ".sync" do
    def endpoint = "https://push.example.com/shared"

    def sync(user_ids) = described_class.sync(endpoint:, user_ids:)

    it "turns on the given users' rows for the endpoint" do
      subscription = create(:push_subscription, endpoint:, active: false)

      sync([subscription.user_id])

      expect(subscription.reload.active).to be(true)
    end

    it "turns off other users' rows for the endpoint" do
      subscription = create(:push_subscription, endpoint:)

      sync([create(:user).id])

      expect(subscription.reload.active).to be(false)
    end

    it "turns off every row for the endpoint when nobody is logged in" do
      subscription = create(:push_subscription, endpoint:)

      sync([])

      expect(subscription.reload.active).to be(false)
    end

    it "leaves other endpoints alone" do
      subscription = create(:push_subscription)

      sync([])

      expect(subscription.reload.active).to be(true)
    end

    it "returns the rows that are now on" do
      subscription = create(:push_subscription, endpoint:, active: false)
      create(:push_subscription, endpoint:)

      expect(sync([subscription.user_id])).to contain_exactly(subscription)
    end
  end

  describe ".enabled?" do
    it "returns true when the service worker and keys are set up" do
      with_service_worker { expect(described_class.enabled?).to be(true) }
    end

    it "returns false when the service worker is off" do
      expect(described_class.enabled?).to be(false)
    end

    it "returns false when the public key is missing" do
      without_public_key do
        with_service_worker { expect(described_class.enabled?).to be(false) }
      end
    end
  end
end
