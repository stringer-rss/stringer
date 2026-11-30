# frozen_string_literal: true

# The keyboard shortcuts dialog, opened from the footer.
class Components::Shortcuts < Components::Base
  ID = "shortcuts"
  OPEN_ATTRS = { command: "show-modal", commandfor: ID }.freeze

  DIALOG_ATTRS = {
    id: ID,
    class: "dialog",
    closedby: "any",
    aria_labelledby: "#{ID}-title"
  }.freeze

  def view_template
    dialog(**DIALOG_ATTRS) do
      modal_header
      div(class: "dialog__body") { ul(class: "shortcuts") { keys } }
    end
  end

  private

  def modal_header
    div(class: "dialog__header") do
      h4(id: "#{ID}-title", class: "dialog__title") do
        t("partials.shortcuts.title")
      end
      close_button
    end
  end

  def close_button
    button(
      type: "button",
      class: "dialog__close",
      command: "close",
      commandfor: ID,
      aria_label: "Close"
    ) { i(class: "fa fa-times", aria_hidden: "true") }
  end

  def keys
    story_keys
    li(class: "shortcuts__gap")
    action_keys
    li(class: "shortcuts__gap")
    shortcut(["←"], t("partials.shortcuts.keys.left"))
    shortcut(["→"], t("partials.shortcuts.keys.right"))
  end

  def story_keys
    shortcut(["j", "k"], t("partials.shortcuts.keys.jk"), "/")
    shortcut(["n", "p"], t("partials.shortcuts.keys.np"), "/")
    shortcut(["o", "enter"], t("partials.shortcuts.keys.oenter"), or_text)
    shortcut(["m"], t("partials.shortcuts.keys.m"))
    shortcut(["s"], t("partials.shortcuts.keys.s"))
    shortcut(["b", "v"], t("partials.shortcuts.keys.bv"), or_text)
  end

  def action_keys
    shortcut(["a"], t("partials.shortcuts.keys.a"))
    shortcut(["shift", "a"], t("partials.shortcuts.keys.shifta"), "+")
    shortcut(["f"], t("partials.shortcuts.keys.f"))
    shortcut(["r"], t("partials.shortcuts.keys.r"))
  end

  # Renders e.g. `<kbd>o</kbd> or <kbd>enter</kbd>: open/close`.
  def shortcut(keys, description, separator = nil)
    li(class: "shortcuts__item") do
      keys.each_with_index do |key, index|
        plain(separator) if index.positive?
        kbd { key }
      end
      plain(": #{description}")
    end
  end

  def or_text
    " #{t('partials.shortcuts.keys.or')} "
  end
end
