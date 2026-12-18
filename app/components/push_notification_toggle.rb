# frozen_string_literal: true

# Turns push notifications on or off for the current browser. The behavior
# lives in app/javascript/controllers/push_notifications_controller.ts.
class Components::PushNotificationToggle < Components::Base
  def view_template
    div(class: "field", data:) do
      label do
        input(type: "checkbox", disabled: true, data: checkbox_data)
        whitespace
        plain(t("accounts.show.push_notifications.label"))
      end

      message(:unsupported)
      message(:blocked)
    end
  end

  private

  def data
    {
      controller: "push-notifications",
      push_notifications_public_key_value:
        Rails.configuration.x.web_push.public_key,
      push_notifications_url_value: push_subscription_path,
      push_notifications_sync_url_value: sync_push_subscription_path
    }
  end

  def checkbox_data
    {
      push_notifications_target: "checkbox",
      action: "change->push-notifications#toggle"
    }
  end

  def message(target)
    p(hidden: true, data: { push_notifications_target: target }) do
      t(target, scope: "accounts.show.push_notifications")
    end
  end
end
