# frozen_string_literal: true

RSpec.describe FeedIconsController do
  it "serves the feed's icon" do
    login_as(default_user)
    icon = create(:feed_icon)

    get(feed_icon_path(icon.feed))

    expected = { body: icon.data, media_type: "image/png" }
    expect(response).to have_attributes(expected)
  end

  it "lets the browser cache it" do
    login_as(default_user)
    icon = create(:feed_icon)

    get(feed_icon_path(icon.feed))

    expected = "max-age=#{Integer(1.year)}, private"
    expect(response.headers["Cache-Control"]).to eq(expected)
  end

  it "returns not found when the feed has no icon" do
    login_as(default_user)
    icon = create(:feed_icon, :not_found)

    get(feed_icon_path(icon.feed))

    expect(response).to have_http_status(:not_found)
  end

  it "returns not found before the icon has been looked up" do
    login_as(default_user)

    get(feed_icon_path(create(:feed)))

    expect(response).to have_http_status(:not_found)
  end

  it "doesn't serve other users' icons" do
    login_as(default_user)
    icon = create(:feed_icon, feed: create(:feed, user: create(:user)))

    expect { get(feed_icon_path(icon.feed)) }
      .to raise_error(Authorization::NotAuthorizedError)
  end

  describe "#signed" do
    def signed_path(icon)
      signed_feed_icon_path(icon.signed_id(purpose: :feed_icon))
    end

    it "serves the icon without logging in" do
      icon = create(:feed_icon)

      get(signed_path(icon))

      expect(response.body).to eq(icon.data)
    end

    it "returns not found for a token that doesn't match" do
      create(:feed_icon)

      get(signed_feed_icon_path("not-a-real-token"))

      expect(response).to have_http_status(:not_found)
    end

    it "returns not found once the feed is deleted" do
      icon = create(:feed_icon)
      path = signed_path(icon)
      icon.feed.destroy!

      get(path)

      expect(response).to have_http_status(:not_found)
    end
  end
end
