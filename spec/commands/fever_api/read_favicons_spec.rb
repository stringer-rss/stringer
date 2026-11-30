# frozen_string_literal: true

RSpec.describe FeverAPI::ReadFavicons do
  def authorization = Authorization.new(default_user)

  def read_favicons
    described_class.call(authorization:, favicons: nil)[:favicons]
  end

  it "returns each stored icon as base64 data" do
    icon = create(:feed_icon)

    data = "image/png;base64,#{Base64.strict_encode64(icon.data)}"
    expect(read_favicons).to eq([{ id: icon.id, data: }])
  end

  it "leaves out failed lookups" do
    create(:feed_icon, :not_found)

    expect(read_favicons).to eq([])
  end

  it "leaves out other users' icons" do
    create(:feed_icon, feed: create(:feed, user: create(:user)))

    expect(read_favicons).to eq([])
  end

  it "returns an empty hash when favicons aren't requested" do
    expect(described_class.call(authorization:)).to eq({})
  end
end
