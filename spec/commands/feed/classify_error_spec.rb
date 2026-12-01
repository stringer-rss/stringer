# frozen_string_literal: true

RSpec.describe Feed::ClassifyError do
  def http_error(status)
    SafeFetch::HttpError.new(status)
  end

  it "sorts missing feeds as not found" do
    expect([404, 410].map { described_class.call(http_error(it)) })
      .to all(eq("not_found"))
  end

  it "sorts refused access as forbidden" do
    expect([401, 403].map { described_class.call(http_error(it)) })
      .to all(eq("forbidden"))
  end

  it "sorts 5xx responses as server errors" do
    expect([500, 503].map { described_class.call(http_error(it)) })
      .to all(eq("server_error"))
  end

  it "sorts other HTTP statuses as HTTP errors" do
    expect(described_class.call(http_error(302))).to eq("http_error")
  end

  it "sorts timeouts" do
    errors = [Net::OpenTimeout.new, Net::ReadTimeout.new]

    expect(errors.map { described_class.call(it) }).to all(eq("timeout"))
  end

  it "sorts connection problems" do
    errors = [SocketError, Errno::ECONNREFUSED, OpenSSL::SSL::SSLError]

    expect(errors.map { described_class.call(it.new) })
      .to all(eq("connection_failed"))
  end

  it "sorts parse failures as not a feed" do
    error = Feedjira::NoParserAvailable.new

    expect(described_class.call(error)).to eq("not_a_feed")
  end

  it "sorts refused addresses as unsafe" do
    errors = [
      SafeFetch::UnsafeUrl.new,
      PrivateAddressCheck::PrivateConnectionAttemptedError.new
    ]

    expect(errors.map { described_class.call(it) }).to all(eq("unsafe_url"))
  end

  it "sorts anything else as other" do
    expect(described_class.call(StandardError.new)).to eq("other")
  end
end
