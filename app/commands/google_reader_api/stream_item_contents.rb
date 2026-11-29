# frozen_string_literal: true

# Full stories for the given ids, in any of the Google Reader id forms.
module GoogleReaderAPI::StreamItemContents
  def self.call(item_ids, authorization)
    ids = item_ids.filter_map { |id| GoogleReaderAPI::ItemId.parse(id) }
    scoped = authorization.scope(StoryRepository.fetch_by_ids(ids))
    stories = scoped.includes(feed: :group).order(id: :desc)

    GoogleReaderAPI::Items.call(GoogleReaderAPI::Stream::READING_LIST, stories)
  end
end
