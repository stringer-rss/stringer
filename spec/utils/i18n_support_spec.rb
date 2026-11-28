# frozen_string_literal: true

RSpec.describe "i18n", type: :request do
  def use_locale(locale)
    allow(Rails.configuration.x).to receive(:locale).and_return(locale)
  end

  it "renders pages in English by default" do
    get "/setup/password"

    expect(rendered).to have_css("html[lang=en]")
      .and have_text("Let's pick a password so only you can read your stories.")
  end

  it "renders pages in the language LOCALE chose" do
    use_locale(:fr)

    get "/setup/password"

    expect(rendered).to have_css("html[lang=fr]")
      .and have_text("Choisissez un mot de passe pour être le seul à lire")
  end
end
