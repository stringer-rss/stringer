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

    stories_feed_form
    appearance_form
    username_form
    password_form
    render(Components::AppPasswordForm.new(user:))
    delete_account
  end

  private

  def stories_feed_form
    form_with(model: user, url: account_path) do |form|
      fieldset do
        legend { t("accounts.show.stories_feed_settings") }
        spaced { form.label(:stories_order) }
        spaced { form.select(:stories_order, enum_options(:stories_order)) }
        spaced { form.label(:group_stories) }
        spaced { form.check_box(:group_stories) }
      end
      form.submit("Update", class: PRIMARY)
    end
  end

  def appearance_form
    form_with(model: user, url: account_path) do |form|
      fieldset do
        legend { t("accounts.show.appearance") }
        spaced { form.label(:theme) }
        spaced { form.select(:theme, enum_options(:theme)) }
      end
      form.submit(t("accounts.show.update_appearance"), class: PRIMARY)
    end
  end

  def username_form
    form_with(model: user, url: account_path) do |form|
      fieldset do
        legend { t("accounts.show.change_username") }
        api_key_warning
        spaced { form.label(:username) }
        spaced { form.text_field(:username, required: true) }
        password_field(form, :password_challenge, "Existing password")
      end
      form.submit("Update username", class: PRIMARY)
    end
  end

  def api_key_warning
    div(class: "alert alert--danger") do
      p { raw(t("accounts.show.warning_html")) }
    end
  end

  def password_form
    form_with(model: user, url: password_path, scope: :password) do |form|
      fieldset do
        legend { t("accounts.show.change_password") }
        password_field(form, :password_challenge, "Existing password")
        password_field(form, :password, "New password")
        password_field(form, :password_confirmation)
      end
      form.submit("Update password", class: PRIMARY)
    end
  end

  def delete_account
    fieldset do
      legend { t("accounts.show.delete_account") }
      p { t("accounts.show.delete_account_description") }
      a(href: remove_account_path, class: "button button--danger") do
        t("accounts.show.delete_account")
      end
    end
  end

  def password_field(form, field, label = nil)
    spaced { form.label(field, label) }
    spaced { form.password_field(field, required: true) }
  end

  def spaced
    yield
    whitespace
  end

  # The enum's values, keyed by their translated labels.
  def enum_options(attribute)
    User.defined_enums[attribute.to_s].transform_keys do |key|
      User.human_attribute_name("#{attribute}.#{key}")
    end
  end
end
