# frozen_string_literal: true

# Adds and removes states on stories: read, starred and kept unread. Group
# labels on single stories are ignored, since Stringer can't tag stories.
module GoogleReaderAPI::EditTag
  Stream = GoogleReaderAPI::Stream

  # An explicit "mark read" from an app clears keep unread, and keeping a
  # story unread marks it unread, as the keep unread button does.
  ADD = {
    Stream::READ => { is_read: true, keep_unread: false },
    Stream::STARRED => { is_starred: true },
    Stream::KEPT_UNREAD => { is_read: false, keep_unread: true }
  }.freeze

  REMOVE = {
    Stream::READ => { is_read: false },
    Stream::STARRED => { is_starred: false },
    Stream::KEPT_UNREAD => { keep_unread: false }
  }.freeze

  class << self
    def call(item_ids:, add:, remove:, authorization:)
      ids = item_ids.filter_map { |id| GoogleReaderAPI::ItemId.parse(id) }
      stories = authorization.scope(StoryRepository.fetch_by_ids(ids))
      changes = changes(add, ADD).merge(changes(remove, REMOVE))

      StoryRepository.update_all(stories, changes) if changes.any?
    end

    private

    def changes(tags, states)
      tags.map { |tag| states[Stream.normalize(tag)].to_h }.reduce({}, :merge)
    end
  end
end
