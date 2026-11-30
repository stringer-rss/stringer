# frozen_string_literal: true

class AppPasswordsController < ApplicationController
  def update
    authorization.skip

    if save_app_password
      redirect_to(account_path, flash: { success: t(".success") })
    else
      errors = current_user.error_messages.presence || t(".blank")
      flash.now[:error] = t(".failure", errors:)
      render(Views::Accounts::Show.new(user: current_user))
    end
  end

  def destroy
    authorization.skip

    current_user.update!(app_password: nil)

    redirect_to(account_path, flash: { success: t(".success") })
  end

  private

  # A blank app password would silently do nothing, so treat it as an error.
  def save_app_password
    return false if app_password_params[:app_password].blank?

    current_user.update(app_password_params)
  end

  # A blank challenge still runs the check, so it can't be skipped by
  # leaving the field out.
  def app_password_params
    params
      .expect(app_password: [
                :password_challenge,
                :app_password,
                :app_password_confirmation
              ])
      .with_defaults(password_challenge: "")
  end
end
