# frozen_string_literal: true

# The language Stringer shows, chosen with the LOCALE environment variable.
# The app checks it when it boots, so an unsupported language stops the app
# with a clear error instead of quietly showing English.
module LocaleSetting
  # Stringer's own translations (see config/application.rb).
  def self.available
    I18n.available_locales.map(&:to_s).sort
  end

  def self.from_env(env = ENV)
    env.fetch("LOCALE", "").presence || "en"
  end

  def self.check!(locale, available: self.available)
    return locale.to_sym if available.include?(locale)

    raise(
      ArgumentError,
      "LOCALE=#{locale} isn't a language Stringer supports. " \
      "Use one of: #{available.join(', ')}"
    )
  end
end
