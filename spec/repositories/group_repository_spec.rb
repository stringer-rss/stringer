# frozen_string_literal: true

RSpec.describe GroupRepository do
  describe ".list" do
    it "lists groups ordered by lower name" do
      group1 = create(:group, name: "Zabba")
      group2 = create(:group, name: "zlabba")
      group3 = create(:group, name: "blabba")
      group4 = create(:group, name: "Babba")
      expected_groups = [group4, group3, group1, group2]

      expect(described_class.list).to eq(expected_groups)
    end
  end

  describe ".create" do
    it "creates a group for the user" do
      described_class.create(default_user, "Tech")

      expect(default_user.groups.pluck(:name)).to eq(["Tech"])
    end

    it "returns false when the name is taken" do
      create(:group, name: "Tech")

      expect(described_class.create(default_user, "Tech")).to be(false)
    end
  end
end
