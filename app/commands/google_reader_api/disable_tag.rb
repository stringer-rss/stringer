# frozen_string_literal: true

# Deletes a group, from its label stream id. Its feeds become ungrouped.
module GoogleReaderAPI::DisableTag
  def self.call(stream_id, authorization)
    group = GoogleReaderAPI::Stream.group(stream_id, authorization)
    return false unless group

    GroupRepository.delete(group)
    true
  end
end
