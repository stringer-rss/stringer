# frozen_string_literal: true

class Views::Imports::New < Views::Base
  include Phlex::Rails::Helpers::SubmitTag

  def page_title = t("page_titles.import_feeds")

  def view_template
    nav { render(Components::LoggedInAs.new) }

    div(class: "setup", id: "feed-setup") do
      heading
      import_form
    end
  end

  private

  def heading
    h1 { t("import.title") }
    h2 { t("import.subtitle") }
    hr
    p { t("import.description") }
    hr
  end

  def import_form
    form_with(url: "/feeds/import", id: "import", multipart: true) do
      file_input
      whitespace
      submit_tag(t("import.fields.import"), class: "button button--primary")
      a(href: "/setup/tutorial", id: "skip", class: "button setup__button") do
        t("import.fields.not_now")
      end
    end
  end

  def file_input
    choose_file = t("import.fields.choose_file")
    input(
      id: "opml_file",
      name: "opml_file",
      type: "file",
      title: choose_file,
      aria_label: choose_file,
      required: true
    )
  end
end
