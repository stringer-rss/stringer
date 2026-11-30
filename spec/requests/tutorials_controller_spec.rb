# frozen_string_literal: true

RSpec.describe TutorialsController do
  describe "#index" do
    context "when a user has not been setup" do
      it "displays the tutorial and completes setup" do
        login_as(default_user)

        get "/setup/tutorial"

        expect(rendered).to have_css("#mark-all-instruction")
      end

      it "lists the instructions for narrow screens" do
        login_as(default_user)

        get "/setup/tutorial"

        guide = rendered.find(".tutorial-guide")
        expect(guide).to have_text("mark all as read")
          .and have_css(".tutorial-guide__icon--primary .fa-plus")
      end
    end
  end
end
