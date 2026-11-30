# frozen_string_literal: true

# The user's stored site icons, as base64 data. Feeds without an icon send
# favicon_id 0, which has no entry here, as in Miniflux; apps like Read You
# then look the icon up themselves.
module FeverAPI::ReadFavicons
  class << self
    def call(authorization:, **params)
      return {} unless params.key?(:favicons)

      icons = authorization.scope(FeedIconRepository.with_images)
      { favicons: icons.map { |icon| favicon(icon) } }
    end

    private

    def favicon(icon)
      data = Base64.strict_encode64(icon.data)
      { id: icon.id, data: "#{icon.content_type};base64,#{data}" }
    end
  end
end
