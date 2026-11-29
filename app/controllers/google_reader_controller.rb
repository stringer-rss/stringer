# frozen_string_literal: true

# Google Reader API for third-party apps. Apps log in with the username and
# app password, then send the returned token with each request in an
# "Authorization: GoogleLogin auth=<token>" header.
class GoogleReaderController < ApplicationController
  skip_before_action :complete_setup
  skip_before_action :authenticate_user, only: [:client_login]
  skip_forgery_protection

  def client_login
    authorization.skip

    token = GoogleReaderAPI::ClientLogin.call(
      username: params[:Email],
      password: params[:Passwd]
    )

    if token
      render(plain: "SID=#{token}\nLSID=null\nAuth=#{token}\n")
    else
      render(plain: "Error=BadAuthentication\n", status: :unauthorized)
    end
  end

  def token
    authorization.skip

    render(plain: GoogleReaderAPI::ActionToken.call(current_user))
  end

  def user_info
    authorization.skip

    render(json: GoogleReaderAPI::UserInfo.call(current_user))
  end

  def subscription_list
    render(json: GoogleReaderAPI::SubscriptionList.call(authorization))
  end

  def tag_list
    render(json: GoogleReaderAPI::TagList.call(authorization))
  end

  def unread_count
    render(json: GoogleReaderAPI::UnreadCount.call(authorization))
  end

  def stream_item_ids
    render(json: GoogleReaderAPI::StreamItemIds.call(params, authorization))
  end

  def stream_item_contents
    render(
      json: GoogleReaderAPI::StreamItemContents.call(item_ids, authorization)
    )
  end

  def stream_contents
    stream_params = params.merge(s: params[:stream] || params[:s])

    render(
      json: GoogleReaderAPI::StreamContents.call(stream_params, authorization)
    )
  end

  def edit_tag
    GoogleReaderAPI::EditTag.call(
      item_ids: repeated_param("i"),
      add: repeated_param("a"),
      remove: repeated_param("r"),
      authorization:
    )

    render(plain: "OK")
  end

  def mark_all_as_read
    GoogleReaderAPI::MarkAllAsRead.call(
      stream_id: params[:s],
      fetched_until_usec: params[:ts],
      authorization:
    )

    render(plain: "OK")
  end

  private

  def authenticate_user
    return if current_user

    render(plain: "Unauthorized\n", status: :unauthorized)
  end

  def current_user
    return @current_user if defined?(@current_user)

    @current_user = UserRepository.fetch_by_google_reader_token(header_token)
  end

  def header_token
    request.authorization.to_s[/\AGoogleLogin auth=(\S+)\z/, 1]
  end

  def item_ids
    repeated_param("i")
  end

  # Apps repeat some params once per value (i=1&i=2), which Rails' params
  # would collapse to the last one, so read them from the raw query and body.
  def repeated_param(name)
    [request.query_string, request.raw_post].flat_map do |query|
      Array(Rack::Utils.parse_query(query)[name])
    end
  end
end
