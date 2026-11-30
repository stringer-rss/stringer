# frozen_string_literal: true

class Views::Debug::Heroku < Views::Base
  SCHEDULER_TASK = <<~TEXT
    Task: rake fetch_feeds
    Dyno Size: 1X
    Frequency: Hourly
  TEXT

  def page_title = t("page_titles.heroku_setup")

  def view_template
    instructions
    start_button
  end

  private

  def instructions
    div(class: "setup", id: "heroku-setup") do
      h1 { t("tutorial.heroku_one_more_thing") }
      p { t("tutorial.heroku_hourly_task") }
      p { "#{t('tutorial.heroku_scheduler')}:" }
      pre { SCHEDULER_TASK }
    end
  end

  def start_button
    div(class: "setup__actions") do
      a(href: "/", id: "start", class: "button button--primary") do
        t("tutorial.ready")
      end
    end
  end
end
