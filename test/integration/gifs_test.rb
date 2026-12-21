require "test_helper"

class GifsTest < ActionDispatch::IntegrationTest
  include GiphyTestHelper

  setup do
    @campaign = campaigns(:bramblewood)
    sign_in_as identities(:pip)
  end

  test "without a key there's no GIF button, no search and no settings section" do
    get campaign_path(@campaign)
    assert_select ".composer__gif", 0
    get campaign_gifs_path(@campaign, q: "bell")
    assert_response :not_found
  end

  test "the picker searches through us, as JSON, for people at the table" do
    with_giphy do
      get campaign_path(@campaign)
      assert_select "form.composer[data-controller~=gif-picker][data-gif-picker-url-value=?]", campaign_gifs_path(@campaign) do
        assert_select "input[type=hidden][name=gif]"
        assert_select "button.composer__gif[popovertarget][aria-label=?]", "Send a GIF"
        assert_select ".gif-picker[popover] .gif-picker__credit", "Powered by GIPHY"
        assert_select ".gif-picker input[type=search]:not([name])", 1, "the search never goes with the message"
      end

      get campaign_gifs_path(@campaign, q: "bell")
      assert_response :success
      assert_equal [ { "id" => "bellRing2", "title" => "A ringing bell", "preview" => "https://media2.giphy.com/media/bellRing2/100w.webp", "width" => 356, "height" => 200 } ], response.parsed_body["gifs"]

      sign_out
      sign_in_as identities(:stranger)
      get campaign_gifs_path(@campaign, q: "bell")
      assert_response :not_found
    end
  end

  test "sending a GIF in the view Show is on, and it shows to the table, still for less motion" do
    with_giphy do
      post campaign_messages_path(@campaign), params: { context: "talk", body: "", gif: "dice1Roll" }, as: :turbo_stream
      assert_response :no_content
      line = @campaign.messages.last
      assert_equal [ "table_talk", "dice1Roll", "" ], [ line.kind, line.gif_id, line.body ]

      post campaign_messages_path(@campaign), params: { context: "talk", body: "", gif: "rudeOne3" }, as: :turbo_stream
      assert_response :unprocessable_entity

      get campaign_path(@campaign)
      assert_select "##{dom_id(line)} .chat-line__gif" do
        assert_select "source[media='(prefers-reduced-motion: reduce)'][srcset=?]", "https://media2.giphy.com/media/dice1Roll/200_s.gif"
        assert_select "img[src=?][alt=?][width='356'][height='200']", "https://media2.giphy.com/media/dice1Roll/200.webp", "Rolling dice"
      end
      assert_select "##{dom_id(line)} .chat-line__bubble", 0, "no empty bubble for a GIF alone"
    end
  end

  test "the GM turns GIFs off for the table in settings" do
    sign_out
    sign_in_as identities(:gwen)
    with_giphy do
      get edit_campaign_path(@campaign)
      assert_select "#settings-chat input[type=checkbox][name='campaign[gifs]'][checked]"

      patch campaign_path(@campaign), params: { section: "settings-chat", campaign: { gifs: "0" } }
      assert_redirected_to edit_campaign_path(@campaign, anchor: "settings-chat")
      assert_not @campaign.reload.gifs?

      get campaign_table_path(@campaign)
      assert_select ".composer__gif", 0
      get campaign_gifs_path(@campaign)
      assert_response :not_found
    end
  end
end
