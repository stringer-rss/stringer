# frozen_string_literal: true

# Previous/next links for a paginated story list. `scope` is the locale scope
# holding the `previous`, `of` and `next` labels. `query` is the title search,
# kept in the page links.
class Components::Pagination < Components::Base
  HOTKEYS = {
    controller: "hotkeys",
    action: "keydown@document->hotkeys#handleKeydown"
  }.freeze

  attr_accessor :stories, :scope, :query

  def initialize(stories:, scope:, query: nil)
    super()
    self.stories = stories
    self.scope = scope
    self.query = query
  end

  def view_template
    div(id: "pagination", class: "pagination", data: HOTKEYS) do
      previous_link
      page_count
      next_link
    end
  end

  private

  def previous_link
    return unless stories.previous_page

    page_link("prev_page", stories.previous_page, "ArrowLeft", :previous)
    whitespace
  end

  def page_count
    return if stories.total_pages <= 1

    of = t(:of, scope:)
    plain("#{stories.current_page} #{of} #{stories.total_pages}")
    whitespace
  end

  def next_link
    return unless stories.next_page

    page_link("next_page", stories.next_page, "ArrowRight", :next)
  end

  def page_link(id, page, hotkey, label_key)
    a(
      id:,
      href: "?#{{ page:, query: }.compact.to_query}",
      data: { hotkeys_target: "click", hotkey: }
    ) { t(label_key, scope:) }
  end
end
