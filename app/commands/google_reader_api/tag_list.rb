# frozen_string_literal: true

# The starred state, plus a label for each group.
module GoogleReaderAPI::TagList
  def self.call(authorization)
    groups = authorization.scope(GroupRepository.list)

    { tags: [{ id: GoogleReaderAPI::Stream::STARRED }, *groups.map { tag(it) }] }
  end

  def self.tag(group)
    { id: GoogleReaderAPI::Stream.label(group), type: "folder" }
  end
end
