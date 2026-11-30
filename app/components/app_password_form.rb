# frozen_string_literal: true

# The account page's section for the separate password that Google Reader API
# apps log in with, plus a button to turn it off once it's set.
class Components::AppPasswordForm < Components::Base
  attr_accessor :user

  def initialize(user:)
    super()
    self.user = user
  end

  def view_template
    form_with(**form_options) do |form|
      fieldset do
        intro
        password_field(form, :password_challenge, "Existing password")
        password_field(form, :app_password)
        password_field(form, :app_password_confirmation)
      end
      submit_button(form)
    end
    turn_off_button
  end

  private

  def submit_button(form)
    text = t("accounts.show.app_password.submit")
    form.submit(text, class: "button button--primary")
  end

  # Its own scope, so its fields don't share ids with the other forms on the
  # account page.
  def form_options
    { model: user, url: app_password_path, method: :put, scope: :app_password }
  end

  def intro
    legend { t("accounts.show.app_password.title") }
    p { t("accounts.show.app_password.description") }
    p { t("accounts.show.app_password.server_url", url: server_url) }
  end

  def turn_off_button
    # The saved value, so a failed update doesn't show the button early.
    return unless user.attribute_in_database(:app_password_digest)

    form_with(url: app_password_path, method: :delete) do |form|
      form.submit(
        t("accounts.show.app_password.turn_off"),
        class: "button button--danger"
      )
    end
  end

  # The base URL apps add their own paths to.
  def server_url
    google_reader_client_login_url.delete_suffix("/accounts/ClientLogin")
  end

  def password_field(form, field, label = nil)
    form.label(field, label)
    whitespace
    form.password_field(field, required: true)
    whitespace
  end
end
