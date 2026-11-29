# frozen_string_literal: true

# Renames a group, from its label stream id ("s") to a new one ("dest").
# Returns whether it worked; it doesn't when the new name is taken.
module GoogleReaderAPI::RenameTag
  def self.call(stream_id, dest, authorization)
    group = GoogleReaderAPI::Stream.group(stream_id, authorization)
    name = GoogleReaderAPI::Stream.label_name(dest)
    return false unless group && name

    GroupRepository.rename(group, name)
  end
end
