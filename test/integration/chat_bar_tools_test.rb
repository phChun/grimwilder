require "test_helper"

# The Compact layout's chat bar tools: custom rolls (Roll.custom!) for anyone
# at the table, the journal drawer, and the GM's Share a file and Poll in modals.
class ChatBarToolsTest < ActionDispatch::IntegrationTest
  setup do
    @campaign = campaigns(:bramblewood)
    @gwen, @pip = identities(:gwen), identities(:pip)
  end

  test "a custom roll reads like a story roll, by the roller, with no spark or talents" do
    roll = Roll.custom!(campaign: @campaign, by: @pip, dice: 4, thorns: 2, question: "Does the rope hold?", random: FixedDice.new([ 2, 6, 3, 1, 7, 4 ]))
    assert roll.story? && roll.custom?
    assert_equal [ "Pip", [ 2, 6, 3, 1 ], [ 7, 4 ], "messy", 4 ], [ roll.name, roll.dice, roll.thorns, roll.outcome, roll.stat_dice ]
    assert_nil roll.character
    assert_not roll.follow_up_open?
    assert_raises(ArgumentError) { Roll.custom!(campaign: @campaign, by: @pip, dice: 7) }
    assert_raises(ArgumentError) { Roll.custom!(campaign: @campaign, by: @pip, dice: 0) }
    assert_raises(ArgumentError) { Roll.custom!(campaign: @campaign, by: @pip, thorns: 5) }
  end

  test "a player rolls custom dice from the modal; it's logged as a custom roll" do
    sign_in_as @pip
    get new_campaign_custom_roll_path(@campaign)
    assert_select "turbo-frame#modal form[action=?][data-modal-submit]", campaign_custom_rolls_path(@campaign) do
      assert_select "input[name=dice][value='2'][min='1'][max='6']"
      assert_select "input[name=thorns][value='0'][max='4']"
      assert_select "input[type=checkbox][name=gm_only]"
    end

    post campaign_custom_rolls_path(@campaign), params: { dice: "3", thorns: "1", question: "Is the door barred?" }
    assert_response :redirect
    roll = @campaign.rolls.story.sole
    assert roll.custom?
    assert_equal [ 3, 1, "Is the door barred?", @pip.id ], [ roll.dice.size, roll.thorns.size, roll.question, roll.identity_id ]

    get campaign_path(@campaign)
    assert_select "##{dom_id(roll)} .feed-roll__head", /custom roll/
    assert_select "##{dom_id(roll)} .feed-item__meta", /3d, vs 1t/
  end

  test "a custom roll can be kept to the roller and the GM, and is refused out of range" do
    sign_in_as @pip
    post campaign_custom_rolls_path(@campaign), params: { dice: "2", thorns: "0", gm_only: "1" }
    assert @campaign.rolls.story.sole.gm_only?

    post campaign_custom_rolls_path(@campaign), params: { dice: "9", thorns: "0" }
    assert_response :unprocessable_entity
    assert_select "turbo-frame#modal .form-error", /Roll 1 to 6 dice/
  end

  test "the bar has the journal and the dice for everyone, and the GM's dock has Share a file and Poll" do
    sign_in_as @pip
    get campaign_path(@campaign)
    assert_select ".table-rail__tools button[data-action='chat-bar#toggleJournals']", /Journal/
    assert_select ".table-rail__tools a[href=?][data-turbo-frame=modal]", new_campaign_custom_roll_path(@campaign)
    assert_select ".table-rail__tool--gm", 0
    assert_select ".table-rail__drawer turbo-frame#journal_drawer[data-src=?]", campaign_journal_drawer_path(@campaign)

    sign_out
    sign_in_as @gwen
    get campaign_table_path(@campaign)
    assert_select ".table-rail__tools button", /Journals/
    assert_select ".table-rail__dock a.table-rail__tool--gm[href=?][data-turbo-frame=modal]", new_campaign_handout_path(@campaign)
    assert_select ".table-rail__dock a.table-rail__tool--gm[href=?][data-turbo-frame=modal]", new_campaign_question_path(@campaign)
  end

  test "the journal drawer: a player's own journal, a fold for each player's for the GM" do
    @campaign.memberships.find_by!(identity: @pip).journal.write!(@campaign.memberships.find_by!(identity: @pip), title: "The bell", body: "It rang twice.")

    sign_in_as @pip
    get campaign_journal_drawer_path(@campaign)
    assert_select "turbo-frame#journal_drawer[target=_top]" do
      assert_select ".journal-drawer__journal", 1
      assert_select ".journal-drawer__name", /Your journal/
      assert_select ".journal-page__title", "The bell"
    end

    sign_out
    sign_in_as @gwen
    get campaign_journal_drawer_path(@campaign)
    assert_select ".journal-drawer__journal", @campaign.memberships.player.count
    assert_select ".journal-drawer__journal[open]", 1, "one open at a time"
  end

  test "Share a file and Poll open in the modal for the GM, and go back to the page they came from" do
    sign_in_as @pip
    get new_campaign_handout_path(@campaign)
    assert_response :forbidden
    get new_campaign_question_path(@campaign)
    assert_response :forbidden

    sign_out
    sign_in_as @gwen
    get new_campaign_handout_path(@campaign)
    assert_select "turbo-frame#modal form[action=?][data-modal-submit] input[type=file][name=image]", campaign_handouts_path(@campaign)
    get new_campaign_question_path(@campaign)
    assert_select "turbo-frame#modal form[action=?][data-modal-submit] textarea[name=body]", campaign_questions_path(@campaign)

    post campaign_handouts_path(@campaign), params: { image: fixture_file_upload("door.png", "image/png") }, headers: { "Referer" => campaign_url(@campaign) }
    assert_redirected_to campaign_url(@campaign)
  end
end
