require "test_helper"

class GifsTest < ActionDispatch::IntegrationTest
  include KlipyTestHelper

  setup do
    @campaign = campaigns(:bramblewood)
    sign_in_as identities(:pip)
  end

  test "without a key there's no GIF button, and no key in the page" do
    get campaign_path(@campaign)
    assert_select ".composer__gif", 0
    assert_select "form.composer[data-gif-picker-key-value]", 0
  end

  test "the picker asks KLIPY from the browser, with the key and a customer token, under KLIPY's placeholder" do
    with_klipy do
      get campaign_path(@campaign)
      assert_select "form.composer[data-controller~=gif-picker][data-gif-picker-key-value=?][data-gif-picker-customer-value=?]", "test-app-key", Klipy.customer_id(identities(:pip)) do
        assert_select "[data-gif-picker-target=fields][hidden]"
        assert_select "button.composer__gif[popovertarget][aria-label=?]", "Send a GIF"
        assert_select ".gif-picker[popover] input[type=search][placeholder=?]:not([name])", "Search KLIPY"
        assert_select ".gif-picker__credit", "Powered by KLIPY"
      end
    end
  end

  test "sending a GIF in the view Show is on; it shows to the table from KLIPY, still for less motion" do
    with_klipy do
      post campaign_messages_path(@campaign), params: { context: "talk", body: "", gif: GIF }, as: :turbo_stream
      assert_response :no_content
      line = @campaign.messages.last
      assert_equal [ "table_talk", "rolling-dice-42", "" ], [ line.kind, line.gif_id, line.body ]

      post campaign_messages_path(@campaign), params: { context: "talk", body: "", gif: GIF.merge(url: "https://evil.example/x.gif") }, as: :turbo_stream
      assert_response :unprocessable_entity

      get campaign_path(@campaign)
      assert_select "##{dom_id(line)} .chat-line__gif" do
        assert_select "source[media='(prefers-reduced-motion: reduce)'][srcset=?]", GIF[:still_url]
        assert_select "img[src=?][alt=?][width='220'][height='124']", GIF[:url], "Rolling dice"
      end
      assert_select "##{dom_id(line)} .chat-line__bubble", 0, "no empty bubble for a GIF alone"
    end
  end

  test "the GM turns GIFs off for the table in settings" do
    sign_out
    sign_in_as identities(:gwen)
    with_klipy do
      get edit_campaign_path(@campaign)
      assert_select "#settings-chat input[type=checkbox][name='campaign[gifs]'][checked]"
      assert_select "#settings-chat", /KLIPY, which sees what they search for/

      patch campaign_path(@campaign), params: { section: "settings-chat", campaign: { gifs: "0" } }
      assert_redirected_to edit_campaign_path(@campaign, anchor: "settings-chat")
      assert_not @campaign.reload.gifs?

      get campaign_table_path(@campaign)
      assert_select ".composer__gif", 0
    end
  end
end
