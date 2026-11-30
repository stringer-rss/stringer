# frozen_string_literal: true

# The account page's section for the separate password that Google Reader API
# apps log in with, plus a button to turn it off once it's set.
class Components::AppPasswordForm < Components::Base
  TURN_OFF_FORM = "app-password-turn-off"

  attr_accessor :user

  def initialize(user:)
    super()
    self.user = user
  end

  def view_template
    form_with(**form_options) do |form|
      render(Components::SettingsSection.new(title:)) do |section|
        section.body { fields(section, form) }
        section.footer do
          turn_off_button
          submit_button(form)
        end
      end
    end
    turn_off_form
  end

  private

  def title = t("accounts.show.app_password.title")

  def fields(section, form)
    section.note { t("accounts.show.app_password.description") }
    section.note { t("accounts.show.app_password.server_url", url: server_url) }
    section.field(form, :password_challenge, "Existing password")
    section.field(form, :app_password)
    section.field(form, :app_password_confirmation)
  end

  def submit_button(form)
    text = t("accounts.show.app_password.submit")
    form.submit(text, class: "button button--primary")
  end

  # Its own scope, so its fields don't share ids with the other forms on the
  # account page.
  def form_options
    { model: user, url: app_password_path, method: :put, scope: :app_password }
  end

  # The saved value, so a failed update doesn't show the button early.
  def app_password_set?
    user.attribute_in_database(:app_password_digest).present?
  end

  # Sits in the footer next to "Set app password", but submits the separate
  # form below, since forms can't nest.
  def turn_off_button
    return unless app_password_set?

    button(
      type: "submit",
      form: TURN_OFF_FORM,
      class: "button button--danger-outline"
    ) { t("accounts.show.app_password.turn_off") }
  end

  def turn_off_form
    return unless app_password_set?

    form_with(url: app_password_path, method: :delete, id: TURN_OFF_FORM) do
      nil
    end
  end

  # The base URL apps add their own paths to.
  def server_url
    google_reader_client_login_url.delete_suffix("/accounts/ClientLogin")
  end
end
