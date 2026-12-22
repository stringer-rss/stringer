# frozen_string_literal: true

require_relative "../lib/admin_constraint"

Rails.application.routes.draw do
  scope :admin, constraints: AdminConstraint.new do
    mount GoodJob::Engine => "good_job"

    resources :settings, only: [:index, :update]
    get "/debug", to: "debug#index"
  end

  get "manifest" => "rails/pwa#manifest",
      as: :pwa_manifest,
      defaults: { format: :json }
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  resource :account, only: [:show, :update, :remove, :destroy]
  resource :password, only: [:update]
  resource :app_password, only: [:update, :destroy]
  resource :push_subscription, only: [:create, :destroy] do
    post :sync
  end

  scope :greader, as: :google_reader do
    post(
      "accounts/ClientLogin",
      to: "google_reader#client_login",
      as: :client_login
    )

    scope "reader/api/0", controller: :google_reader, format: false do
      match "token", action: :token, via: [:get, :post]
      get "user-info", action: :user_info
      get "subscription/list", action: :subscription_list
      get "tag/list", action: :tag_list
      get "unread-count", action: :unread_count
      get "stream/items/ids", action: :stream_item_ids
      match "stream/items/contents",
            action: :stream_item_contents,
            via: [:get, :post]
      get "stream/contents(/*stream)",
          action: :stream_contents,
          as: :stream_contents
      post "edit-tag", action: :edit_tag
      post "mark-all-as-read", action: :mark_all_as_read
    end

    scope "reader/api/0",
          controller: :google_reader_subscriptions,
          format: false do
      post "subscription/quickadd", action: :quick_add, as: :quick_add
      post "subscription/edit",
           action: :subscription_edit,
           as: :subscription_edit
      get "subscription/export",
          action: :subscription_export,
          as: :subscription_export
      post "subscription/import",
           action: :subscription_import,
           as: :subscription_import
      post "rename-tag", action: :rename_tag, as: :rename_tag
      post "disable-tag", action: :disable_tag, as: :disable_tag
    end
  end

  get "/", to: "stories#index"
  get "/fever", to: "fever#index"
  post "/fever", to: "fever#update"
  get "/archive", to: "stories#archived"
  get "/feed/:feed_id", to: "feeds#show"
  post "/feeds", to: "feeds#create"
  get "/feeds", to: "feeds#index"
  delete "/feeds/:id", to: "feeds#destroy"
  put "/feeds/:id", to: "feeds#update"
  get "/feeds/:id/edit", to: "feeds#edit"
  get "/feeds/:feed_id/icon", to: "feed_icons#show", as: :feed_icon
  get "/feed_icons/:token", to: "feed_icons#signed", as: :signed_feed_icon
  get "/export", to: "exports#index"
  get "/feeds/export", to: "exports#opml"
  post "/feeds/import", to: "imports#create"
  get "/feeds/import", to: "imports#new"
  get "/feeds/new", to: "feeds#new"
  resources :groups, only: [:index, :show, :create, :update, :destroy]
  get "/heroku", to: "debug#heroku"
  post "/login", to: "sessions#create"
  get "/login", to: "sessions#new"
  get "/logout", to: "sessions#destroy"
  get "/news", to: "stories#index"
  post "/setup/password", to: "passwords#create"
  get "/setup/password", to: "passwords#new"
  get "/setup/tutorial", to: "tutorials#index"
  get "/starred", to: "stories#starred"
  get "/starred/export", to: "exports#starred"
  post "/stories/:id/refresh", to: "stories#refresh"
  patch "/stories/:id/star", to: "stories#star"
  patch "/stories/:id/keep_unread", to: "stories#keep_unread"
  patch "/stories/:id/read", to: "stories#read"
  post "/stories/mark_all_as_read", to: "stories#mark_all_as_read"
end
