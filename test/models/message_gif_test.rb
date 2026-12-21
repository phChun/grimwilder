require "test_helper"

class MessageGifTest < ActiveSupport::TestCase
  include KlipyTestHelper

  setup do
    @campaign = campaigns(:bramblewood)
    @pip = identities(:pip)
  end

  test "a line may be only a GIF, in any kind but a handout, with what KLIPY said copied in" do
    with_klipy do
      line = @campaign.messages.create!(identity: @pip, kind: "table_talk", body: "", gif: "rolling-dice-42")
      assert_equal [ "rolling-dice-42", "Rolling dice", "#{MEDIA}/rolling-dice-42-sm.webp?cid=abc", 220, 124 ], [ line.gif_id, line.gif_title, line.gif_url, line.gif_width, line.gif_height ]
      assert_predicate line, :gif?

      assert_equal "bell-ring-7", @campaign.messages.create!(identity: @pip, kind: "whisper", body: "Look!", gif: "bell-ring-7").gif_id
    end
  end

  test "refused: a slug KLIPY doesn't have, GIFs off at the table or on the site" do
    with_klipy do
      assert_not Message.new(campaign: @campaign, identity: @pip, body: "", gif: "nope-404").valid?

      @campaign.update!(gifs: false)
      line = Message.new(campaign: @campaign, identity: @pip, body: "", gif: "rolling-dice-42")
      assert_includes line.tap(&:valid?).errors[:base], "GIFs are off at this table"
    end

    @campaign.update!(gifs: true)
    assert_not Message.new(campaign: @campaign, identity: @pip, body: "", gif: "rolling-dice-42").valid?, "no key, no GIFs"
  end

  test "still needs words without a GIF" do
    assert_not Message.new(campaign: @campaign, identity: @pip, body: "").valid?
  end
end
