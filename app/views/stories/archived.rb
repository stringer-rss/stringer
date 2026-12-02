# frozen_string_literal: true

class Views::Stories::Archived < Views::Base
  attr_accessor :stories, :query

  def initialize(stories:, query: nil)
    super()
    self.stories = stories
    self.query = query
  end

  def page_title = t("page_titles.archived_stories")

  def view_template
    div(class: "action-bar") { render(Components::FeedActionBar.new) }
    render(Components::StorySearch.new(path: "/archive", query:))

    if stories.empty?
      div(id: "sorry") { p { sorry_message } }
    else
      render(Components::StoryList.new(stories:, title: site_title))
      render(Components::Pagination.new(stories:, scope: "archive", query:))
    end
  end

  private

  def sorry_message
    query ? t("stories.search.no_results") : t("archive.sorry")
  end
end
