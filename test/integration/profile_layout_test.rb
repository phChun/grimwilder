require "test_helper"

class ProfileLayoutTest < ActionDispatch::IntegrationTest
  test "the profile offers the layout setting, and saving it marks every page" do
    gwen = identities(:gwen)
    sign_in_as gwen

    get profile_path
    assert_select "body[data-layout=classic]"
    assert_select "form[action=?] input[type=radio][name='identity[layout]']", profile_layout_path, count: 2
    assert_select "input[type=radio][value=classic][checked]"

    patch profile_layout_path, params: { identity: { layout: "compact" } }
    assert_redirected_to profile_path
    assert gwen.reload.layout_compact?

    get campaigns_path
    assert_select "body[data-layout=compact]"
  end

  test "an unknown layout isn't saved" do
    gwen = identities(:gwen)
    sign_in_as gwen

    patch profile_layout_path, params: { identity: { layout: "sideways" } }
    assert gwen.reload.layout_classic?
  end

  test "the layout setting saves without a name" do
    newcomer = Identity.create!(email_address: "newcomer@example.com")
    sign_in_as newcomer

    patch profile_layout_path, params: { identity: { layout: "compact" } }
    assert newcomer.reload.layout_compact?
  end

  test "signed out, the setting needs a sign-in" do
    patch profile_layout_path, params: { identity: { layout: "compact" } }
    assert_redirected_to new_session_path
  end
end

class CompactChatBarTest < ActionDispatch::IntegrationTest
  test "the table's rail carries the compact bar on every page it's on, with no pin" do
    gwen = identities(:gwen)
    gwen.update!(layout: "compact")
    sign_in_as gwen
    campaign = campaigns(:bramblewood)

    [ campaign_path(campaign), campaign_table_path(campaign) ].each do |path|
      get path
      assert_response :success
      assert_select "body[data-layout=compact]"
      assert_select ".table-rail[data-controller~=chat-bar][data-chat-bar-key-value=?]", campaign.id.to_s do
        assert_select "button.table-rail__bar[data-action='chat-bar#toggle']"
        assert_select ".table-rail__dock button.table-rail__toggle[data-action='chat-bar#toggle']"
        assert_select ".table-rail__dock button[data-action='chat-bar#togglePin']", 0
      end
    end
  end

  test "Show in the bar is buttons, set to the view the rail opens on; the select stays as the truth" do
    sign_in_as identities(:pip)
    get character_path(characters(:tibbs))
    assert_equal %w[ story talk dice private ], css_select(".show-views input[type=radio]").map { it["value"] }
    assert_select ".show-views input[value=talk][checked][data-action='click->chat-bar#show']"
    assert_select ".feed__filter-select option[value=talk][selected]"
  end

  test "the bar has one Private for every private conversation, listed beside the history to switch" do
    sign_in_as identities(:pip)
    get campaign_path(campaigns(:bramblewood))

    assert_select ".show-views input[value=private]"
    assert_select ".show-views .show-views__count[data-view=private]"
    assert_select ".feed__filter .thread-face", 0, "no faces in the bar"
    assert_select ".thread-list .thread-face[data-thread='private-gm'][aria-label=?]", "Private with the GM" do
      assert_select ".thread-face__name", "The GM"
    end
    listed = css_select(".thread-list .thread-face").map { it["data-thread"] }
    options = css_select(".feed__filter-select option").map { it["value"] }.grep(/\Aprivate-/)
    assert_equal options, listed, "every conversation in Show, in its order"
  end
end

class CompactSheetTest < ActionDispatch::IntegrationTest
  test "the sheet's sections sit in the wrappers Compact lays out, in the order they always had" do
    sign_in_as identities(:pip)
    get character_path(characters(:tibbs))
    assert_select ".sheet__play > .sheet__top #stats"
    assert_select ".sheet__play > #damage"
    assert_select ".sheet__columns > .sheet__column--talents > #talents"
    assert_select ".sheet__columns > .sheet__column--table > #arcana"
    assert_select ".sheet__columns > .sheet__column--story > #story + #who"
    assert_equal %w[ talents arcana story who ], css_select("#talents, #arcana, #story, #who").map { it["id"] }
    assert_select "#journal"
  end

  test "in Compact, what looms heads the talents' column, and the journal is the chat bar's, not a card" do
    identities(:pip).update!(layout: "compact")
    sign_in_as identities(:pip)
    get character_path(characters(:tibbs))
    assert_select ".sheet__column--talents > #table-rolls + #talents"
    assert_select ".sheet__column--table #table-rolls", 0
    assert_select "#journal", 0
    assert_select ".table-rail__dock button[data-action='chat-bar#toggleJournals']"
  end
end
