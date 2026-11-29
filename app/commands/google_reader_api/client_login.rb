# frozen_string_literal: true

# Checks a username and app password, and returns the user's Google Reader
# token, or nil when they don't match or the app password isn't set.
module GoogleReaderAPI::ClientLogin
  def self.call(username:, password:)
    user = UserRepository.fetch_by_username(username)
    return unless user&.authenticate_app_password(password.to_s)

    user.google_reader_token
  end
end
