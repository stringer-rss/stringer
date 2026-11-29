# frozen_string_literal: true

# The contents of a story, wrapped in a Turbo Frame. The refresh button
# submits inside the frame, and the refresh action responds with this
# component so Turbo swaps in the updated story.
class Components::StoryFrame < Components::Base
  include Phlex::Rails::Helpers::Sanitize

  register_element :turbo_frame

  # Browsers send middle clicks as auxclick, which opens the story in a tab.
  PREVIEW_ACTIONS = [
    "click->story#previewClicked",
    "auxclick->story#previewClicked"
  ].join(" ").freeze

  attr_accessor :story

  def initialize(story:)
    super()
    self.story = story
  end

  def view_template
    turbo_frame(id: "story_#{story.id}") do
      preview
      render(Components::StoryMarkRead.new(story:))
      div(class: "story-body-container") do
        story_body
        render(Components::StoryActions.new(story:))
      end
    end
  end

  private

  def preview
    data = { action: PREVIEW_ACTIONS }
    div(class: "story-preview", data:) do
      div(class: "story-preview-source") do
        render(Components::StoryStar.new(story:, placement: :preview))
        p(class: "blog-title") { story.source }
      end
      div(class: "story-preview-details") { details }
    end
  end

  def details
    p(class: "story-details") do
      span(class: "story-title") { story.headline }
      whitespace
      span(class: "story-lead") { "— #{story.lead}" }
    end
  end

  def story_body
    div(class: "story-body") do
      h1 do
        a(href: story.permalink) { stored_html(story.title) }
        enclosure_link
      end
      div(class: "story-content") { stored_html(story.body) }
    end
  end

  def enclosure_link
    return unless story.enclosure_url

    a(class: "story-enclosure", target: "_blank", href: story.enclosure_url) do
      i(class: "fa fa-download")
    end
  end

  # Titles and bodies are cleaned by ContentSanitizer when stored. Rendering
  # cleans them again with the same scrubber, so feed markup like tables,
  # figures, video and YouTube embeds survives. Returns safe HTML, which Phlex
  # outputs as is when it is a block's content.
  def stored_html(html)
    sanitize(html, scrubber: ContentScrubber.new)
  end
end
