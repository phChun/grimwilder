require "test_helper"

class GifsTest < ActionDispatch::IntegrationTest
  include KlipyTestHelper

  setup do
    @campaign = campaigns(:bramblewood)
    sign_in_as identities(:pip)
  end

  test "without a key there's no GIF button, and no search" do
    get campaign_path(@campaign)
    assert_select ".composer__gif", 0
    get campaign_gifs_path(@campaign, q: "bell")
    assert_response :not_found
  end

  test "the picker searches KLIPY through us, as JSON, for people at the table, under KLIPY's placeholder; the key never reaches the page" do
    with_klipy do
      get campaign_path(@campaign)
      assert_select "form.composer[data-controller~=gif-picker][data-gif-picker-url-value=?]", campaign_gifs_path(@campaign) do
        assert_select "input[type=hidden][name=gif]"
        assert_select "input[type=hidden][name=gif_query]"
        assert_select "button.composer__gif[popovertarget][aria-label=?]", "Send a GIF"
        assert_select ".gif-picker[popover] input[type=search][placeholder=?]:not([name])", "Search KLIPY"
        assert_select ".gif-picker__credit", "Powered by KLIPY"
      end
      assert_not_includes response.body, "test-app-key"

      get campaign_gifs_path(@campaign, q: "bell")
      assert_response :success
      assert_equal [ { "slug" => "bell-ring-7", "title" => "A ringing bell", "preview" => "#{MEDIA}/bell-ring-7-xs.webp?cid=abc", "width" => 220, "height" => 124 } ], response.parsed_body["gifs"]

      sign_out
      sign_in_as identities(:stranger)
      get campaign_gifs_path(@campaign, q: "bell")
      assert_response :not_found
    end
  end

  test "sending a GIF in the view Show is on: it shows to the table from KLIPY, still for less motion, and KLIPY hears it was shared" do
    with_klipy do
      assert_enqueued_with(job: KlipyShareJob, args: [ "rolling-dice-42", identities(:pip), "dice" ]) do
        post campaign_messages_path(@campaign), params: { context: "talk", body: "", gif: "rolling-dice-42", gif_query: "dice" }, as: :turbo_stream
      end
      assert_response :no_content
      line = @campaign.messages.last
      assert_equal [ "table_talk", "rolling-dice-42", "" ], [ line.kind, line.gif_id, line.body ]

      post campaign_messages_path(@campaign), params: { context: "talk", body: "", gif: "nope-404" }, as: :turbo_stream
      assert_response :unprocessable_entity

      get campaign_path(@campaign)
      assert_select "##{dom_id(line)} .chat-line__gif" do
        assert_select "source[media='(prefers-reduced-motion: reduce)'][srcset=?]", "#{MEDIA}/rolling-dice-42-sm.jpg?cid=abc"
        assert_select "img[src=?][alt=?][width='220'][height='124']", "#{MEDIA}/rolling-dice-42-sm.webp?cid=abc", "Rolling dice"
      end
      assert_select "##{dom_id(line)} .chat-line__bubble", 0, "no empty bubble for a GIF alone"
    end
  end

  test "a GIF sent where GIFs are off is refused without asking KLIPY" do
    @campaign.update!(gifs: false)
    asked = []
    with_klipy(asked:) do
      post campaign_messages_path(@campaign), params: { context: "talk", body: "", gif: "rolling-dice-42" }, as: :turbo_stream
    end
    assert_response :unprocessable_entity
    assert_empty asked
  end

  test "the GM turns GIFs off for the table in settings" do
    sign_out
    sign_in_as identities(:gwen)
    with_klipy do
      get edit_campaign_path(@campaign)
      assert_select "#settings-chat input[type=checkbox][name='campaign[gifs]'][checked]"
      assert_select "#settings-chat", /KLIPY sees what.s searched for but not who/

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
