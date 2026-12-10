# frozen_string_literal: true

# One group on the groups page: a form to rename it, a link to read its
# stories and a button to delete it.
class Components::GroupItem < Components::Base
  include Phlex::Rails::Helpers::ButtonTo

  attr_accessor :group

  def initialize(group:)
    super()
    self.group = group
  end

  def view_template
    li(class: "group", id: "group-#{group.id}") do
      rename_form
      read_link
      delete_button
    end
  end

  private

  def rename_form
    form_with(url: "/groups/#{group.id}", method: :put, class: "group__form") do
      name_input
      rename_button
    end
  end

  def name_input
    input(
      type: "text",
      name: "group_name",
      value: group.name,
      required: true,
      class: "group__name",
      aria_label: t("partials.group.name")
    )
  end

  def rename_button
    title = t("partials.group.rename")
    button(type: "submit", class: "group__rename", title:, aria_label: title) do
      i(class: "fa fa-check")
    end
  end

  def read_link
    title = t("partials.group.read")
    href = "/groups/#{group.id}"
    a(href:, class: "group__read", title:, aria_label: title) do
      i(class: "fa fa-eye")
    end
  end

  def delete_button
    title = t("partials.group.delete")
    options = { method: :delete, class: "group__delete", title: }
    button_to("/groups/#{group.id}", **options, aria: { label: title }) do
      i(class: "fa fa-times")
    end
  end
end
