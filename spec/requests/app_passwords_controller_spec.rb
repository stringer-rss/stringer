# frozen_string_literal: true

RSpec.describe AppPasswordsController do
  def params(challenge, app_password, confirmation = app_password)
    {
      app_password: {
        password_challenge: challenge,
        app_password:,
        app_password_confirmation: confirmation
      }
    }
  end

  describe "#update" do
    it "sets the app password" do
      user = create(:user, password: "secret")
      login_as(user)

      put(app_password_path, params: params("secret", "app-secret"))

      expect(user.reload.authenticate_app_password("app-secret")).to eq(user)
    end

    it "redirects to the account page" do
      user = create(:user, password: "secret")
      login_as(user)

      put(app_password_path, params: params("secret", "app-secret"))

      expect(response).to redirect_to(account_path)
    end

    it "rejects a wrong existing password" do
      user = create(:user, password: "secret")
      login_as(user)

      put(app_password_path, params: params("wrong", "app-secret"))

      expect(rendered).to have_text("Unable to update app password")
    end

    it "rejects a missing existing password" do
      user = create(:user, password: "secret")
      login_as(user)
      fields = { app_password: "x", app_password_confirmation: "x" }

      put(app_password_path, params: { app_password: fields })

      expect(user.reload.app_password_digest).to be_nil
    end

    it "rejects a confirmation that doesn't match" do
      user = create(:user, password: "secret")
      login_as(user)

      put(app_password_path, params: params("secret", "app-secret", "other"))

      expect(rendered).to have_text("doesn't match")
    end

    it "rejects a blank app password" do
      user = create(:user, password: "secret")
      login_as(user)

      put(app_password_path, params: params("secret", ""))

      expect(rendered).to have_text("App password can't be blank")
    end

    it "doesn't show the turn off button after a failed first attempt" do
      user = create(:user, password: "secret")
      login_as(user)

      put(app_password_path, params: params("wrong", "app-secret"))

      expect(rendered).to have_no_button("Turn off app password")
    end
  end

  describe "#destroy" do
    it "turns off the app password" do
      user = create(:user, app_password: "app-secret")
      login_as(user)

      delete(app_password_path)

      expect(user.reload)
        .to have_attributes(app_password_digest: nil, google_reader_token: nil)
    end

    it "redirects to the account page" do
      login_as(create(:user, app_password: "app-secret"))

      delete(app_password_path)

      expect(response).to redirect_to(account_path)
    end
  end
end
