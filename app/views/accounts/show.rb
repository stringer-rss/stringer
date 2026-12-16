# frozen_string_literal: true

class Views::Accounts::Show < Views::Base
  PRIMARY = "button button--primary"

  attr_accessor :user

  def initialize(user:)
    super()
    self.user = user
  end

  def page_title = t("page_titles.account")

  def view_template
    h1 { t("accounts.show.title") }

    preferences_form
    push_notification_toggle
    username_form
    password_form
    render(Components::AppPasswordForm.new(user:))
    delete_account
  end

  private

  def preferences_form
    form_with(model: user, url: account_path) do |form|
      settings_section(t("accounts.show.preferences")) do |s|
        s.body { preference_fields(s, form) }
        s.footer { submit(form, t("accounts.show.save_preferences")) }
      end
    end
  end

  def push_notification_toggle
    return unless PushSubscription.enabled?

    render(Components::PushNotificationToggle.new)
  end

  def preference_fields(section, form)
    section.select_field(form, :stories_order, enum_options(:stories_order))
    section.check_box_field(form, :group_stories)
    section.select_field(form, :theme, enum_options(:theme))
    section.select_field(form, :time_zone, User::TIME_ZONES)
  end

  def username_form
    form_with(model: user, url: account_path) do |form|
      settings_section(t("accounts.show.change_username")) do |s|
        s.body do
          s.note { t("accounts.show.username_note") }
          s.field(form, :username, type: :text_field)
          s.field(form, :password_challenge)
        end
        s.footer { submit(form, t("accounts.show.update_username")) }
      end
    end
  end

  def password_form
    form_with(model: user, url: password_path, scope: :password) do |form|
      settings_section(t("accounts.show.change_password")) do |s|
        s.body { password_fields(s, form) }
        s.footer { submit(form, t("accounts.show.update_password")) }
      end
    end
  end

  def password_fields(section, form)
    section.note { t("accounts.show.password_note") }
    section.field(form, :password_challenge)
    section.field(form, :password, t("accounts.show.new_password"))
    confirm = t("accounts.show.confirm_new_password")
    section.field(form, :password_confirmation, confirm)
  end

  def delete_account
    settings_section(t("accounts.show.delete_account"), danger: true) do |s|
      s.body { s.note { t("accounts.show.delete_account_description") } }
      s.footer do
        a(href: remove_account_path, class: "button button--danger") do
          t("accounts.show.delete_account")
        end
      end
    end
  end

  def settings_section(title, **, &)
    render(Components::SettingsSection.new(title:, **), &)
  end

  def submit(form, text)
    form.submit(text, class: PRIMARY)
  end

  # The enum's values, keyed by their translated labels.
  def enum_options(attribute)
    User.defined_enums[attribute.to_s].transform_keys do |key|
      User.human_attribute_name("#{attribute}.#{key}")
    end
  end
end
