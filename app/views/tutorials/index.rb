# frozen_string_literal: true

class Views::Tutorials::Index < Views::Base
  # How long the tutorial-start controller waits before showing the start
  # button, giving the first feeds a chance to fetch.
  START_DELAY_MS = 10_000

  # Hidden until the tutorial-start controller shows it.
  START_BUTTON = {
    href: "/news",
    id: "start",
    style: "display: none",
    class: "button button--primary",
    data: { tutorial_start_target: "start" }
  }.freeze

  attr_accessor :stories

  def initialize(stories:)
    super()
    self.stories = stories
  end

  def page_title = t("page_titles.tutorial")

  def view_template
    instructions

    div(class: "action-bar") { render(Components::TutorialActionBar.new) }

    div(data: stories_data) do
      render(Components::StoryList.new(stories:, title: site_title))
    end
    story_instruction
    setup
  end

  private

  # The notes for the action bar, which sit at the top of the page.
  def instructions
    overlay("mark-all") do
      two_lines("#{t('tutorial.mark_all')} ", t("tutorial.as_read"))
    end
    overlay("refresh") { t("tutorial.refresh") }
    overlay("feeds") { t("tutorial.your_feeds") }
    overlay("add-feed") { t("tutorial.add_feed") }
  end

  # Sits just below the stories, so it moves down when one opens.
  def story_instruction
    overlay("story") do
      two_lines(t("tutorial.your_stories"), t("tutorial.click_to_read"))
    end
  end

  # Each instruction's modifier places it and picks its arrow.
  def overlay(name, &)
    element = "tutorial-overlay__instruction"
    div(class: "tutorial-overlay") do
      p(class: "#{element} #{element}--#{name}", id: "#{name}-instruction", &)
    end
  end

  def two_lines(first, second)
    plain(first)
    br
    plain(second)
  end

  def setup
    div(class: "setup", data: start_data) do
      heading
      hr
      p(id: "cta", data: { tutorial_start_target: "cta" }) do
        t("tutorial.description")
      end
      hr
      div(class: "setup__actions") { start_button }
    end
  end

  def heading
    h1 do
      plain("#{t('tutorial.title')} ")
      span(class: "setup__accent") { t("tutorial.simple") }
      plain(".")
    end
    h2 { t("tutorial.subtitle") }
    render(Components::TutorialGuide.new)
  end

  def start_button
    a(**START_BUTTON) { t("tutorial.start") }
  end

  # The sample stories have nothing to save, so tutorial-stories imitates
  # their forms instead of submitting them. It listens in the capture phase
  # because each story's Turbo Frame stops the submit event from bubbling.
  def stories_data
    {
      controller: "tutorial-stories",
      action: "submit->tutorial-stories#submitted:capture",
      tutorial_stories_star_label_value: t("stories.star"),
      tutorial_stories_unstar_label_value: t("stories.unstar")
    }
  end

  def start_data
    {
      controller: "tutorial-start",
      tutorial_start_delay_value: START_DELAY_MS,
      tutorial_start_ready_value: t("tutorial.ready")
    }
  end
end
