# frozen_string_literal: true

# Shared by the Google Reader API request specs. Not included in every
# request spec, since `headers` and `json` are common names.
module GoogleReaderHelpers
  def api_user
    default_user.tap do |user|
      user.update!(app_password: "x") unless user.google_reader_token
    end
  end

  def headers(token = api_user.google_reader_token)
    { "Authorization" => "GoogleLogin auth=#{token}" }
  end

  def api_get(path, **params)
    get(path, params:, headers:)
  end

  def json
    response.parsed_body
  end

  def other_users_story
    api_user
    create(:story, feed: create(:feed, user: create(:user)))
  end
end
