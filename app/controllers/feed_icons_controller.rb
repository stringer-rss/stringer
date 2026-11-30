# frozen_string_literal: true

class FeedIconsController < ApplicationController
  # Icon URLs change whenever the icon does, so browsers can keep them.
  def show
    feed = authorization.check(Feed.find(params.expect(:feed_id)))
    icon = feed.icon
    return head(:not_found) unless icon&.data

    expires_in(1.year)
    send_data(icon.data, type: icon.content_type, disposition: "inline")
  end
end
