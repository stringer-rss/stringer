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

    expect(build(:push_subscription)).to validate_uniqueness_of(:endpoint)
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
