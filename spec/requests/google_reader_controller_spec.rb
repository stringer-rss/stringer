# frozen_string_literal: true

RSpec.describe GoogleReaderController do
  describe "#client_login" do
    def log_in(username, password)
      post(
        google_reader_client_login_path,
        params: { Email: username, Passwd: password }
      )
    end

    it "returns the token for a matching app password" do
      user = create(:user, username: "reader", app_password: "app-secret")

      log_in("reader", "app-secret")

      token = user.reload.google_reader_token
      expect(response.body).to eq("SID=#{token}\nLSID=null\nAuth=#{token}\n")
    end

    it "rejects a wrong app password" do
      create(:user, username: "reader", app_password: "app-secret")

      log_in("reader", "wrong")

      expect(response).to have_http_status(:unauthorized)
    end

    it "rejects the main password" do
      create(:user, username: "reader", password: "main", app_password: "app")

      log_in("reader", "main")

      expect(response.body).to eq("Error=BadAuthentication\n")
    end

    it "rejects users without an app password" do
      create(:user, username: "reader", password: "main")

      log_in("reader", "main")

      expect(response).to have_http_status(:unauthorized)
    end

    it "rejects an unknown username" do
      log_in("nobody", "app-secret")

      expect(response).to have_http_status(:unauthorized)
    end

    it "rejects a missing password" do
      create(:user, username: "reader", app_password: "app-secret")

      post(google_reader_client_login_path, params: { Email: "reader" })

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
