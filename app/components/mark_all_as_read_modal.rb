# frozen_string_literal: true

# Asks before marking every listed story as read. The mark all button opens it
# through Bootstrap (`data-bs-toggle="modal"`), so it needs no JS of its own.
class Components::MarkAllAsReadModal < Components::Base
  ID = "mark-all-modal"
  TOGGLE_DATA = { bs_toggle: "modal", bs_target: "##{ID}" }.freeze

  MODAL_ATTRS = {
    id: ID,
    class: "modal fade",
    tabindex: "-1",
    aria_labelledby: "#{ID}-title",
    aria_hidden: "true"
  }.freeze

  FORM_OPTIONS = {
    url: "/stories/mark_all_as_read",
    id: "mark-all-as-read"
  }.freeze

  attr_accessor :stories

  def initialize(stories:)
    super()
    self.stories = stories
  end

  def view_template
    div(**MODAL_ATTRS) do
      div(class: "modal-dialog") do
        div(class: "modal-content") do
          form_with(**FORM_OPTIONS) { modal_contents }
        end
      end
    end
  end

  private

  def modal_contents
    story_inputs
    div(class: "modal-header") do
      h5(class: "modal-title", id: "#{ID}-title") do
        t("partials.action_bar.mark_all_confirm")
      end
    end
    div(class: "modal-footer") { buttons }
  end

  def story_inputs
    stories.each do |story|
      input(type: "hidden", name: "story_ids[]", value: story.id)
    end
  end

  def buttons
    button(type: "button", class: "btn", data: { bs_dismiss: "modal" }) do
      t("partials.action_bar.mark_all_cancel")
    end
    button(type: "submit", class: "btn btn-primary") do
      t("partials.action_bar.mark_all")
    end
  end
end
