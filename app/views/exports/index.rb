# frozen_string_literal: true

class Views::Exports::Index < Views::Base
  def page_title = t("page_titles.export")

  def view_template
    h1 { t("exports.index.title") }

    feeds
    starred
  end

  private

  def feeds
    fieldset do
      legend { t("exports.index.feeds") }
      p { t("exports.index.feeds_description") }
      download("/feeds/export", t("exports.index.download_feeds"))
    end
  end

  def starred
    fieldset do
      legend { t("exports.index.starred") }
      p { t("exports.index.starred_description") }
      download("/starred/export", t("exports.index.download_starred"))
    end
  end

  def download(href, text)
    a(href:, class: "button button--primary") { text }
  end
end
