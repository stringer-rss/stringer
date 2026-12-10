# frozen_string_literal: true

class Views::Groups::Index < Views::Base
  attr_accessor :groups

  def initialize(groups:)
    super()
    self.groups = groups
  end

  def page_title = t("page_titles.groups")

  def view_template
    div(class: "action-bar") { render(Components::FeedActionBar.new) }

    div(class: "setup setup--compact") do
      h1 { t("groups.index.title") }
      hr
      p { t("groups.index.description") }
      hr
      add_group_form
      group_list
    end
  end

  private

  def add_group_form
    form_with(url: "/groups", id: "add-group", class: "group-form") do
      group_name_field
      input(
        type: "submit",
        class: "button button--primary group-form__button",
        value: t("groups.index.fields.submit")
      )
    end
  end

  def group_name_field
    render(
      Components::IconField.new(
        input: { name: "group_name", id: "group-name", required: true },
        icon: "fa-folder",
        label_id: "group-name-label",
        label_text: t("groups.index.fields.name")
      )
    )
  end

  def group_list
    if groups.empty?
      p(id: "no-groups") { t("groups.index.none") }
    else
      ul(class: "group-list") do
        groups.each { |group| render(Components::GroupItem.new(group:)) }
      end
    end
  end
end
