# frozen_string_literal: true

# A search box that filters a story list by title. It submits `query` to `path`
# as a plain GET, and links back to `path` to clear the search.
class Components::StorySearch < Components::Base
  attr_accessor :path, :query

  def initialize(path:, query:)
    super()
    self.path = path
    self.query = query
  end

  def view_template
    form(action: path, method: "get", role: "search", class: "story-search") do
      render(Components::IconField.new(**field_options))
      clear_link if query
    end
  end

  private

  def field_options
    {
      input: { name: "query", id: "story-search", value: query },
      icon: "fa-search",
      label_id: "story-search-label",
      label_text: t("stories.search.label")
    }
  end

  def clear_link
    a(href: path, class: "story-search__clear") { t("stories.search.clear") }
  end
end
