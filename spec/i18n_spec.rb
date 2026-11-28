# frozen_string_literal: true

require "i18n/tasks"

# Keeps the locale files in sync, using the settings in
# config/i18n-tasks.yml. On failure, run the i18n-tasks command in the message
# to see the details.
RSpec.describe I18n do
  def i18n_tasks
    I18n::Tasks::BaseTask.new
  end

  def keys(tree)
    tree.leaves.map(&:full_key)
  end

  it "has every key in every language" do
    message = "Run `bundle exec i18n-tasks missing`"

    expect(keys(i18n_tasks.missing_keys)).to be_empty, message
  end

  it "has no unused keys" do
    message = "Run `bundle exec i18n-tasks unused`"

    expect(keys(i18n_tasks.unused_keys)).to be_empty, message
  end

  it "keeps interpolations the same in every language" do
    message = "Run `bundle exec i18n-tasks check-consistent-interpolations`"

    expect(keys(i18n_tasks.inconsistent_interpolations)).to be_empty, message
  end
end
