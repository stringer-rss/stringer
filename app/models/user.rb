# frozen_string_literal: true

class User < ApplicationRecord
  # Names like "America/Chicago", the same names browsers report.
  TIME_ZONES = TZInfo::Timezone.all_identifiers.freeze

  has_secure_password
  # A separate password for Google Reader API clients, so the main password
  # never goes to third-party apps. Blank means the API is turned off.
  has_secure_password :app_password, validations: false

  encrypts :api_key, deterministic: true
  encrypts :google_reader_token, deterministic: true

  has_many(:push_subscriptions, dependent: :delete_all)

  has_many :feeds, dependent: :destroy
  has_many :groups, dependent: :delete_all
  has_one :subscription, dependent: :delete

  validates :username, presence: true, uniqueness: { case_sensitive: false }
  validate :password_challenge_matches
  validates :app_password,
            confirmation: true,
            length: {
              maximum: ActiveModel::SecurePassword::MAX_PASSWORD_LENGTH_ALLOWED
            },
            allow_nil: true
  validates :time_zone, inclusion: { in: TIME_ZONES }

  before_save :update_api_key
  before_save :update_google_reader_token

  enum :stories_order, { desc: "desc", asc: "asc" }, prefix: true
  # "system" follows the device's light or dark setting.
  enum :theme, { system: "system", light: "light", dark: "dark" }, prefix: true

  attr_accessor :password_challenge

  # `password_challenge` logic should be able to be removed in Rails 7.1
  # https://blog.appsignal.com/2023/02/15/whats-new-in-rails-7-1.html#password-challenge-via-has_secure_password
  def password_challenge_matches
    return unless password_challenge

    digested_password = BCrypt::Password.new(password_digest_was)
    return if digested_password.is_password?(password_challenge)

    errors.add(:original_password, "does not match")
  end

  def update_api_key
    return unless password_digest_changed? || username_changed?

    if password_challenge.blank? && password.blank?
      message = "Cannot change username without providing a password"

      raise(ActiveRecord::ActiveRecordError, message)
    end

    password = self.password.presence || password_challenge.presence

    # API key based on Fever spec: https://feedafever.com/api
    self.api_key = Digest::MD5.hexdigest("#{username}:#{password}")
  end

  # A new app password gets a new token, which logs out every app.
  def update_google_reader_token
    return unless app_password_digest_changed?

    self.google_reader_token = app_password_digest && SecureRandom.hex(32)
  end
end
