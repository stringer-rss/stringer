# frozen_string_literal: true

# Finds and saves a feed's site icon: the icon the site's home page links to,
# or else /favicon.ico. Only small images in a few formats are kept, judged
# by their first bytes rather than the server's word. SVG is left out because
# Stringer serves icons from its own domain, where an SVG could run scripts.
module Feed::FetchIcon
  extend UrlHelpers

  MAX_ICON_BYTES = 100.kilobytes
  MAX_PAGE_BYTES = 1.megabyte
  # The image types allowed, by the bytes each file starts with.
  SIGNATURES = {
    "image/png" => /\A\x89PNG\r\n\x1A\n/n,
    "image/vnd.microsoft.icon" => /\A\x00\x00\x01\x00/n,
    "image/gif" => /\AGIF8[79]a/n,
    "image/jpeg" => /\A\xFF\xD8\xFF/n,
    "image/webp" => /\ARIFF.{4}WEBP/mn
  }.freeze

  Icon = Data.define(:content_type, :data)

  class << self
    def call(feed)
      icon = candidate_urls(feed).lazy.filter_map { |url| download(url) }.first
      FeedIconRepository.save(feed, icon)
    end

    private

    def candidate_urls(feed)
      [linked_icon_url(feed.site_url), favicon_url(feed.site_url)].compact.uniq
    end

    def linked_icon_url(site_url)
      page = SafeFetch.limited_body(site_url, max_bytes: MAX_PAGE_BYTES)
      return unless page

      link = icon_link(page)
      safe_normalize_url(link["href"], site_url) if link
    rescue StandardError
      nil
    end

    # Matches rel="icon" and rel="shortcut icon", but not apple-touch-icon.
    def icon_link(page)
      Nokogiri::HTML(page).css("link[rel][href]").find do |node|
        node["rel"].downcase.split.include?("icon")
      end
    end

    def favicon_url(site_url)
      safe_normalize_url("/favicon.ico", site_url)
    end

    def download(url)
      data = SafeFetch.limited_body(url, max_bytes: MAX_ICON_BYTES)
      return if data.blank?

      content_type = content_type_of(data)
      Icon.new(content_type:, data:) if content_type
    rescue StandardError
      nil
    end

    def content_type_of(data)
      SIGNATURES.find { |_type, start| start.match?(data) }&.first
    end
  end
end
