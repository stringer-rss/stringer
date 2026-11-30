# frozen_string_literal: true

# One box on the account page, drawn like a story: a header with the title,
# then the fields and a footer for the buttons.
#
#   render(Components::SettingsSection.new(title: "Password")) do |section|
#     section.body { ... }
#     section.footer { ... }
#   end
class Components::SettingsSection < Components::Base
  attr_accessor :title, :danger

  def initialize(title:, danger: false)
    super()
    self.title = title
    self.danger = danger
  end

  def view_template
    fieldset(class: classes) do
      legend(class: "settings-section__header") { title }
      yield(self)
    end
  end

  def body(&) = div(class: "settings-section__body", &)

  def footer(&) = div(class: "settings-section__footer", &)

  def note(&) = p(class: "settings-section__note", &)

  # A label above a required text or password input.
  def field(form, field, label = nil, type: :password_field)
    div(class: "settings-section__field") do
      form.label(field, label, class: "settings-section__label")
      form.public_send(
        type, field, class: "settings-section__input", required: true
      )
    end
  end

  def select_field(form, field, options)
    div(class: "settings-section__field") do
      form.label(field, class: "settings-section__label")
      form.select(field, options, {}, class: "settings-section__select")
    end
  end

  def check_box_field(form, field)
    div(class: "settings-section__check") do
      form.check_box(field, class: "settings-section__checkbox")
      form.label(field)
    end
  end

  private

  def classes
    ["settings-section", ("settings-section--danger" if danger)]
  end
end
