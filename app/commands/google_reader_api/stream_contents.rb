# frozen_string_literal: true

# One page of a stream's full stories. See StreamItems for the params.
module GoogleReaderAPI::StreamContents
  def self.call(params, authorization)
    page = GoogleReaderAPI::StreamItems.call(params, authorization)
    items = GoogleReaderAPI::Items.call(params[:s], page.stories)

    items.merge(continuation: page.continuation).compact
  end
end
