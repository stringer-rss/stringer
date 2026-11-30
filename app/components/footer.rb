# frozen_string_literal: true

class Components::Footer < Components::Base
  LINKS_DATA = {
    controller: "hotkeys",
    action: "keydown@document->hotkeys#handleKeydown"
  }.freeze

  # The ? key clicks the shortcuts button, through the hotkeys controller above.
  SHORTCUTS_DATA = { hotkeys_target: "click", hotkey: "?" }.freeze

  def view_template
    div(class: "layout__container footer") do
      links
      back_to_work
    end
  end

  private

  def links
    ul(class: "footer__links", data: LINKS_DATA) do
      user_links if current_user
      li { a(href: "https://github.com/stringer-rss/stringer") { support } }
    end
  end

  def user_links
    link_item("/logout", t("layout.logout"))
    link_item("/feeds/import", t("layout.import"))
    link_item("/export", t("layout.export"))
    shortcuts_link
    link_item(account_path, t("layout.account"))
    link_item(settings_path, t("layout.admin_settings")) if current_user.admin?
  end

  def link_item(href, text)
    li { a(href:) { text } }
    separator
  end

  def shortcuts_link
    li do
      button(
        type: "button",
        **Components::Shortcuts::OPEN_ATTRS,
        data: SHORTCUTS_DATA,
        aria_label: "shortcuts"
      ) { i(aria_hidden: "true", class: "fa fa-keyboard-o") }
    end
    separator
  end

  def separator
    li(class: "footer__separator") { "·" }
  end

  def support
    t("layout.support")
  end

  def back_to_work
    p(class: "footer__back-to-work") do
      b { t("layout.hey") }
      plain(" #{t('layout.back_to_work')}")
    end
  end
end
