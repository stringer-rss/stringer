# frozen_string_literal: true

class UserRepository
  def self.fetch(id)
    return nil unless id

    User.find(id)
  end

  def self.fetch_by_username(username)
    User.find_by(username:)
  end

  # Users without an app password have no token, so a blank one must never
  # match them.
  def self.fetch_by_google_reader_token(token)
    return nil if token.blank?

    User.find_by(google_reader_token: token)
  end

  def self.setup_complete?
    User.any?
  end

  def self.save(user)
    user.save
    user
  end

  def self.delete(user)
    user.destroy!
  end

  def self.first
    User.first
  end
end
