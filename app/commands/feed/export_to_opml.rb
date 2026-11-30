# frozen_string_literal: true

module Feed::ExportToOpml
  class << self
    def call(feeds)
      builder =
        Nokogiri::XML::Builder.new do |xml|
          xml.opml(version: "1.0") do
            xml.head { xml.title("Feeds from Stringer") }
            xml.body { body(xml, feeds) }
          end
        end

      builder.to_xml
    end

    private

    def body(xml, feeds)
      grouped, ungrouped = feeds.partition(&:group)

      groups = grouped.group_by(&:group).sort_by { |group, _| group.name }
      groups.each { |group, members| group_outline(xml, group, members) }

      ungrouped.each { |feed| feed_outline(xml, feed) }
    end

    def group_outline(xml, group, feeds)
      xml.outline(text: group.name, title: group.name) do
        feeds.each { |feed| feed_outline(xml, feed) }
      end
    end

    def feed_outline(xml, feed)
      xml.outline(
        text: feed.name,
        title: feed.name,
        type: "rss",
        xmlUrl: feed.url,
        htmlUrl: feed.site_url
      )
    end
  end
end
