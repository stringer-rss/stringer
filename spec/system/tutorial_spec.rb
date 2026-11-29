# frozen_string_literal: true

RSpec.describe "tutorial" do
  around { |example| with_test_adapter(&example) }

  it "displays the tutorial page" do
    login_as(default_user)

    visit(setup_tutorial_path)

    expect(page).to have_text("Stringer is simple")
    expect(CallableJob).to have_been_enqueued
  end

  it "displays sample stories" do
    login_as(default_user)

    visit(setup_tutorial_path)

    expect(page).to have_text("Darin' Fireballs")
  end

  def open_sample_story(source)
    login_as(default_user)
    visit(setup_tutorial_path)
    find(".story__preview", text: source).click
  end

  it "pretends to refresh a sample story" do
    open_sample_story("Darin' Fireballs")

    find(".story__actions .story__refresh").click

    expect(page).to have_css(".story--open [aria-busy='true'] .fa-refresh")
      .and have_current_path(setup_tutorial_path)
  end

  it "stars a sample story without saving it" do
    open_sample_story("Darin' Fireballs")

    find(".story__actions .story__star").click

    expect(page).to have_css(".story--open .story__star .fa-star", count: 2)
  end

  it "keeps a sample story unread without saving it" do
    open_sample_story("Darin' Fireballs")

    find(".story__actions .story__keep-unread").click

    expect(page).to have_css(".story--open.story--keep-unread .fa-check")
  end

  def image_loaded?(selector)
    page.evaluate_script(<<~JS)
      (() => {
        const image = document.querySelector(#{selector.to_json});
        return image.complete && image.naturalWidth > 0;
      })()
    JS
  end

  it "shows the sample story's image from Stringer itself" do
    open_sample_story("Darin' Fireballs")

    expect(page).to have_css("img[src='/img/tutorial-sample.svg']")
    expect(image_loaded?("img[src='/img/tutorial-sample.svg']")).to be(true)
  end
end
