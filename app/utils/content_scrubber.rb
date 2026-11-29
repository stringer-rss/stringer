# frozen_string_literal: true

# Loofah's :prune scrubber, except it keeps YouTube video embeds. An iframe
# survives only when its src is an https YouTube embed URL, and it keeps only
# its size and title; the rest of its attributes are set here.
class ContentScrubber < Loofah::Scrubbers::Prune
  VIDEO_HOSTS = [
    "www.youtube.com",
    "youtube.com",
    "www.youtube-nocookie.com",
    "youtube-nocookie.com"
  ].freeze

  KEPT_ATTRIBUTES = ["src", "width", "height", "title"].freeze

  # YouTube's player won't load without a referrer, and needs scripts and its
  # own origin to play.
  SET_ATTRIBUTES = {
    "allowfullscreen" => "",
    "loading" => "lazy",
    "referrerpolicy" => "strict-origin-when-cross-origin",
    "sandbox" =>
      "allow-scripts allow-same-origin allow-presentation allow-popups"
  }.freeze

  def scrub(node)
    return super unless node.element? && node.name == "iframe"

    video_embed?(node["src"]) ? clean_iframe(node) : node.remove
    STOP
  end

  private

  def video_embed?(src)
    uri = URI.parse(src.to_s.strip)
    uri.scheme == "https" &&
      VIDEO_HOSTS.include?(uri.host) &&
      uri.path.start_with?("/embed/")
  rescue URI::InvalidURIError
    false
  end

  def clean_iframe(node)
    node.children.remove
    node.attribute_nodes.each do |attribute|
      attribute.remove if KEPT_ATTRIBUTES.exclude?(attribute.name)
    end
    SET_ATTRIBUTES.each { |name, value| node[name] = value }
  end
end
