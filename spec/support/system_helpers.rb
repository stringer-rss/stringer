# frozen_string_literal: true

module SystemHelpers
  def login_as(user)
    visit(login_path)
    fill_in("Username", with: user.username)
    fill_in("Password", with: user.password)
    click_on("Login")
  end

  def confirm_mark_all
    within("#mark-all-modal") { click_on("Mark all as read") }
  end
end
