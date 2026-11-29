# frozen_string_literal: true

# Google Reader API for third-party apps. Apps log in with the username and
# app password, then send the returned token with each request.
class GoogleReaderController < ApplicationController
  skip_before_action :complete_setup
  skip_before_action :authenticate_user
  skip_forgery_protection

  def client_login
    authorization.skip

    token = GoogleReaderAPI::ClientLogin.call(
      username: params[:Email],
      password: params[:Passwd]
    )

    if token
      render(plain: "SID=#{token}\nLSID=null\nAuth=#{token}\n")
    else
      render(plain: "Error=BadAuthentication\n", status: :unauthorized)
    end
  end
end
