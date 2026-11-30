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
end
