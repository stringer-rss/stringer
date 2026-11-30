# frozen_string_literal: true

class Components::SetupField < Components::Base
  attr_accessor :form, :field, :label, :type

  def initialize(form:, field:, label:, type: :text)
    super()
    self.form = form
    self.field = field
    self.label = label
    self.type = type
  end

  def view_template
    div(class: "field") do
      if type == :password
        form.password_field(field, class: "field__input", required: true)
        i(class: "fa fa-lock field__icon")
      else
        form.text_field(field, class: "field__input", required: true)
      end
      form.label(field, label, class: "field__label")
    end
  end
end
