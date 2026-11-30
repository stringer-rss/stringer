# frozen_string_literal: true

# Asks before marking every listed story as read. The mark all button opens it
# with an invoker command (`command="show-modal"`), so it needs no JS of its
# own.
class Components::MarkAllAsReadModal < Components::Base
  ID = "mark-all-modal"
  OPEN_ATTRS = { command: "show-modal", commandfor: ID }.freeze

  DIALOG_ATTRS = {
    id: ID,
    class: "dialog",
    closedby: "any",
    aria_labelledby: "#{ID}-title"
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
    dialog(**DIALOG_ATTRS) { form_with(**FORM_OPTIONS) { modal_contents } }
  end

  private

  def modal_contents
    story_inputs
    div(class: "dialog__header") do
      h5(id: "#{ID}-title", class: "dialog__title") do
        t("partials.action_bar.mark_all_confirm")
      end
    end
    div(class: "dialog__footer") { buttons }
  end

  def story_inputs
    stories.each do |story|
      input(type: "hidden", name: "story_ids[]", value: story.id)
    end
  end

  def buttons
    button(type: "button", class: "button", command: "close", commandfor: ID) do
      t("partials.action_bar.mark_all_cancel")
    end
    button(type: "submit", class: "button button--primary") do
      t("partials.action_bar.mark_all")
    end
  end
end
