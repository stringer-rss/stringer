# frozen_string_literal: true

class Views::Layouts::Application < Components::Base
  include Phlex::Rails::Helpers::CSRFMetaTags
  include Phlex::Rails::Helpers::JavascriptIncludeTag
  include Phlex::Rails::Helpers::StylesheetLinkTag

  attr_accessor :document_title

  def initialize(document_title:)
    super()
    self.document_title = document_title
  end

  def view_template(&)
    doctype

    html(lang: I18n.locale, data: { theme: }) do
      head { head_tags }
      body(class: "layout") { page_body(&) }
    end
  end

  private

  # A chosen light or dark theme, which colors.css applies. Without one, the
  # page follows the device's setting.
  def theme
    return unless current_user
    return if current_user.theme_system?

    current_user.theme
  end

  def page_body(&)
    div(id: "frame", class: "layout__frame") { frame(&) }
    div(id: "footer") { render(Components::Footer.new) }
  end

  def head_tags
    title { document_title }
    csrf_meta_tags
    service_worker_tag
    meta(charset: "utf-8")
    meta(name: "viewport", content: "width=device-width, initial-scale=1")
    app_icon_tags
    stylesheet_link_tag("application")
    javascript_include_tag("application")
  end

  def service_worker_tag
    return unless Rails.configuration.x.service_worker

    if current_user
      path = pwa_service_worker_path(format: :js)
      meta(name: "service-worker", content: path)
    end
    push_sync_tag
  end

  # Tells app/javascript/pwa/push_sync.ts who's logged in, so it can let the
  # server know when that changes on this browser.
  def push_sync_tag
    return unless PushSubscription.enabled?

    user = current_user ? current_user.id : ""
    meta(
      name: "push-sync",
      content: sync_push_subscription_path,
      data: { user: }
    )
  end

  def app_icon_tags
    link(rel: "shortcut icon", href: "/img/favicon.png")
    link(
      rel: "apple-touch-icon-precomposed",
      href: "/img/apple-touch-icon-precomposed.png"
    )
    link(rel: "manifest", href: pwa_manifest_path)
    meta(name: "mobile-web-app-capable", content: "yes")
    meta(name: "apple-mobile-web-app-capable", content: "yes")
  end

  def frame(&)
    render(Components::Flash.new)
    render(Components::Shortcuts.new) if current_user
    div(class: "layout__container", &)
  end
end
