# frozen_string_literal: true

RSpec.describe "PWA" do
  def asset_path(path) = ActionController::Base.helpers.asset_path(path)

  describe "manifest" do
    it "renders the manifest as JSON" do
      get(pwa_manifest_path)

      expect(response.parsed_body).to include("name" => "Stringer")
    end
  end

  describe "service worker" do
    it "sets the offline page path" do
      get(pwa_service_worker_path(format: :js))

      offline_path = asset_path("offline.html")
      expect(response.body).to include(%("offlinePath":"#{offline_path}"))
    end

    it "loads the worker script" do
      get(pwa_service_worker_path(format: :js))

      worker_path = asset_path("service_worker.js")
      expect(response.body).to include(%(importScripts("#{worker_path}")))
    end

    it "lists the current asset paths" do
      get(pwa_service_worker_path(format: :js))

      css_path = asset_path("application.css")
      expect(response.body).to include(%("#{css_path}"))
    end
  end

  describe "layout" do
    it "links to the manifest" do
      login_as(default_user)

      get(account_path)

      tag = %(<link rel="manifest" href="/manifest">)
      expect(response.body).to include(tag)
    end

    it "includes the service worker meta tag when enabled" do
      login_as(default_user)

      with_service_worker { get(account_path) }

      tag = %(<meta name="service-worker" content="/service-worker.js">)
      expect(response.body).to include(tag)
    end

    it "leaves out the service worker meta tag when disabled" do
      login_as(default_user)

      get(account_path)

      expect(response.body).not_to include(%(name="service-worker"))
    end
  end

  describe "account page" do
    it "shows the notifications toggle when push notifications are on" do
      login_as(create(:user))

      with_service_worker { get(account_path) }

      expect(response.body).to include("Notifications on this device")
    end

    it "hides the notifications toggle when push notifications are off" do
      login_as(create(:user))

      get(account_path)

      expect(response.body).not_to include("Notifications on this device")
    end
  end
end
