import type { Config } from "stylelint";

const KEBAB = "[a-z][a-z0-9]*(-[a-z0-9]+)*";

export default {
  "extends": [
    "stylelint-config-standard",
    "stylelint-config-recess-order",
    "./.stylelint_todo.yml",
  ],
  ignoreFiles: [
    "app/assets/stylesheets/flat-ui-no-icons.css",
    "app/assets/stylesheets/font-awesome-min.css",
    "app/assets/stylesheets/lato-fonts.css",
    "app/assets/stylesheets/reenie-beanie-font.css",
    "coverage/**",
    "node_modules/**",
  ],
  plugins: ["stylelint-selector-bem-pattern"],
  rules: {
    "import-notation": "string",
    // Checks BEM names in files that start with `/** @define block */`.
    "plugin/selector-bem-pattern": { preset: "bem" },
    "selector-class-pattern": [
      `^${KEBAB}(__${KEBAB})?(--${KEBAB})?$`,
      { message: "Expected a kebab-case BEM class, e.g. block__elem--mod" },
    ],
  },
} satisfies Config;
