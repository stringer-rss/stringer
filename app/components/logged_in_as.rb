# frozen_string_literal: true

class Components::LoggedInAs < Components::Base
  def view_template
    div(class: "logged-in-as") do
      plain("Logged in as ")
      link_to(current_user.username, account_path)
    end
  end
end
