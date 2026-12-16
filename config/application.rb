# frozen_string_literal: true

require_relative "boot"

require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
# require "active_storage/engine"
require "action_controller/railtie"
# require "action_mailer/railtie"
# require "action_mailbox/engine"
# require "action_text/engine"
require "action_view/railtie"
# require "action_cable/engine"
require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Stringer
end

class Stringer::Application < Rails::Application
  # Initialize configuration defaults for originally generated Rails version.
  config.load_defaults(8.0)

  # Please, add to the `ignore` list any other `lib` subdirectories that do
  # not contain `.rb` files, or that should not be reloaded or eager loaded.
  # Common ones are `templates`, `generators`, or `middleware`, for example.
  config.autoload_lib(ignore: ["assets", "tasks"])

  # Configuration for the application, engines, and railties goes here.
  #
  # These settings can be overridden in specific environments using the files
  # in config/environments, which are processed later.
  #
  # config.time_zone = "Central Time (US & Canada)"
  config.eager_load_paths << Rails.root.join("app/commands/story")
  config.eager_load_paths << Rails.root.join("app/commands/user")

  # Don't generate system test files.
  config.generators.system_tests = nil

  config.active_job.queue_adapter = :good_job

  config.active_record.belongs_to_required_by_default = false

  # Register the PWA service worker, which caches assets, serves an offline page
  # and shows push notifications. Turned on in development and production. Off
  # in tests unless a spec turns it on with `with_service_worker`.
  config.x.service_worker = false

  # Keys for sending push notifications. Push notifications are turned off when
  # they're missing.
  config.x.web_push.public_key = ENV.fetch("VAPID_PUBLIC_KEY", nil)
  config.x.web_push.private_key = ENV.fetch("VAPID_PRIVATE_KEY", nil)
  config.x.web_push.subject = ENV.fetch("VAPID_SUBJECT", nil)

  # Only Stringer's own translations count as available; gems such as GoodJob
  # ship others that Stringer's pages don't support. The LOCALE environment
  # variable must name one of them (see LocaleSetting). ApplicationController
  # renders each request in that locale; default_locale stays English so
  # missing translations fall back to it.
  config.i18n.available_locales =
    Rails.root.glob("config/locales/*.yml").map do |path|
      path.basename(".yml").to_s
    end
  config.after_initialize do |app|
    app.config.x.locale = LocaleSetting.check!(LocaleSetting.from_env)
  end

  config.active_record.encryption.primary_key =
    ENV.fetch("ENCRYPTION_PRIMARY_KEY")
  config.active_record.encryption.deterministic_key =
    ENV.fetch("ENCRYPTION_DETERMINISTIC_KEY")
  config.active_record.encryption.key_derivation_salt =
    ENV.fetch("ENCRYPTION_KEY_DERIVATION_SALT")
end
