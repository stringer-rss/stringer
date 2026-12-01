# frozen_string_literal: true

# Guards outbound feed requests against SSRF (CWE-918). Refuses non-http(s)
# schemes and connections to private/reserved IPs, re-checking the connected
# address on every redirect hop via PrivateAddressCheck's socket patch.
module SafeFetch
  module_function

  ALLOWED_SCHEMES = ["http", "https"].freeze
  # Some sites block HTTParty's default "Ruby" user agent as a likely
  # scraper, so say what's asking.
  USER_AGENT = "Stringer (+https://github.com/stringer-rss/stringer)"
  HEADERS = { "User-Agent" => USER_AGENT }.freeze

  class UnsafeUrl < StandardError
  end

  class TooLarge < StandardError
  end

  class HttpError < StandardError
    attr_reader :status

    def initialize(status)
      @status = status
      super("HTTP #{status}")
    end
  end

  # Fetch a URL body under SSRF protection. Raises HttpError unless the
  # server answers with a 2xx, so an error page isn't mistaken for content.
  def body(url)
    guard(url) do
      response = HTTParty.get(url, headers: HEADERS)
      raise(HttpError, response.code) unless response.success?

      response.to_s
    end
  end

  # Fetch a URL body as binary, stopping once it passes `max_bytes`, for
  # things like site icons where the server's answer can't be trusted to be
  # small. Returns nil unless the final response is a 200.
  def limited_body(url, max_bytes:)
    guard(url) do
      body = String.new(encoding: Encoding::BINARY)
      response =
        HTTParty.get(url, headers: HEADERS, stream_body: true) do |fragment|
          next unless fragment.code == 200

          body << fragment
          raise(TooLarge, url) if body.bytesize > max_bytes
        end
      body if response.code == 200
    end
  end

  # Run a block (e.g. Feedbag discovery) under the same protections.
  def guard(url, &)
    raise(UnsafeUrl, url) if ALLOWED_SCHEMES.exclude?(scheme(url))

    PrivateAddressCheck.only_public_connections(&)
  end

  def scheme(url)
    URI.parse(url).scheme
  rescue URI::InvalidURIError
    nil
  end
end
