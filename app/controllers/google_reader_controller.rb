# frozen_string_literal: true

# Google Reader API for third-party apps. Apps log in with the username and
# app password, then send the returned token with each request (see
# GoogleReaderRequests).
class GoogleReaderController < ApplicationController
  include GoogleReaderRequests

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
    subscriptions =
      GoogleReaderAPI::SubscriptionList.call(authorization, icon_url:)

    render(json: subscriptions)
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

  # A link apps can fetch without logging in. It carries the fetch time so
  # a new icon gets a new URL.
  def icon_url
    lambda do |icon|
      token = icon.signed_id(purpose: :feed_icon)
      signed_feed_icon_url(token, v: Integer(icon.fetched_at))
    end
  end

  def item_ids
    repeated_param("i")
  end
end
