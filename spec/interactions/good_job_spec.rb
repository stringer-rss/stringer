# frozen_string_literal: true

RSpec.describe "admin/good_job" do
  it "blocks non-admin users from the dashboard" do
    login_as(default_user)

    visit(good_job_path)

    expect(page).to have_text("No route matches")
  end
end
