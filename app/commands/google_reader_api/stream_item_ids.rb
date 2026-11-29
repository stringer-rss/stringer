# frozen_string_literal: true

# The ids of one page of a stream's stories. See StreamItems for the params.
module GoogleReaderAPI::StreamItemIds
  def self.call(params, authorization)
    page = GoogleReaderAPI::StreamItems.call(params, authorization)

    { itemRefs: page.stories.map { |story| item_ref(story) } }
      .merge(continuation: page.continuation).compact
  end

  def self.item_ref(story)
    {
      id: story.id.to_s,
      directStreamIds: [],
      timestampUsec: GoogleReaderItem.usec(story.created_at)
    }
  end
end
