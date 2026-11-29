# frozen_string_literal: true

class ExportsController < ApplicationController
  def index
    authorization.skip

    render(Views::Exports::Index.new)
  end

  def opml
    xml = Feed::ExportToOpml.call(authorization.scope(Feed.all))

    send_data(
      xml,
      type: "application/xml",
      disposition: "attachment",
      filename: "stringer.opml"
    )
  end

  def starred
    stories = StoryRepository.all_starred.includes(feed: :group)
    json = ExportStarredStories.call(authorization.scope(stories))

    send_data(
      json,
      type: "application/json",
      disposition: "attachment",
      filename: "starred.json"
    )
  end
end
