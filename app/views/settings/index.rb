# frozen_string_literal: true

class Views::Settings::Index < Views::Base
  attr_accessor :setting

  def initialize(setting:)
    super()
    self.setting = setting
  end

  def page_title = t("page_titles.settings")

  def view_template
    h1 { t("settings.index.heading") }

    signup_form
  end

  private

  def signup_form
    url = setting_path(setting)
    form_with(model: setting, scope: :setting, url:) do |form|
      title = t("settings.index.signup.title")
      render(Components::SettingsSection.new(title:)) do |section|
        signup_fields(section, form)
      end
    end
  end

  # Each state offers to switch to the other.
  def signup_fields(section, form)
    if Setting::UserSignup.enabled?
      disable_signups(section, form)
    else
      enable_signups(section, form)
    end
  end

  def disable_signups(section, form)
    section.body { section.note { t("settings.index.signup.enabled") } }
    section.footer do
      form.hidden_field(:enabled, value: false)
      submit(form, t("settings.index.signup.disable"))
    end
  end

  def enable_signups(section, form)
    section.body { section.note { t("settings.index.signup.disabled") } }
    section.footer do
      form.hidden_field(:enabled, value: true)
      submit(form, t("settings.index.signup.enable"))
    end
  end

  def submit(form, text)
    form.submit(text, class: "button button--primary")
  end
end
