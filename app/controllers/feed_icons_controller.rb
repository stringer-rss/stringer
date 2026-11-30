# frozen_string_literal: true

class FeedIconsController < ApplicationController
  # Apps fetch icons from the Google Reader API's iconUrl without logging
  # in, so they use a signed link that can't be guessed instead.
  skip_before_action :complete_setup, only: [:signed]
  skip_before_action :authenticate_user, only: [:signed]

  # Icon URLs change whenever the icon does, so browsers can keep them.
  def show
    feed = authorization.check(Feed.find(params.expect(:feed_id)))

    send_icon(feed.icon)
  end

  def signed
    authorization.skip

    send_icon(FeedIcon.find_signed(params[:token], purpose: :feed_icon))
  end

  private

  def send_icon(icon)
    return head(:not_found) unless icon&.data

    expires_in(1.year)
    send_data(icon.data, type: icon.content_type, disposition: "inline")
  end
end
