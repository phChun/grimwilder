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
    assert_select ".table-rail__dock button[data-action='chat-bar#toggleJournals']", /Journal/
    assert_select ".table-rail__dock a[href=?][data-turbo-frame=modal]", new_campaign_custom_roll_path(@campaign)
    assert_select ".table-rail__tool--gm", 0
    assert_select ".table-rail__dock button[data-journal-src=?]", campaign_journal_drawer_path(@campaign)
    assert_select ".table-rail__drawer turbo-frame#journal_drawer"

    sign_out
    sign_in_as @gwen
    get campaign_table_path(@campaign)
    assert_select ".table-rail__dock button", /Journals/
    assert_select ".table-rail__dock a.table-rail__tool--gm[href=?][data-turbo-frame=modal]", new_campaign_handout_path(@campaign)
    assert_select ".table-rail__dock a.table-rail__tool--gm[href=?][data-turbo-frame=modal]", new_campaign_question_path(@campaign)
    # Each icon says what it does on hover, in place of a plain title.
    assert_select ".table-rail__dock a[data-tip=?]", "Poll: ask the players; only you see the answers"
    assert_select ".table-rail__dock [data-tip][title]", 0
    # Classic still shares from the GM table's fold.
    assert_select "#share .gm-section__title", /Share with the table/
    assert_select "#share form", minimum: 2
  end

  test "in Classic, the rail has Roll dice for the Dice view, in the composer's place" do
    sign_in_as @pip
    get campaign_path(@campaign)
    assert_select ".table-rail__roll a.button--roll[href=?][data-turbo-frame=modal]", new_campaign_custom_roll_path(@campaign), /Roll dice/
    assert_select ".feed__filter-select option[value=dice]"
  end

  test "in Compact the GM table keeps only the polls, since sharing is in the bar" do
    @gwen.update!(layout: "compact")
    sign_in_as @gwen
    get campaign_table_path(@campaign)
    assert_select "#share .gm-section__title", /Polls/
    assert_select "#share form", 0
    assert_select "#share #table_questions"
    assert_select "#share .share__none", /No polls yet/
  end

  test "the journal drawer: a player's own journals, every character's for the GM, and on a sheet only that character's" do
    tibbs = characters(:tibbs)
    tibbs.journal.write!(@campaign.memberships.find_by!(identity: @pip), title: "The bell", body: "It rang twice.")

    sign_in_as @pip
    get campaign_journal_drawer_path(@campaign)
    assert_select "turbo-frame#journal_drawer[target=_top]" do
      assert_select ".journal-drawer__journal", 1
      assert_select ".journal-drawer__name", /#{tibbs.name}/
      assert_select ".journal-page__title", "The bell"
    end

    sign_out
    sign_in_as @gwen
    get campaign_journal_drawer_path(@campaign)
    assert_select ".journal-drawer__journal", @campaign.characters.played.count, "the GM's own Bram's too"
    assert_select ".journal-drawer__journal[open]", 1, "one open at a time"

    get campaign_journal_drawer_path(@campaign, character_id: characters(:bram).id)
    assert_select ".journal-drawer__journal", 1
    assert_select ".journal-drawer__name", /Bram/

    sign_out
    sign_in_as @pip
    get campaign_journal_drawer_path(@campaign, character_id: characters(:bram).id)
    assert_select ".journal-drawer__journal", 0, "nobody else's"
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

class ChatBarPlayingTest < ActionDispatch::IntegrationTest
  setup do
    @campaign = campaigns(:bramblewood)
    @gwen, @pip = identities(:gwen), identities(:pip)
    @tibbs, @bram = characters(:tibbs), characters(:bram)
  end

  test "a player with two characters here swaps between their sheets, and the sheet picks who speaks" do
    sign_in_as @pip
    get character_path(@tibbs)
    assert_select ".table-rail__playing", 0, "one character: nothing to swap"

    moss = @pip.characters.create!(name: "Moss", path: "Druid", brawn: 1, agility: 2, wits: 2, presence: 3, campaign: @campaign)
    get character_path(@tibbs)
    assert_select ".table-rail__playing" do
      assert_select "a.playing-face[href=?][aria-current=page]", character_path(@tibbs)
      assert_select "a.playing-face[href=?]:not([aria-current])", character_path(moss)
      assert_select ".playing-face--gm", 0
    end
    assert_select ".composer__voices.composer__voices--sheet input[name=character_id][value=?][checked]", @tibbs.id.to_s

    get campaign_path(@campaign)
    assert_select ".table-rail__playing a.playing-face", 2
    assert_select ".table-rail__playing [aria-current]", 0
    assert_select ".composer__voices--sheet", 0, "off a sheet, the composer still picks"
  end

  test "a GM who plays a character has a GM face and theirs, and can speak as them" do
    sign_in_as @gwen
    get campaign_table_path(@campaign)
    assert_select ".table-rail__playing" do
      assert_select "a.playing-face--gm[href=?][aria-current=page]", campaign_table_path(@campaign)
      assert_select "a.playing-face[href=?]:not([aria-current])", character_path(@bram)
    end
    assert_select ".composer input[name=voice][value=narration][checked]"
    assert_select ".composer input[name=voice][value=?]", "character-#{@bram.id}", 0
    assert_select ".composer a.composer__voice-link[href=?]", character_path(@bram) # As Bram opens the player view

    get character_path(@bram)
    assert_select ".table-rail__playing a.playing-face[href=?][aria-current=page]", character_path(@bram)
    # The player view: Bram speaks, with a player's tools and none of the GM's.
    assert_select ".composer input[type=hidden][name=voice][value=?]", "character-#{@bram.id}"
    assert_select ".composer input[name=voice][value=narration]", 0
    assert_select ".table-rail__tool--gm", 0
    assert_select ".table-rail__dock button[data-action='chat-bar#toggleJournals'][data-journal-src=?]", campaign_journal_drawer_path(@campaign, character_id: @bram.id), /Journal/, "Bram's journal only"
    assert_select ".table-rail__dock a[href=?]", new_campaign_custom_roll_path(@campaign)
    assert_select ".feed__filter-select option[value=story][data-placeholder=?]", "What does Bram say?"

    post campaign_messages_path(@campaign), params: { context: "story", voice: "character-#{@bram.id}", body: "Steady, all." }, as: :turbo_stream
    message = @campaign.messages.last
    assert_equal [ "in_character", @bram, "Bram" ], [ message.kind, message.character, message.name ]

    assert_no_difference -> { Message.count } do
      post campaign_messages_path(@campaign), params: { context: "story", voice: "character-#{@tibbs.id}", body: "Not mine." }, as: :turbo_stream
    end
    assert_response :not_found
  end
end
