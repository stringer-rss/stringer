# frozen_string_literal: true

# The tutorial's instructions as a list, for screens too narrow for the
# handwritten notes around the action bar. Each line shows a button's icon
# and what it does; CSS shows either this list or the notes.
class Components::TutorialGuide < Components::Base
  def view_template
    ul(class: "tutorial-guide") do
      item("fa-check") do
        plain("#{t('tutorial.mark_all')} #{t('tutorial.as_read')}")
      end
      item("fa-refresh") { t("tutorial.refresh") }
      item("fa-list", :primary) { t("tutorial.your_feeds") }
      item("fa-plus", :primary) { t("tutorial.add_feed") }
      item("fa-hand-o-up", :story) { stories_text }
    end
  end

  private

  def item(icon, modifier = nil, &)
    li(class: "tutorial-guide__item") do
      span(class: icon_classes(modifier), aria_hidden: "true") do
        i(class: "fa #{icon}")
      end
      span(class: "tutorial-guide__text", &)
    end
  end

  def icon_classes(modifier)
    element = "tutorial-guide__icon"
    [element, ("#{element}--#{modifier}" if modifier)]
  end

  def stories_text
    plain(t("tutorial.your_stories"))
    br
    plain(t("tutorial.click_to_read"))
  end
end
