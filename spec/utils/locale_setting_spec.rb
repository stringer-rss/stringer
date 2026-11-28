# frozen_string_literal: true

RSpec.describe LocaleSetting do
  describe ".available" do
    it "lists Stringer's own translations" do
      expect(described_class.available).to include("en", "pt-BR", "zh-TW")
    end

    it "leaves out translations that only other gems provide" do
      expect(described_class.available).not_to include("az")
    end
  end

  describe ".from_env" do
    it "reads LOCALE" do
      expect(described_class.from_env({ "LOCALE" => "fr" })).to eq("fr")
    end

    it "defaults to English when LOCALE is unset" do
      expect(described_class.from_env({})).to eq("en")
    end

    it "defaults to English when LOCALE is blank" do
      expect(described_class.from_env({ "LOCALE" => "" })).to eq("en")
    end
  end

  describe ".check!" do
    it "returns a supported locale as a symbol" do
      expect(described_class.check!("pt-BR")).to eq(:"pt-BR")
    end

    it "raises for a language Stringer doesn't support" do
      expect { described_class.check!("klingon") }
        .to raise_error(ArgumentError, /LOCALE=klingon .* Use one of: de, /)
    end
  end
end
