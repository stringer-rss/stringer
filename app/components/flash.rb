# frozen_string_literal: true

class Components::Flash < Components::Base
  include Phlex::Rails::Helpers::Flash

  def view_template
    if flash.key?(:success)
      div(class: "alert alert--success") { flash[:success] }
    end
    div(class: "alert alert--danger") { flash[:error] } if flash.key?(:error)

    noscript { div(class: "alert alert--danger") { t("flash.js_required") } }
  end
end
