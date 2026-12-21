require "test_helper"

class MessageGifTest < ActiveSupport::TestCase
  include KlipyTestHelper

  setup do
    @campaign = campaigns(:bramblewood)
    @pip = identities(:pip)
  end

  test "a line may be only a GIF, in any kind but a handout, with KLIPY's URLs kept exactly as given" do
    with_klipy do
      line = @campaign.messages.create!(identity: @pip, kind: "table_talk", body: "", gif: GIF)
      assert_equal [ "rolling-dice-42", "Rolling dice", GIF[:url], GIF[:still_url], 220, 124 ],
        [ line.gif_id, line.gif_title, line.gif_url, line.gif_still_url, line.gif_width, line.gif_height ]
      assert_predicate line, :gif?

      worded = @campaign.messages.create!(identity: @pip, kind: "whisper", body: "Look!", gif: GIF.merge(still_url: ""))
      assert_nil worded.gif_still_url, "a still is optional"
    end
  end

  test "refused: media from anywhere but KLIPY's servers, a bad slug, GIFs off at the table or on the site, a handout" do
    with_klipy do
      [ { url: "https://evil.example/x.webp" }, { url: "http://static.klipy.com/x.webp" }, { still_url: "https://static.klipy.com.evil.example/x.jpg" },
        { url: "https://static.klipy.com/x.webp\"onerror=\"x" }, { slug: "../share" } ].each do |bad|
        line = Message.new(campaign: @campaign, identity: @pip, body: "", gif: GIF.merge(bad))
        assert_not line.valid?, bad.inspect
        assert_includes line.errors[:base], "That GIF isn't from KLIPY"
      end
      assert Message.new(campaign: @campaign, identity: @pip, body: "", gif: GIF.merge(url: "https://static2.klipy.com/a/b.gif")).valid?

      @campaign.update!(gifs: false)
      line = Message.new(campaign: @campaign, identity: @pip, body: "", gif: GIF)
      assert_includes line.tap(&:valid?).errors[:base], "GIFs are off at this table"
    end

    @campaign.update!(gifs: true)
    assert_not Message.new(campaign: @campaign, identity: @pip, body: "", gif: GIF).valid?, "no key, no GIFs"
  end

  test "still needs words without a GIF, and a blank gif is no GIF" do
    assert_not Message.new(campaign: @campaign, identity: @pip, body: "").valid?
    assert_not Message.new(campaign: @campaign, identity: @pip, body: "x", gif: {}).gif?
  end

  test "the customer token is stable for a person, different between people, and not their id" do
    pip, gwen = identities(:pip), identities(:gwen)
    assert_equal Klipy.customer_id(pip), Klipy.customer_id(pip.reload)
    assert_not_equal Klipy.customer_id(pip), Klipy.customer_id(gwen)
    assert_match(/\A\h{32}\z/, Klipy.customer_id(pip))
    assert_not_includes Klipy.customer_id(pip), pip.id.to_s
  end
end
