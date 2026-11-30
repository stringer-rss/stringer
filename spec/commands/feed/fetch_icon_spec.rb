# frozen_string_literal: true

RSpec.describe Feed::FetchIcon do
  def png = "\x89PNG\r\n\x1A\nimage".b
  def ico = "\x00\x00\x01\x00image".b
  def home_url = "https://example.com/blog/"

  # Stubs the site's home page (unless nil) and icon paths, then looks up
  # the icon.
  def fetch_icon(home: page("<html></html>"), icons: {})
    stub_request(:get, home_url).to_return(**home) if home
    icons.each do |path, body|
      stub_request(:get, "https://example.com#{path}").to_return(**body)
    end
    feed = create(:feed, site_url: home_url)
    described_class.call(feed)
    feed.reload.icon
  end

  def found(body) = { body: }
  def missing = { status: 404, body: "<html>Not found</html>" }
  def page(html) = { body: html }

  it "saves the icon the home page links to" do
    home = page(%(<link rel="icon" href="/static/icon.png">))

    icon = fetch_icon(home:, icons: { "/static/icon.png" => found(png) })

    expect(icon).to have_attributes(content_type: "image/png", data: png)
  end

  it "accepts a shortcut icon link in any case" do
    home = page(%(<link rel="Shortcut Icon" href="/static/icon.png">))

    icon = fetch_icon(home:, icons: { "/static/icon.png" => found(png) })

    expect(icon.data).to eq(png)
  end

  it "falls back to /favicon.ico" do
    icon = fetch_icon(icons: { "/favicon.ico" => found(ico) })

    expect(icon.content_type).to eq("image/vnd.microsoft.icon")
  end

  it "falls back to /favicon.ico when the linked icon is SVG" do
    home = page(%(<link rel="icon" href="/icon.svg">))
    svg = found(%(<svg xmlns="http://www.w3.org/2000/svg"/>))
    icons = { "/icon.svg" => svg, "/favicon.ico" => found(ico) }

    icon = fetch_icon(home:, icons:)

    expect(icon.data).to eq(ico)
  end

  it "falls back to /favicon.ico when the home page is missing" do
    icon = fetch_icon(home: missing, icons: { "/favicon.ico" => found(ico) })

    expect(icon.data).to eq(ico)
  end

  it "falls back to /favicon.ico when the home page can't be fetched" do
    stub_request(:get, home_url).to_raise(SocketError)

    icon = fetch_icon(home: nil, icons: { "/favicon.ico" => found(ico) })

    expect(icon.data).to eq(ico)
  end

  it "records a failed lookup when there's no usable icon" do
    icon = fetch_icon(icons: { "/favicon.ico" => missing })

    expect(icon).to have_attributes(data: nil, content_type: nil)
  end

  it "skips icons over the size limit" do
    big = found(ico + ("x" * described_class::MAX_ICON_BYTES))

    icon = fetch_icon(icons: { "/favicon.ico" => big })

    expect(icon.data).to be_nil
  end

  it "skips empty icons" do
    icon = fetch_icon(icons: { "/favicon.ico" => found("") })

    expect(icon.data).to be_nil
  end
end
