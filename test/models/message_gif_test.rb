require "test_helper"

class MessageGifTest < ActiveSupport::TestCase
  include GiphyTestHelper

  setup do
    @campaign = campaigns(:bramblewood)
    @pip = identities(:pip)
  end

  test "a line may be only a GIF, in any kind but a handout, with what GIPHY said copied in" do
    with_giphy do
      line = @campaign.messages.create!(identity: @pip, kind: "table_talk", body: "", gif: "dice1Roll")
      assert_equal [ "dice1Roll", "Rolling dice", 356, 200 ], [ line.gif_id, line.gif_title, line.gif_width, line.gif_height ]
      assert_predicate line, :gif?

      worded = @campaign.messages.create!(identity: @pip, kind: "whisper", body: "Look!", gif: "bellRing2")
      assert_equal "bellRing2", worded.gif_id
    end
  end

  test "refused: unknown or rated above PG, GIFs off at the table or on the site" do
    with_giphy do
      assert_not Message.new(campaign: @campaign, identity: @pip, body: "", gif: "nope404").valid?
      assert_not Message.new(campaign: @campaign, identity: @pip, body: "", gif: "rudeOne3").valid?

      @campaign.update!(gifs: false)
      line = Message.new(campaign: @campaign, identity: @pip, body: "", gif: "dice1Roll")
      assert_not line.valid?
      assert_includes line.errors[:base], "GIFs are off at this table"
    end

    @campaign.update!(gifs: true)
    assert_not Message.new(campaign: @campaign, identity: @pip, body: "", gif: "dice1Roll").valid?, "no key, no GIFs"
  end

  test "still needs words without a GIF" do
    assert_not Message.new(campaign: @campaign, identity: @pip, body: "").valid?
  end
end
