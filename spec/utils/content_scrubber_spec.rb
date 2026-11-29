# frozen_string_literal: true

RSpec.describe ContentScrubber do
  def scrub(html)
    Loofah.fragment(html).scrub!(described_class.new).to_s
  end

  def iframe(html)
    Loofah.fragment(scrub(html)).at_css("iframe")
  end

  it "prunes unsafe tags like :prune does" do
    expect(scrub("<p>ok</p><script>alert(1)</script><foo><b>x</b></foo>"))
      .to eq("<p>ok</p>")
  end

  it "keeps YouTube embeds" do
    src = "https://www.youtube.com/embed/abc?feature=oembed"

    expect(iframe(%(<iframe src="#{src}"></iframe>))["src"]).to eq(src)
  end

  it "keeps youtube-nocookie embeds" do
    src = "https://www.youtube-nocookie.com/embed/abc"

    expect(iframe(%(<iframe src="#{src}"></iframe>))["src"]).to eq(src)
  end

  it "keeps the size and title of an embed" do
    attributes = 'width="800" height="450" title="Video"'
    html = %(<iframe src="https://youtube.com/embed/a" #{attributes}></iframe>)

    expect(iframe(html).to_h)
      .to include("width" => "800", "height" => "450", "title" => "Video")
  end

  it "drops other attributes of an embed" do
    attributes = 'onload="alert(1)" allow="camera"'
    html = %(<iframe src="https://youtube.com/embed/a" #{attributes}></iframe>)

    expect(iframe(html).to_h.keys).to contain_exactly(
      "src", "allowfullscreen", "loading", "referrerpolicy", "sandbox"
    )
  end

  it "sets its own sandbox on an embed" do
    attributes = 'sandbox="allow-top-navigation"'
    html = %(<iframe src="https://youtube.com/embed/a" #{attributes}></iframe>)

    expect(iframe(html)["sandbox"])
      .to eq(ContentScrubber::SET_ATTRIBUTES["sandbox"])
  end

  it "removes iframes from other hosts" do
    expect(scrub(%(<iframe src="https://evil.com/embed/abc"></iframe>)))
      .to eq("")
  end

  it "removes iframes with hosts that only look like YouTube" do
    html = %(<iframe src="https://www.youtube.com.evil.com/embed/x"></iframe>)

    expect(scrub(html)).to eq("")
  end

  it "removes iframes that aren't https" do
    expect(scrub(%(<iframe src="http://www.youtube.com/embed/abc"></iframe>)))
      .to eq("")
  end

  it "removes YouTube iframes that aren't embeds" do
    expect(scrub(%(<iframe src="https://www.youtube.com/watch?v=a"></iframe>)))
      .to eq("")
  end

  it "removes iframes without a src" do
    expect(scrub("<iframe srcdoc='<script>alert(1)</script>'></iframe>"))
      .to eq("")
  end

  it "removes iframes with an invalid src" do
    expect(scrub(%(<iframe src="https://you tube.com/embed/a"></iframe>)))
      .to eq("")
  end
end
