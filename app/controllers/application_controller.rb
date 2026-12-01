# frozen_string_literal: true

class ApplicationController < ActionController::Base
  layout false

  around_action :use_locale
  before_action :complete_setup
  before_action :authenticate_user
  around_action :use_time_zone
  after_action -> { authorization.verify }

  private

  # The language chosen with LOCALE; see LocaleSetting.
  def use_locale(&)
    I18n.with_locale(Rails.configuration.x.locale, &)
  end

  def use_time_zone(&)
    Time.use_zone(current_user&.time_zone || Time.zone_default, &)
  end

  def authorization
    @authorization ||= Authorization.new(current_user)
  end

  def complete_setup
    redirect_to("/setup/password") unless UserRepository.setup_complete?
  end

  def authenticate_user
    return if current_user

    session[:redirect_to] = request.fullpath
    redirect_to("/login")
  end

  def current_user
    @current_user ||= UserRepository.fetch(session[:user_id])
  end
  helper_method :current_user
end
