# frozen_string_literal: true

ruby_version_file = File.expand_path(".ruby-version", __dir__)
ruby File.read(ruby_version_file).chomp if File.readable?(ruby_version_file)
source "https://rubygems.org"
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

gem "dotenv-rails"

gem "rails", "~> 8.1.0"

gem "addressable"
gem "bcrypt"
gem "bootsnap", require: false
gem "cssbundling-rails"
gem "feedbag"
gem "feedjira"
gem "goldiloader"
gem "good_job"
gem "httparty"
gem "jsbundling-rails"
gem "nokogiri"
gem "pg"
gem "phlex-rails"
gem "private_address_check", require: "private_address_check/tcpsocket_ext"
gem "propshaft"
gem "puma"
gem "rack-ssl"
gem "sass"
gem "scout_apm"
gem "stimulus-rails"
gem "stripe"
gem "strong_migrations"
gem "thread"
gem "turbo-rails"
gem "will_paginate"

group :development do
  gem "brakeman", require: false
  gem "rubocop", require: false
  gem "rubocop-capybara", require: false
  gem "rubocop-factory_bot", require: false
  gem "rubocop-i18n", require: false
  gem "rubocop-rails", require: false
  gem "rubocop-rake", require: false
  gem "rubocop-rspec", require: false
  gem "rubocop-rspec_rails", require: false
  gem "web-console"
end

group :development, :test do
  gem "bundler-audit", require: false
  gem "capybara"
  gem "coveralls_reborn", require: false
  gem "debug"
  gem "factory_bot"
  gem "factory_bot_rails", require: false
  gem "i18n-tasks", require: false
  gem "pry-byebug"
  gem "rspec"
  gem "rspec-rails"
  gem "simplecov"
  gem "webmock", require: false
end

group :test do
  gem "axe-core-rspec"
  gem "rails-jsdom"
  gem "rspec_junit_formatter"
  gem "selenium-webdriver"
  gem "shoulda-matchers"
  gem "with_model"
end
