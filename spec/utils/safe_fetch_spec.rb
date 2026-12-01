# frozen_string_literal: true

RSpec.describe SafeFetch do
  describe ".guard" do
    it "yields the block result for http urls" do
      expect(described_class.guard("http://example.com") { :ok }).to eq(:ok)
    end

    it "yields the block result for https urls" do
      expect(described_class.guard("https://example.com") { :ok }).to eq(:ok)
    end

    it "raises UnsafeUrl for the file scheme" do
      expect { described_class.guard("file:///etc/passwd") { :ok } }
        .to raise_error(SafeFetch::UnsafeUrl)
    end

    it "raises UnsafeUrl for a scheme-less url" do
      expect { described_class.guard("example.com") { :ok } }
        .to raise_error(SafeFetch::UnsafeUrl)
    end

    it "raises UnsafeUrl for a malformed url" do
      expect { described_class.guard("http://[bad") { :ok } }
        .to raise_error(SafeFetch::UnsafeUrl)
    end
  end

  describe ".body" do
    it "fetches the url body through the guard" do
      stub_request(:get, "http://example.com")
        .with(headers: SafeFetch::HEADERS)
        .to_return(body: "<rss/>")

      expect(described_class.body("http://example.com")).to eq("<rss/>")
    end

    it "raises HttpError with the status when the response isn't a 2xx" do
      stub_request(:get, "http://example.com").to_return(status: 404)

      expect { described_class.body("http://example.com") }
        .to raise_error(SafeFetch::HttpError, "HTTP 404") { expect(it.status).to eq(404) }
    end

    it "raises UnsafeUrl without fetching for non-http(s) schemes" do
      expect { described_class.body("file:///etc/passwd") }
        .to raise_error(SafeFetch::UnsafeUrl)
    end
  end

  describe ".limited_body" do
    def fetch(max_bytes: 10)
      described_class.limited_body("http://example.com/a", max_bytes:)
    end

    it "returns the body as binary" do
      stub_request(:get, "http://example.com/a").to_return(body: "small")

      expect(fetch).to eq("small").and have_attributes(encoding: Encoding::BINARY)
    end

    it "says it's Stringer" do
      stub_request(:get, "http://example.com/a")
        .with(headers: { "User-Agent" => SafeFetch::USER_AGENT })
        .to_return(body: "small")

      expect(fetch).to eq("small")
    end

    it "returns nil when the response isn't a 200" do
      stub_request(:get, "http://example.com/a").to_return(status: 404)

      expect(fetch).to be_nil
    end

    it "raises TooLarge when the body passes the limit" do
      stub_request(:get, "http://example.com/a").to_return(body: "x" * 11)

      expect { fetch }.to raise_error(SafeFetch::TooLarge)
    end

    it "follows redirects" do
      stub_request(:get, "http://example.com/a")
        .to_return(status: 301, headers: { location: "http://example.com/b" })
      stub_request(:get, "http://example.com/b").to_return(body: "moved")

      expect(fetch).to eq("moved")
    end
  end
end
