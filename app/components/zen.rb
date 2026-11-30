# frozen_string_literal: true

# Shown on the stories page when there's nothing left to read.
class Components::Zen < Components::Base
  def view_template
    div(id: "zen", class: "zen") do
      span(class: "zen__zero") { "– 0 –" }
      p { t("partials.zen.rss_zero") }
      p { small { go_make_something } }
      p(class: "zen__view-all") do
        a(href: "/archive") { t("partials.zen.archive") }
      end
    end
  end

  private

  def go_make_something
    plain("#{t('partials.zen.gtfo')} ")
    span(class: "zen__gtfo") { t("partials.zen.go_make") }
    plain(".")
  end
end
