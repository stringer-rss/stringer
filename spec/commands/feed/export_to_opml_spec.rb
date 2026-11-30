# frozen_string_literal: true

RSpec.describe Feed::ExportToOpml do
  it "returns OPML XML" do
    feed_one, feed_two = build_pair(:feed)
    result = described_class.call([feed_one, feed_two])

    outlines = Nokogiri.XML(result).xpath("//body//outline")
    expect(outlines.size).to eq(2)
    expect(outlines.first["title"]).to eq(feed_one.name)
    expect(outlines.first["xmlUrl"]).to eq(feed_one.url)
    expect(outlines.last["title"]).to eq(feed_two.name)
    expect(outlines.last["xmlUrl"]).to eq(feed_two.url)
  end

  it "includes each feed's site URL" do
    feed = build(:feed, site_url: "https://example.com/")
    result = described_class.call([feed])

    outline = Nokogiri.XML(result).at_xpath("//body/outline")
    expect(outline["htmlUrl"]).to eq("https://example.com/")
  end

  it "nests feeds inside their group" do
    group = build(:group, name: "Tech")
    feed = build(:feed, group:)
    result = described_class.call([feed])

    folder = Nokogiri.XML(result).at_xpath("//body/outline")
    expect(folder.attributes.keys).to contain_exactly("text", "title")
    expect(folder["title"]).to eq("Tech")
    expect(folder.xpath("./outline/@xmlUrl").map(&:value)).to eq([feed.url])
  end

  it "sorts groups by name and puts ungrouped feeds last" do
    zebra = build(:group, name: "Zebra")
    apple = build(:group, name: "Apple")
    ungrouped = build(:feed)
    feeds = [ungrouped, build(:feed, group: zebra), build(:feed, group: apple)]
    result = described_class.call(feeds)

    titles = Nokogiri.XML(result).xpath("//body/outline/@title").map(&:value)
    expect(titles).to eq(["Apple", "Zebra", ungrouped.name])
  end

  it "keeps groups when read back by the OPML parser" do
    group = build(:group, name: "Tech")
    grouped = build(:feed, group:)
    ungrouped = build(:feed)
    result = described_class.call([grouped, ungrouped])

    expect(OpmlParser.call(result)).to eq(
      "Tech" => [{ name: grouped.name, url: grouped.url }],
      "Ungrouped" => [{ name: ungrouped.name, url: ungrouped.url }]
    )
  end

  it "handles empty feeds" do
    result = described_class.call([])

    outlines = Nokogiri.XML(result).xpath("//body//outline")
    expect(outlines).to be_empty
  end

  it "has a proper title" do
    feed_one, feed_two = build_pair(:feed)
    result = described_class.call([feed_one, feed_two])

    title = Nokogiri.XML(result).xpath("//head//title").first
    expect(title.content).to eq("Feeds from Stringer")
  end
end
