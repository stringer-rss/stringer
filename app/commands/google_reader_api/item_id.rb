# frozen_string_literal: true

# Google Reader story ids come in two forms: a long one,
# "tag:google.com,2005:reader/item/" followed by 16 hex digits, and a short
# one, the plain decimal number. Some apps also send the 16 hex digits alone.
module GoogleReaderAPI::ItemId
  PREFIX = "tag:google.com,2005:reader/item/"

  def self.long(id)
    "#{PREFIX}#{format('%016x', id)}"
  end

  # The story id for any of the forms, or nil when it isn't one.
  def self.parse(value)
    value = value.to_s

    if value.start_with?(PREFIX)
      Integer(value.delete_prefix(PREFIX), 16)
    elsif value.match?(/\A\h{16}\z/)
      Integer(value, 16)
    else
      Integer(value, 10)
    end
  rescue ArgumentError
    nil
  end
end
