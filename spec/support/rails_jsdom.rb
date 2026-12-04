# frozen_string_literal: true

require "rails_jsdom/rspec"

RailsJsdom.entry = "app/javascript/application.ts"
RailsJsdom.register_controllers = false

# rails-jsdom does not apply stylesheets, so it needs to know what the CSS
# hides.
RailsJsdom.hidden_selectors = [
  ".story:not(.story--open) .story__container",
  ".story--open .story__lead",
  ".tutorial-guide"
]
