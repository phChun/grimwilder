require "test_helper"

# The campaign page (campaigns#show): an overview to read down (the pitch and
# its rules, the party, what looms, "Previously on…") with the table's chat
# beside it. Nobody rolls here: players roll on their sheets.
class CampaignPageTest < ActionDispatch::IntegrationTest
  setup { @campaign = campaigns(:bramblewood) }

  test "the GM's hero: the pitch, its facts, and the way to the table and the invite link" do
    @campaign.update!(pitch: "Toll-roads and a quietly failing accord.", party_is: [ "Wardens", "Outsiders" ], party_never: "Mercenaries",
      group_arc: "uncover the truth", setting: "The Bramble Marches")
    sign_in_as identities(:gwen)

    get campaign_path(@campaign)
    assert_select ".campaign-hero .eyebrow", "Campaign · You're the GM"
    assert_select "h1.campaign-hero__title", @campaign.name
    assert_select ".campaign-hero__pitch", "Toll-roads and a quietly failing accord."
    assert_select ".campaign-hero__facts dd", "Wardens, Outsiders"
    assert_select ".campaign-hero__facts dd", "Mercenaries"
    assert_select ".campaign-hero__facts dd", "Uncover the Truth"
    assert_select ".campaign-hero__facts dd", "The Bramble Marches"
    assert_select ".campaign-actions a.button--primary[href=?]", campaign_table_path(@campaign), "Open the GM table"
    assert_select ".campaign-actions button[data-clipboard-text-value=?]", join_url(@campaign.join_code), text: /Copy invite link/
    assert_select "#campaign-options" do
      assert_select "a[href=?]", edit_campaign_path(@campaign), "Campaign settings"
      assert_select "a[href=?]", campaign_play_sessions_path(@campaign), "History"
      assert_select "form[action=?] button", campaign_archive_path(@campaign), "Archive"
      assert_select "form[action=?] button", campaign_path(@campaign), "Delete campaign"
    end
    assert_select ".campaign-hero__rule[data-tip]", @campaign.rules_in_play.size
  end

  test "a GM with no pitch yet is asked for one; a player just gets their character" do
    sign_in_as identities(:gwen)
    get campaign_path(@campaign)
    assert_select ".campaign-hero__pitch--empty a[href=?]", edit_campaign_path(@campaign)
    assert_select ".campaign-hero__facts", 0

    sign_out
    sign_in_as identities(:pip)
    get campaign_path(@campaign)
    assert_select ".campaign-hero .eyebrow", "Campaign · GM Gwen · Playing Tibbs"
    assert_select ".campaign-hero__pitch", 0
    assert_select ".campaign-actions a.button--primary[href=?]", character_path(characters(:tibbs)), "Open my character"
    assert_select ".campaign-actions button[data-action*=copy]", 0, "no invite link for players"
  end

  test "a player with two characters here picks which to open" do
    moss = identities(:pip).characters.create!(name: "Moss", path: "Druid", brawn: 1, agility: 2, wits: 2, presence: 3, campaign: @campaign)
    sign_in_as identities(:pip)
    get campaign_path(@campaign)

    assert_select ".eyebrow", /Playing Tibbs and Moss/
    assert_select ".campaign-actions a.button--primary", 0
    assert_select ".campaign-actions details.go-menu" do
      assert_select "summary.button--primary", /Open my character/
      assert_select ".go-menu__item", 2
      assert_select ".go-menu__item[href=?]", character_path(moss), /Moss\s+Druid · level 1/
      assert_select ".go-menu__item[href=?]", character_path(characters(:tibbs))
    end
  end

  test "the party: a card per active character, a dashed one for a member still making theirs, and the fallen and retired below" do
    characters(:tibbs).update!(bloodied: true, marked_agility: true, conditions: [ "4d poisoned" ])
    characters(:bram).update!(status: "fallen", farewell: "Held the bridge.")
    @campaign.memberships.create!(identity: identities(:stranger), role: :player)
    sign_in_as identities(:pip)

    get campaign_path(@campaign)
    tibbs = "#party .hero-card:has(a[href='#{character_path(characters(:tibbs))}'])"
    assert_select "#{tibbs} .hero-card__name", "Tibbs"
    assert_select "#{tibbs} .hero-card__meta", "Rogue 1 · played by Pip"
    assert_select "#{tibbs} .pips--spark[aria-label=?]", "1 of 2 spark"
    assert_select "#{tibbs} .stat-tile", 4
    assert_select "#{tibbs} .stat-tile--marked .stat-tile__value", "3"
    assert_select "#{tibbs} .stat-tile--marked abbr[title=?]", "Agility (marked)"
    assert_select "#{tibbs} .hero-card__harm", "Bloodied · Agility marked · 4d poisoned"

    assert_select "#party .hero-card--empty .hero-card__name", "Stranger joined"

    characters(:tibbs).update!(path_title: "Night Hands")
    get campaign_path(@campaign)
    assert_select "#{tibbs} .hero-card__meta .path-title[title=?]", "Rogue", text: "Night Hands"
    assert_select "#party .hero-card", 2, "Tibbs and Stranger; Bram has fallen"
    assert_select "#fallen-and-retired .farewell-card--fallen" do
      assert_select ".farewell-card__status", /\AFallen · /
      assert_select "a.farewell-card__name[href=?]", character_path(characters(:bram)), "Bram"
      assert_select ".farewell-card__meta", "Fighter 1 · played by Gwen"
      assert_select ".farewell-card__words", "“Held the bridge.”"
    end
  end

  test "previously on: the last session's scenes and outcomes, and older sessions" do
    gwen = identities(:gwen)
    first = PlaySession.start!(@campaign, characters: [ characters(:tibbs) ], by: gwen)
    first.end!(by: gwen)
    second = PlaySession.start!(@campaign, characters: [ characters(:tibbs) ], by: gwen, recap: "The ferry burned.")
    scene = Scene.start!(second, title: "The ferryman's price", by: gwen, story_question: "Is he honest?")
    Roll.story!(campaign: @campaign, by: gwen, question: "Is he honest?")
    scene.end!(by: gwen)
    Scene.start!(second, title: "Road to the mill", by: gwen).end!(by: gwen)
    second.end!(by: gwen)
    PlaySession.start!(@campaign, characters: [ characters(:tibbs) ], by: gwen)
    sign_in_as identities(:pip)

    get campaign_path(@campaign)
    assert_select ".previously__title a[href=?]", campaign_play_session_path(@campaign, second), "Session 2"
    assert_select ".previously__meta", /2 scenes · 1 roll/
    assert_select ".previously__recap", "The ferry burned."
    assert_select ".previously__scenes li", 2
    assert_select ".previously__scenes li:first-child .previously__outcome", /\Astory roll · (perfect|messy|grim|disaster)\z/
    assert_select ".previously__quote", 0, "no best moments"
    assert_select ".older-sessions__number", "S1"
    assert_select ".older-sessions__all[href=?]", campaign_play_sessions_path(@campaign), "All 3 sessions"
  end

  test "what looms is for reading: the GM sees how many are hidden, and players roll on their sheets" do
    sign_in_as identities(:gwen)
    get campaign_path(@campaign)
    assert_select "#pools .pool-glance", 2, "the hidden ambush isn't listed"
    assert_select "#pools .pool-glance__hidden", /1 hidden pool, only you see it/
    assert_select "#rolls", 0
    assert_select ".fluid__rail.table-rail #table_feed", 1, "the chat sits beside the page for the GM too"

    sign_out
    sign_in_as identities(:pip)
    get campaign_path(@campaign)
    assert_select "#pools .pool-glance", 2
    assert_select "#pools .pool-row", 0, "no rolling here"
    assert_select "#pools a[href=?]", character_path(characters(:tibbs), anchor: "table-rolls"), "Roll from your sheet"
    assert_select "#rolls", 0, "the GM calls for rolls"
    assert_select ".table-rail #table_feed"
  end

  test "a player rolls the table's pools from their sheet, and comes back to it" do
    sign_in_as identities(:pip)
    get character_path(characters(:tibbs))
    brawl = "#table-rolls ##{dom_id(pools(:brawl))}"
    assert_select "#table-rolls .pool-row", 2
    assert_select "#{brawl} .badge--push", "Nothing dropped: push?"
    assert_select "#{brawl} details.pool-row__more form[action=?]", campaign_pool_push_path(@campaign, pools(:brawl))
    assert_select "#table-rolls #rolls", 0

    post campaign_pool_roll_path(@campaign, pools(:brawl)), headers: { "HTTP_REFERER" => character_url(characters(:tibbs)) }
    assert_redirected_to character_path(characters(:tibbs), anchor: "table-rolls")

    get character_path(characters(:bram))
    assert_select "#table-rolls", 0, "not on someone else's sheet"
  end

  test "a player can leave but not reach settings, and kept crucibles hide until there are some" do
    sign_in_as identities(:pip)

    get campaign_path(@campaign)
    assert_select "a[href=?]", edit_campaign_path(@campaign), 0, "settings are the GM's"
    assert_select "#campaign-options" do
      assert_select "form[action=?] button", campaign_membership_path(@campaign, memberships(:pip_player)), "Leave campaign"
      assert_select "a[href=?]", campaign_journal_path(@campaign, memberships(:pip_player)), "My journal"
      assert_select "form[action=?]", campaign_archive_path(@campaign), 0
      assert_select "form[action=?]", campaign_path(@campaign), 0
    end
    assert_select "[data-controller=kept-crucibles][hidden] button[data-action=?]", "kept-crucibles#clear", "Clear"
  end

  test "the GM sets the pitch in settings; players can't open them" do
    sign_in_as identities(:gwen)
    get edit_campaign_path(@campaign)
    assert_select "form[action=?] input[name='campaign[party_is][]']", campaign_path(@campaign), 2
    assert_select "#settings form[action=?]", campaign_join_code_path(@campaign)
    assert_select "#settings form[action=?] button", campaign_path(@campaign), "Delete campaign"

    patch campaign_path(@campaign), params: { campaign: { name: "Bramblewood", pitch: " Drowned villages. ", party_is: [ "Wardens", "", "Outsiders", "Extra" ], group_arc: "uncover the truth" } }
    assert_redirected_to campaign_path(@campaign)
    @campaign.reload
    assert_equal [ "Drowned villages.", %w[ Wardens Outsiders ], "uncover the truth" ], [ @campaign.pitch, @campaign.party_is, @campaign.group_arc ]

    patch campaign_path(@campaign), params: { campaign: { name: "", pitch: "x" * 201 } }
    assert_response :unprocessable_entity
    assert_select ".form-error", /Name can't be blank.*Pitch is too long/
    assert_select ".toasts .toast .toast__message", "That didn't save. Check the form for what to fix."

    sign_out
    sign_in_as identities(:pip)
    get edit_campaign_path(@campaign)
    assert_response :forbidden

    patch campaign_path(@campaign), params: { campaign: { pitch: "Mine now" } }
    assert_response :forbidden
  end

  test "a character's owner marks them fallen or retired" do
    sign_in_as identities(:pip)
    patch character_path(characters(:tibbs)), params: { character: { status: "retired" } }
    assert characters(:tibbs).reload.retired?
    assert_nil memberships(:pip_player).seated_character, "a retired character isn't who you play"

    patch character_path(characters(:tibbs)), params: { character: { status: "vanished" } }
    assert_response :unprocessable_entity
  end

  test "New pool is a menu of the kinds, each opening its own form in the modal; one that doesn't save shows its error there" do
    sign_in_as identities(:gwen)

    get campaign_table_path(@campaign)
    assert_select "details#pool-new[data-controller=menu] .pool-new__panel[data-menu-target=panel]" do
      assert_select "a.pool-new__kind[data-turbo-frame=modal][data-action='menu#close']", Pool::KINDS.size
      assert_select "a[href=?]", new_campaign_pool_path(@campaign, kind: "timer"), /Timer\s*Events unfolding in the background/
    end
    assert_select "details.pool-card__more[data-controller=menu] .pool-card__menu[data-menu-target=panel]", minimum: 1

    get new_campaign_pool_path(@campaign, kind: "task")
    assert_select "turbo-frame#modal h1", "New task pool"
    assert_select "turbo-frame#modal form.pool-form.pool-form--task[data-modal-submit][data-controller=bestiary-picker]" do
      assert_select "input[type=hidden][name='pool[kind]'][value=task]"
      assert_select "input[name='pool[starting_size]'][value='4']"
      assert_select "[data-controller=size-presets] input[type=radio][data-size-presets-target=preset]", 4
      assert_select "input[name='pool[phases_text]']"
      assert_select "input[name='pool[traits][]']", ChallengeDetails::TRAIT_COUNT
      assert_select "input[name='pool[tick]'][type=checkbox]"
    end

    get new_campaign_pool_path(@campaign, kind: "resource")
    assert_select "turbo-frame#modal h1", "New resource pool"
    assert_select "turbo-frame#modal form.pool-form" do
      assert_select "input[type=hidden][name='pool[kind]'][value=resource]"
      assert_select "input[name='pool[name]'][placeholder=Torches]"
      assert_select "[data-controller=bestiary-picker], input[name='pool[traits][]'], input[name='pool[phases_text]'], input[name='pool[tick]'][type=checkbox]", 0
    end

    get new_campaign_pool_path(@campaign, kind: "nonsense")
    assert_select "turbo-frame#modal h1", "New task pool"

    post campaign_pools_path(@campaign), params: { pool: { name: "", kind: "timer", starting_size: 4 } }
    assert_response :unprocessable_entity
    assert_select "turbo-frame#modal h1", "New timer pool"
    assert_select "turbo-frame#modal .form-error", /Name can't be blank/
  end

  test "a crucible embeds in the table's frame" do
    get crucible_path("gm", embed: 1)
    assert_response :success
    assert_select "turbo-frame#crucible [data-controller=crucible][data-crucible-key-value=gm]"
    assert_select "turbo-frame#crucible [data-crucible-target=table]", 2

    get crucible_path("gm")
    assert_select "turbo-frame#crucible", count: 0
    assert_select "h1", "GM crucible"
  end

  test "a campaign card opens your screen, and each screen links back to the campaign page" do
    sign_in_as identities(:gwen)
    get campaigns_path
    assert_select ".tool-card[href=?]", campaign_play_path(@campaign)
    get campaign_play_path(@campaign)
    assert_redirected_to campaign_table_path(@campaign)
    follow_redirect!
    assert_select ".scene-bar__status a[href=?]", campaign_path(@campaign), "Campaign page"

    sign_out
    sign_in_as identities(:pip)
    get campaign_play_path(@campaign)
    assert_redirected_to character_path(characters(:tibbs))
    follow_redirect!
    assert_select ".identity__line a.identity__campaign[href=?]", campaign_path(@campaign), @campaign.name
  end
end
