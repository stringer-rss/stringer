# frozen_string_literal: true

# The "T" token apps fetch before changing anything and send with each
# change. It's a hash of the login token, so it can't be used to log in if it
# leaks. Stringer doesn't check it: requests already need the login token in
# a header, which a web page can't forge, and apps like Reeder send a dummy
# value anyway.
module GoogleReaderAPI::ActionToken
  def self.call(user)
    Digest::SHA256.hexdigest("action:#{user.google_reader_token}")
  end
end
