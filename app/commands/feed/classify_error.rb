# frozen_string_literal: true

# Sorts an error raised while fetching a feed into a category the UI can
# explain in any language (see `feeds.fetch_errors` in the locale files).
module Feed::ClassifyError
  CONNECTION_ERRORS = [
    SocketError,
    SystemCallError,
    OpenSSL::SSL::SSLError
  ].freeze

  class << self
    def call(error)
      case error
      when SafeFetch::HttpError then http_category(error.status)
      when Net::OpenTimeout, Net::ReadTimeout then "timeout"
      when *CONNECTION_ERRORS then "connection_failed"
      when Feedjira::NoParserAvailable then "not_a_feed"
      when SafeFetch::UnsafeUrl, PrivateAddressCheck::PrivateConnectionAttemptedError
        "unsafe_url"
      else "other"
      end
    end

    private

    def http_category(status)
      case status
      when 404, 410 then "not_found"
      when 401, 403 then "forbidden"
      when 500..599 then "server_error"
      else "http_error"
      end
    end
  end
end
