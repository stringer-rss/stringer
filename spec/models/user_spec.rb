# frozen_string_literal: true

RSpec.describe User do
  it { is_expected.to have_many(:push_subscriptions).dependent(:delete_all) }

  describe "#update_google_reader_token" do
    it "sets a token when the app password is set" do
      user = create(:user)

      user.update!(app_password: "app-secret")

      expect(user.google_reader_token).to match(/\A\h{64}\z/)
    end

    it "changes the token when the app password changes" do
      user = create(:user, app_password: "app-secret")

      expect { user.update!(app_password: "new-app-secret") }
        .to change(user, :google_reader_token)
    end

    it "clears the token when the app password is removed" do
      user = create(:user, app_password: "app-secret")

      user.update!(app_password: nil)

      expect(user.google_reader_token).to be_nil
    end

    it "keeps the token when other fields change" do
      user = create(:user, app_password: "app-secret")

      expect { user.update!(stories_order: "asc") }
        .not_to change(user, :google_reader_token)
    end
  end

  describe "app password validation" do
    it "requires the confirmation to match" do
      user = build(:user, app_password: "a", app_password_confirmation: "b")

      expect(user).not_to be_valid
    end
  end

  describe "time zone validation" do
    it "accepts a known time zone" do
      expect(build(:user, time_zone: "Asia/Tokyo")).to be_valid
    end

    it "rejects an unknown time zone" do
      expect(build(:user, time_zone: "Mars/Olympus")).not_to be_valid
    end
  end

  describe "#update_api_key" do
    it "updates the api key when the username changed" do
      user = create(:user, username: "stringer", password: "super-secret")
      user.update!(username: "booger")

      expect(user.api_key).to eq(Digest::MD5.hexdigest("booger:super-secret"))
    end

    it "updates the api key when the password changed" do
      user = create(:user, username: "stringer", password: "super-secret")
      user.update!(password: "new-password")

      expect(user.api_key).to eq(Digest::MD5.hexdigest("stringer:new-password"))
    end

    it "uses the new password when password challenge is also given" do
      user = create(:user, username: "stringer", password: "super-secret")
      user.update!(password_challenge: "super-secret", password: "new-password")

      expect(user.api_key).to eq(Digest::MD5.hexdigest("stringer:new-password"))
    end

    it "uses the password challenge when only the username changed" do
      user = create(:user, username: "stringer", password: "super-secret")
      user = described_class.find(user.id)
      user.update!(username: "booger", password_challenge: "super-secret")

      expect(user.api_key).to eq(Digest::MD5.hexdigest("booger:super-secret"))
    end

    it "does nothing when the username and password have not changed" do
      user = create(:user, username: "stringer", password: "super-secret")
      user = described_class.find(user.id)

      expect { user.save! }.to not_change(user, :api_key).and not_raise_error
    end

    it "raises an error when password and password challenge are blank" do
      user = create(:user, username: "stringer", password: "super-secret")
      user = described_class.find(user.id)
      expected_message = "Cannot change username without providing a password"

      expect { user.update!(username: "booger") }
        .to raise_error(ActiveRecord::ActiveRecordError, expected_message)
    end
  end
end
