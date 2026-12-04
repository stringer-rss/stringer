# frozen_string_literal: true

require_relative "axe_core"
require_relative "rails_jsdom"

# The accessibility checks of AccessibilityOverrides, for interaction specs.
# axe runs inside the jsdom page. It skips what the CSS hides, as it does in a
# browser.
module InteractionAccessibility
  A11Y_SKIP = AccessibilityOverrides::A11Y_SKIP
  AXE_GEM = Gem.loaded_specs["axe-core-api"].full_gem_path
  AXE_SOURCE = File.read(File.join(AXE_GEM, "node_modules/axe-core/axe.min.js"))
  RUN_AXE = <<~JS
    (() => {
      const [skipped, hidden] = arguments;
      const exclude = hidden.filter(selector => document.querySelector(selector));
      const rules = Object.fromEntries(skipped.map(id => [id, { enabled: false }]));
      const describe = ({ id, nodes }) => id + ": " + nodes.map(node => node.html).join(" ");

      return axe.run({ exclude }, { rules }).then(results => results.violations.map(describe));
    })()
  JS

  def visit(path, accessible: true, a11y_skip: A11Y_SKIP)
    super(path)

    yield if block_given?

    check_accessibility(a11y_skip:) if accessible
  end

  def click_on(*, a11y_skip: A11Y_SKIP, **)
    super(*, **)

    yield if block_given?

    check_accessibility(a11y_skip:)
  end

  def check_accessibility(a11y_skip:)
    execute_script(AXE_SOURCE) unless evaluate_script("'axe' in window")
    hidden = RailsJsdom.hidden_selectors

    expect(evaluate_script(RUN_AXE, a11y_skip, hidden)).to eq([])
  end
end

RSpec.configure do |config|
  config.include(InteractionAccessibility, type: :interaction)
end
