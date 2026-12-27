require "test_helper"

# The GM table (campaigns/tables#show): the scene and suspense, the party,
# pools as cards, the crucible and the table's rail. GM only.
class TablesTest < ActionDispatch::IntegrationTest
  setup { @campaign = campaigns(:bramblewood) }

  test "only the GM gets the table" do
    sign_in_as identities(:pip)
    get campaign_table_path(@campaign)
    assert_response :forbidden

    sign_out
    sign_in_as identities(:stranger)
    get campaign_table_path(@campaign)
    assert_response :not_found
  end

  test "the scene, suspense and the party" do
    session = PlaySession.start!(@campaign, characters: [ characters(:tibbs) ], by: identities(:gwen))
    Scene.start!(session, title: "The mill fire", by: identities(:gwen))
    characters(:tibbs).update!(bloodied: true, marked_agility: true, conditions: [ "4d poisoned" ])
    @campaign.memberships.create!(identity: identities(:stranger), role: :player)
    sign_in_as identities(:gwen)

    get campaign_table_path(@campaign)
    assert_response :success
    assert_select ".tabs__link[aria-current=page]", "Table"
    assert_select ".live-banner", 0, "already at the table"

    assert_select ".scene-bar__status", /Session 1 · live · Scene 1 of 1/
    assert_select "h1.scene-bar__title", "The mill fire"
    assert_select ".scene-bar__actions a", text: /Story roll|Montage|Quarrel/, count: 0
    assert_select "details#rolls summary", "Rolls"
    assert_select "#rolls .rolls__kinds input[name=roll_kind]", 3
    assert_select "#rolls form[action=?]", campaign_story_rolls_path(@campaign)
    assert_select "#rolls form[action=?]", campaign_montages_path(@campaign)
    assert_select "#rolls form[action=?]", campaign_quarrels_path(@campaign)
    assert_select ".scene-bar__actions a[href=?]", new_campaign_play_session_ending_path(@campaign, session), "End session"

    assert_select ".scene-bar__actions .scene-bar__group--suspense > .tally--suspense[aria-label=?]", "Suspense, players can see it"
    assert_select "#table .tally--suspense", 0, "suspense sits with the session controls, not the party"
    assert_select ".tally--suspense .pips", 0, "just the count"
    assert_select ".tally--suspense .tally__count", "0 suspense left" # session 1 adds none
    assert_select ".tally--suspense button[aria-label=?][disabled]", "Spend 1 suspense (prompts an impact move)", text: "−"
    assert_select ".tally--suspense button[aria-label=?]", "Gain 1 suspense", text: "+"
    assert_select "aside.gm-view__side > .table-rail + section#kept_crucibles.side-card[data-turbo-permanent][hidden]", 1, "under the chat, as on the campaign page"
    # Suspense, then GM move, the scene, the session (CSS puts suspense first; Compact groups and divides them).
    assert_select ".scene-bar__group--moves > a.button--ghost[href=?][data-turbo-frame=modal]", new_campaign_gm_move_path(@campaign), "GM move"
    assert_select ".scene-bar__group--moves > a", 1, "the roll buttons are Compact's"
    assert_equal [ "Cut to new scene", "Edit Adventure", "End session" ], css_select(".scene-bar__group--scene > a").map { it.text.strip }
    assert_select "a", { text: "Copy for an AI", count: 0 }

    assert_select ".party-card a[href=?]", character_path(characters(:tibbs)), characters(:tibbs).name
    assert_select ".party-card__harm", "Bloodied · Agility marked · 4d poisoned"
    assert_select ".party-card__currency", "Spark 1 · Thread 3" # Mastermind: 3 thread a session
    assert_select ".party-card--empty .party-card__name", "Stranger"
    assert_select ".party-card--empty .party-card__meta", "Making a character"
  end

  test "pools are cards: hidden ones are dashed purple with Reveal, and the last roll shows its dice" do
    # The fixture's "5 minutes ago" is from when fixtures loaded, which can be over 30s ago by now.
    pools(:brawl).update_columns(last_rolled_at: 5.minutes.ago)
    sign_in_as identities(:gwen)
    get campaign_table_path(@campaign)

    assert_select "#pools .pool-card", 3
    ambush = "##{dom_id(pools(:ambush))}"
    assert_select "#{ambush}.pool-card--hidden .pool-card__meta", "Timer · hidden from players"
    assert_select "#{ambush} .pool-card__meta svg.icon--eye-off"
    assert_select "#{ambush} button.button--suspense", "Roll 4d"
    assert_select "#{ambush} button", "Reveal"
    assert_select "#{ambush} .pool-track--hidden .pool-track__segment--full", 4

    brawl = "##{dom_id(pools(:brawl))}"
    assert_select "#{brawl} .pool-card__dice .die", 4
    assert_select "#{brawl} .pool-card__change", /4d → 4d · 5 minutes ago · nothing dropped/
    assert_select "#{brawl} button.button--primary", "Roll 4d"
    assert_select "#{brawl} summary[aria-label=?]", "More for Barroom brawl"
    assert_select "#{brawl} .pool-card__menu button", "Push (take a mark)"

    patch campaign_pool_path(@campaign, pools(:ambush)), params: { pool: { hidden: false } }
    assert_redirected_to campaign_table_path(@campaign, anchor: dom_id(pools(:ambush)))
    assert_not pools(:ambush).reload.hidden?
  end

  test "an empty resource pool says so and offers a restock" do
    food = @campaign.pools.create!(name: "Food supplies", kind: "resource", starting_size: 4)
    food.update!(size: 0, last_action: "rolled", last_dice: [ 1, 2 ], last_dropped: 2, last_rolled_at: 20.minutes.ago)
    sign_in_as identities(:gwen)

    get campaign_table_path(@campaign)
    card = "##{dom_id(food)}"
    assert_select "#{card}.pool-card--empty .pool-card__outcome", "All gone."
    assert_select "#{card} .pool-card__meta", "Resource · ran out 20 minutes ago"
    assert_select "#{card} button", "Restock to 4d"

    post campaign_pool_reset_path(@campaign, food)
    assert_equal 4, food.reload.size
  end

  test "cut to a new scene: end this one in a modal, then start the next in another" do
    session = PlaySession.start!(@campaign, characters: [ characters(:tibbs) ], by: identities(:gwen))
    scene = Scene.start!(session, title: "The mill fire", by: identities(:gwen))
    sign_in_as identities(:gwen)

    get campaign_table_path(@campaign)
    assert_select ".scene-bar a[href=?][data-turbo-frame=modal]", new_campaign_scene_ending_path(@campaign, scene, then: "new_scene"), "Cut to new scene"
    get new_campaign_scene_ending_path(@campaign, scene, then: "new_scene")
    assert_select "turbo-frame#modal form[action=?][data-turbo-frame=_top]", campaign_scene_ending_path(@campaign, scene) do
      assert_select "input[type=hidden][name=then][value=new_scene]"
      assert_select "button[type=submit]", "End it and start the next scene"
    end

    # A montage called from the modal stays in it, and comes back to ending the scene.
    montage = new_campaign_montage_path(@campaign, then: "end_scene", scene: "The mill fire", cut: 1)
    assert_select "turbo-frame#modal a[href=?]:not([data-turbo-frame])", montage, "Call for a montage"
    get montage
    assert_select "turbo-frame#modal form[action=?][data-modal-stay]:not([data-turbo-frame])", campaign_montages_path(@campaign) do
      assert_select "input[type=hidden][name=then][value=end_scene]"
      assert_select "input[type=hidden][name=cut][value='1']"
    end
    post campaign_montages_path(@campaign), params: { then: "end_scene", cut: "1", scene: "The mill fire", participants: { characters(:tibbs).id => { in: "1" } } }
    assert_redirected_to new_campaign_scene_ending_path(@campaign, scene, then: "new_scene")
    follow_redirect!
    assert_select "turbo-frame#modal a[href=?]", new_campaign_scene_ending_path(@campaign, scene, then: "new_scene"), "Check again"
    assert_select "a", { text: "Call for a montage", count: 0 }, "one montage at a time"

    post campaign_scene_ending_path(@campaign, scene), params: { then: "new_scene" }
    assert_redirected_to campaign_table_path(@campaign, anchor: "roll-log")
    assert_not scene.reload.open?
    follow_redirect!
    assert_select "[data-controller=modal-opener][data-modal-opener-url-value=?]", new_campaign_scene_path(@campaign)
  end

  test "the rail has the feed, the composer and a note box" do
    @campaign.messages.create!(identity: identities(:pip), body: "Ready.")
    sign_in_as identities(:gwen)

    get campaign_table_path(@campaign)
    assert_select ".table-rail #table_feed"
    assert_equal [ "Narrate", "As NPC", "As Bram" ], css_select(".table-rail .composer .choice-button__text").map(&:text), "and the GM's own character"
    assert_select ".table-rail #table_feed .chat-line__body", "Ready."
    assert_select "details#crucibles summary .gm-section__title", "Crucible"
    assert_select "details#crucibles turbo-frame#crucible[loading=lazy]"
  end

  test "a party card says what a character still has to pick" do
    tibbs = characters(:tibbs) # level 1, one talent, no Expertise skills picked
    tibbs.update!(level: 2)
    sign_in_as identities(:gwen)
    get campaign_table_path(@campaign)
    picks = ".party-card__picks:has(summary[aria-label^='#{tibbs.name}'])"
    assert_select "#{picks} summary", /2/
    assert_select "#{picks} li", 2
    assert_select "#{picks} li", "1 talent"
    assert_select "#{picks} li", "3 skills (Expertise)"

    tibbs.update!(level: 1)
    tibbs.choose_for_talent!("expertise", "skills" => %w[ charm stealth network ])
    get campaign_table_path(@campaign)
    assert_select ".party-card__picks li", text: /Expertise/, count: 0
  end

  test "under Rest resets, the Reset form lets the GM pick conditions that fade" do
    @campaign.update!(optional_rules: %w[ rest_resets ])
    characters(:tibbs).update!(conditions: [ "cursed" ])
    sign_in_as identities(:gwen)
    get campaign_table_path(@campaign)
    assert_select "a[href=?]", new_campaign_rest_reset_path(@campaign), text: "Reset"

    get new_campaign_rest_reset_path(@campaign)
    assert_select "input[type=checkbox][name='clear[]']:not([checked])"
    post campaign_rest_reset_path(@campaign), params: { clear: [ "#{characters(:tibbs).id}:0" ] }
    assert_empty characters(:tibbs).reload.conditions
  end

  test "Wealth: the owner adds 2d of Coins from the sheet" do
    @campaign.update!(optional_rules: %w[ wealth ])
    tibbs = characters(:tibbs)
    sign_in_as identities(:pip)
    get character_path(tibbs)
    assert_select ".rule-pools form[action=?] button", character_coins_path(tibbs), text: "+2d Coins: carousing"

    post character_coins_path(tibbs)
    assert_equal 6, tibbs.talent_pools.find_by!(use_key: "rule/coins").size
  end

  test "the GM plans scenes inline, then starts one, adjusted, and the story roll opens with its question" do
    sign_in_as identities(:gwen)
    get campaign_plan_path(@campaign)
    adventure = @campaign.reload.adventure
    assert_redirected_to adventure_path(adventure)
    assert_equal [ @campaign.name, identities(:gwen) ], [ adventure.title, adventure.identity ]

    get adventure_path(adventure)
    assert_select ".page-header .eyebrow a[href=?]", campaign_table_path(@campaign), @campaign.name
    assert_select "form[action=?]", adventure_run_path(adventure), 0, "a campaign's plan isn't run again"
    assert_select ".adventure-tabs__link", { text: "Characters 0", count: 0 }, "a campaign's copy has its characters at the table"
    get adventure_path(adventure, group: "none")
    assert_select "#scene_group_title", "Scenes"
    assert_select ".scene-cards turbo-frame#new_scene_plan_top a[href=?]", new_adventure_scene_path(adventure), /Add a scene/
    get adventure_path(adventure, tab: "groups")
    assert_select ".arrange a.add-card[href=?]", new_adventure_group_path(adventure), /Add a chapter/

    get new_adventure_scene_path(adventure)
    assert_select "turbo-frame#new_scene_plan_top form[action=?][data-turbo-frame=_top]", adventure_scenes_path(adventure) do
      assert_select "input[name='scene_plan[story_question]']"
      assert_select "textarea[name='scene_plan[opening]']"
      assert_select "select[name='scene_plan[crucible_keys][]']", ScenePlan::CRUCIBLE_LIMIT
      assert_select "select[name='scene_plan[spotlight]'] option[value=montage]", "Montage"
      assert_select "select[name='scene_plan[gm_moves][0][move]'] optgroup[label='Suspense moves'] option[value=foreshadow]", "Foreshadow"
      assert_select "input[name='scene_plan[gm_moves][2][note]']"
      assert_select ".scene-plan-form__actions input[type=submit][value='Add scene'] + a.button--danger[href=?][data-turbo-frame=new_scene_plan_top]", adventure_path(adventure, group: "none"), text: "Cancel"
    end

    post adventure_scenes_path(adventure), params: { scene_plan: { title: "The bridge at Mirefall", opening: "The planks give way.", notes: "Toll-keepers want a bribe.",
      story_question: "Is the bridge guarded?", spotlight: "montage", crucible_keys: [ "", Crucible.all.first.key, "no-such-crucible" ],
      gm_moves: { "0" => { move: "foreshadow", note: "The planks creak." }, "1" => { move: "", note: "" }, "2" => { move: "hit_hard", note: "" } } } }
    plan = @campaign.scene_plans.sole
    assert_redirected_to adventure_path(adventure, group: "none", anchor: "scene_plan_#{plan.id}")
    assert_equal [ "The planks give way.", [ Crucible.all.first.key ], "montage" ], [ plan.opening, plan.crucible_keys, plan.spotlight ]
    get adventure_path(adventure, group: "none")
    assert_select "##{ActionView::RecordIdentifier.dom_id(plan)} .chip--spotlight", "Spotlight: Montage"
    assert_equal [ { "move" => "foreshadow", "note" => "The planks creak." }, { "move" => "hit_hard" } ], plan.gm_moves
    assert_select "##{ActionView::RecordIdentifier.dom_id(plan)} .gm-moves__item", 2
    assert_select "##{ActionView::RecordIdentifier.dom_id(plan)} .chip--gm-move-impact", /Hit Hard/
    post adventure_scenes_path(adventure), params: { scene_plan: { title: " " } }
    assert_response :unprocessable_entity
    assert_select "turbo-frame#new_scene_plan_top .form-error"

    PlaySession.start!(@campaign, characters: [ characters(:tibbs) ], by: identities(:gwen))
    get new_campaign_scene_path(@campaign)
    # Picking a card only picks it: the scene shows in full beside the grid, with Start there.
    assert_select ".scene-grid label.scene-pick" do
      assert_select "input.scene-pick__radio[type=radio][name=scene_pick][value=?][checked]", plan.id.to_s
      assert_select ".scene-pick__name", "The bridge at Mirefall"
      assert_select ".scene-pick__question", "Story roll: Is the bridge guarded?"
      assert_select ".chip--spotlight", "Spotlight: Montage"
    end
    assert_select ".scene-grid form", 0, "nothing in the grid starts a scene"
    assert_select ".scene-detail.scene-detail--shown[data-plan=?]", plan.id.to_s do
      assert_select ".scene-detail__title", "The bridge at Mirefall"
      assert_select ".scene-plans__opening", /The planks give way/
      assert_select ".scene-plans__notes", "Toll-keepers want a bribe."
      assert_select ".gm-moves__item", 2
      assert_select "form[action=?][data-turbo-frame=_top] button.button--primary[aria-label=?]", campaign_scenes_path(@campaign), "Start The bridge at Mirefall", "Start this scene"
      assert_select "input[type=hidden][name=as_written][value='1']"
      assert_select "a[href=?][aria-label=?]", new_campaign_scene_path(@campaign, plan: plan.id, anchor: "scene_title"), "Adjust The bridge at Mirefall first", "Adjust first"
    end
    assert_select ".scene-picker form.scene-grid__quick[action=?][data-turbo-frame=_top]", campaign_scenes_path(@campaign) do
      assert_select "input[name=title][required]"
      assert_select "button[type=submit]", "Start"
    end
    assert_select "input#scene_title", 0, "the whole form waits for Adjust first"

    get new_campaign_scene_path(@campaign, plan: plan.id)
    assert_select "input#scene_title[value=?]", "The bridge at Mirefall"
    assert_select "textarea#scene_notes", "Toll-keepers want a bribe."
    assert_select "input#scene_story_question[value=?]", "Is the bridge guarded?"
    assert_select "input[name=odds]", 0, "the odds are picked in the story roll"

    post campaign_scenes_path(@campaign), params: { scene_plan_id: plan.id, title: "The bridge at Mirefall", notes: "Toll-keepers want a bribe.", story_question: "Is the bridge watched?" }
    scene = @campaign.reload.current_scene
    assert_equal [ "The bridge at Mirefall", "Toll-keepers want a bribe.", "Is the bridge watched?", scene ], [ scene.title, scene.notes, scene.story_question, plan.reload.scene ]
    assert_nil scene.opening_roll, "nothing's rolled until the GM rolls it"
    assert_empty @campaign.scene_plans.unplayed, "a plan once played is marked played"

    follow_redirect!
    story = new_campaign_story_roll_path(@campaign, question: "Is the bridge watched?")
    assert_select "[data-controller=modal-opener][data-modal-opener-url-value=?]", story
    assert_select ".scene-bar__question a[href=?][data-turbo-frame=modal]", story, "Roll it"
    assert_select ".scene-bar__notes .scene-plans__opening", /The planks give way/
    assert_select ".scene-bar__notes .scene-plans__crucibles a[href=?]", crucible_path(Crucible.all.first.key)
    assert_select ".scene-bar__notes .gm-moves__item", 2
    assert_select ".scene-bar__notes .gm-moves__item a.chip--gm-move[title=?]", "Make this move: #{Grimwild.gm_move("foreshadow")["summary"]} (pg. 100)", text: /Foreshadow/
    assert_select ".scene-bar__notes .gm-moves__note", "The planks creak."
    assert_select ".scene-bar__notes .spotlight-card" do
      assert_select ".spotlight-card__title", /How this works: Montage/
      assert_select ".spotlight-card__pages", "pg. 17"
      assert_select ".spotlight-card__action a[href=?][data-turbo-frame=modal]", new_campaign_montage_path(@campaign), "Call a montage"
    end
    get campaign_table_path(@campaign)
    assert_select "[data-controller=modal-opener]", 0, "it opens once"

    get story
    assert_select "turbo-frame#modal form.story-roll[action=?][data-turbo-frame=_top]", campaign_story_rolls_path(@campaign) do
      assert_select "input#modal_story_question[value=?]", "Is the bridge watched?"
      assert_select "input[name=odds][value='2'][checked]"
      assert_select "select#modal_story_character option", 3, "no one in particular, Tibbs or Bram"
    end

    post campaign_story_rolls_path(@campaign), params: { question: "Is the bridge watched?", odds: "3" }
    assert_equal [ 3, "Is the bridge watched?" ], [ scene.reload.opening_roll.stat_dice, scene.opening_roll.question ]
    get campaign_table_path(@campaign)
    assert_select ".scene-bar__question", 0, "rolled, so it's gone from the bar"
  end

  test "the GM plans parts and moves scenes through the outline; starting a scene offers each part's scenes, then the rest" do
    sign_in_as identities(:gwen)
    adventure = @campaign.adventure!
    get new_adventure_group_path(adventure)
    assert_select "form[action=?]", adventure_groups_path(adventure) do
      assert_select "input[type=submit][value='Add chapter']"
      assert_select "a.button[href=?]", adventure_path(adventure), "Cancel"
    end
    post adventure_groups_path(adventure), params: { scene_collection: { title: "The castle", notes: "The baron is away." } }
    castle = @campaign.scene_collections.sole
    assert_redirected_to adventure_path(adventure, group: castle.id)

    get adventure_path(adventure, group: castle.id)
    assert_select ".scene-group .eyebrow", "Chapter 1"
    assert_select ".scene-group__head a[href=?]", edit_adventure_group_path(adventure, castle), "Edit"
    assert_select ".scene-group__notes", "The baron is away."
    assert_select "turbo-frame#new_scene_plan_#{castle.id} a[href=?]", new_adventure_scene_path(adventure, group: castle.id)
    get new_adventure_scene_path(adventure, group: castle.id)
    assert_select "turbo-frame#new_scene_plan_#{castle.id} select[name='scene_plan[scene_collection_id]'] option[selected][value=?]", castle.id.to_s, "The castle"

    post adventure_scenes_path(adventure), params: { scene_plan: { title: "The gatehouse", scene_collection_id: castle.id, story_question: "Are they expected?" } }
    post adventure_scenes_path(adventure), params: { scene_plan: { title: "A storm rolls in" } }
    gatehouse, storm = @campaign.scene_plans.ordered.to_a
    assert_equal [ castle, nil ], [ gatehouse.scene_collection, storm.scene_collection ]

    # Tabs: Overview, Chapters, each chapter's, then the scenes in none. Numbers run on through the whole adventure.
    get adventure_path(adventure, group: castle.id)
    assert_equal [ "Overview", "Chapters", "The castle 1", "Other scenes 1" ], css_select(".adventure-tabs__link").map { _1.text.squish }
    assert_select ".scene-card__title", "Scene 2: The gatehouse"
    assert_equal %w[ Edit Remove ], css_select("##{dom_id(gatehouse)} .scene-card__foot .button").map { _1.text.strip } - [ "Add a challenge" ]
    assert_select "##{dom_id(gatehouse)} .scene-row__moves form[action=?] button[aria-label=?][disabled]", adventure_scene_move_path(adventure, gatehouse), "Move The gatehouse earlier"
    post adventure_scene_move_path(adventure, gatehouse), params: { direction: "down", return_to: "group" }
    assert_redirected_to adventure_path(adventure, group: castle.id, anchor: dom_id(gatehouse))

    # Chapters: the order of everything, and moving a scene to another chapter (to its end).
    get adventure_path(adventure, tab: "groups")
    assert_select "##{dom_id(storm, :arrange)} form[action=?] button[aria-label=?][disabled]", adventure_scene_move_path(adventure, storm), "Move A storm rolls in earlier"
    assert_select "##{dom_id(storm, :arrange)} details form[action=?] button", adventure_scene_path(adventure, storm), "The castle"
    patch adventure_scene_path(adventure, storm), params: { scene_plan: { scene_collection_id: castle.id }, return_to: "groups" }
    assert_redirected_to adventure_path(adventure, tab: "groups", anchor: dom_id(storm, :arrange))
    assert_equal [ castle, [ gatehouse, storm ] ], [ storm.reload.scene_collection, castle.scene_plans.ordered.to_a ]
    post adventure_scene_move_path(adventure, storm), params: { direction: "up" }
    assert_redirected_to adventure_path(adventure, tab: "groups", anchor: dom_id(storm, :arrange))
    assert_equal [ storm, gatehouse ], castle.scene_plans.ordered.to_a
    post adventure_scene_move_path(adventure, storm), params: { direction: "up" }
    assert_equal [ storm, gatehouse ], castle.scene_plans.ordered.to_a, "the first stays first"
    post adventure_scene_move_path(adventure, storm), params: { direction: "down" }
    assert_equal [ gatehouse, storm ], castle.scene_plans.ordered.to_a

    # The edit form can move it too, sending only its group.
    patch adventure_scene_path(adventure, storm), params: { scene_plan: { scene_collection_id: "" } }
    assert_nil storm.reload.scene_collection

    get new_campaign_play_session_path(@campaign)
    assert_select "input[name=scene_collection_id]", 0, "a session doesn't pick a collection"
    post campaign_play_sessions_path(@campaign), params: { character_ids: [ characters(:tibbs).id ] }
    session = @campaign.reload.current_session
    assert_equal [ [ castle, [ gatehouse ] ], [ nil, [ storm ] ] ], session.scene_choices

    get new_campaign_scene_path(@campaign)
    assert_select "select[name='play_session[scene_collection_id]']", 0
    assert_equal [ "The castle", "Other scenes" ], css_select(".scene-grid__title").map { _1.text.squish }

    # Started as written: its title, notes and story question, which opens the story roll.
    post campaign_scenes_path(@campaign), params: { scene_plan_id: gatehouse.id, as_written: "1" }
    scene = @campaign.reload.current_scene
    assert_equal [ "The gatehouse", scene, "Are they expected?" ], [ scene.title, gatehouse.reload.scene, scene.story_question ]
    follow_redirect!
    assert_select "[data-controller=modal-opener][data-modal-opener-url-value=?]", new_campaign_story_roll_path(@campaign, question: "Are they expected?")
    assert_select ".scene-bar__notes", /The baron is away/

    assert_equal [ [ nil, [ storm ] ], [ castle, [ gatehouse ] ] ], session.scene_choices, "a chapter played through comes last, to play again"

    # The last scene came from the castle: it comes first, open, in the picker. The plan keeps the played scene in its place, marked.
    tower = adventure.scene_collections.create!(title: "The tower")
    adventure.scene_plans.create!(title: "The stair", scene_collection: tower)
    adventure.scene_plans.create!(title: "The keep", scene_collection: castle)
    get adventure_path(adventure, group: castle.id)
    assert_select "##{dom_id(gatehouse)} .scene-card--played .scene-card__played", /Played · .*Scene 1: The gatehouse/
    assert_select "##{dom_id(gatehouse)} .scene-card__foot", 0, "a played scene only reads"
    scene.end!(by: identities(:gwen))
    get new_campaign_scene_path(@campaign)
    assert_equal [ "The castle In progress", "The tower", "Other scenes" ], css_select(".scene-grid__title").map { _1.text.squish }
    assert_equal [ "A storm rolls in", "The gatehouse", "The keep", "The stair" ], css_select(".scene-pick__name").map(&:text).sort
    assert_select ".scene-pick--played", /The gatehouse.*Played · Session 1/m
    assert_select ".scene-pick__radio[checked][value=?]", adventure.scene_plans.find_by!(title: "The keep").id.to_s, { count: 1 }, "the next one to play is picked"
    assert_select ".scene-detail[data-plan=?] button[aria-label=?]", gatehouse.id.to_s, "Play The gatehouse again", "Play it again"

    delete adventure_group_path(adventure, castle)
    assert_nil storm.reload.scene_collection_id
    assert_equal 4, @campaign.scene_plans.count, "removing a part keeps its scenes"
  end

  test "a scene started by mistake can be undone until something happens in it, and a played scene played again" do
    sign_in_as identities(:gwen)
    adventure = @campaign.adventure!
    bridge = adventure.scene_plans.create!(title: "The bridge at Mirefall", story_question: "Is the bridge guarded?")
    session = PlaySession.start!(@campaign, characters: [ characters(:tibbs) ], by: identities(:gwen))

    post campaign_scenes_path(@campaign), params: { scene_plan_id: bridge.id, as_written: "1" }
    scene = @campaign.reload.current_scene
    marker = scene.rolls.sole
    get campaign_table_path(@campaign)
    assert_select ".scene-bar form[action=?] button[aria-label=?]", campaign_scene_path(@campaign, scene), "Undo starting The bridge at Mirefall", "Undo start"

    assert_turbo_stream_broadcasts([ @campaign, :rolls ]) do
      delete campaign_scene_path(@campaign, scene)
    end
    assert_redirected_to campaign_table_path(@campaign)
    assert_nil @campaign.reload.current_scene
    assert_not Scene.exists?(scene.id)
    assert_not Roll.exists?(marker.id), "the line that started it leaves the log"
    assert_not bridge.reload.played?, "and its scene can be picked again"
    follow_redirect!
    assert_select "[data-controller=modal-opener][data-modal-opener-url-value=?]", new_campaign_scene_path(@campaign)

    # Once anything happens in it, it's for ending, not undoing.
    post campaign_scenes_path(@campaign), params: { scene_plan_id: bridge.id, as_written: "1" }
    scene = @campaign.reload.current_scene
    assert_equal 1, scene.number, "the undone scene's number is free again"
    Roll.note!(campaign: @campaign, by: identities(:gwen), text: "Tibbs eyes the toll-keeper")
    assert_not scene.reload.undoable?
    get campaign_table_path(@campaign)
    assert_select ".scene-bar button", { text: "Undo start", count: 0 }
    delete campaign_scene_path(@campaign, scene)
    assert_redirected_to campaign_table_path(@campaign)
    assert scene.reload.open?
    follow_redirect!

    # Played, it stays in the picker, to play again: the plan moves to the new scene.
    scene.end!(by: identities(:gwen))
    get new_campaign_scene_path(@campaign)
    assert_select ".scene-pick--played .scene-pick__radio[checked][value=?]", bridge.id.to_s
    post campaign_scenes_path(@campaign), params: { scene_plan_id: bridge.id, as_written: "1" }
    again = @campaign.reload.current_scene
    assert_equal [ 2, "The bridge at Mirefall", again ], [ again.number, again.title, bridge.reload.scene ]
    assert_equal session, again.play_session
  end

  test "only the GM plans" do
    adventure = @campaign.adventure!
    sign_in_as identities(:pip)
    get campaign_plan_path(@campaign)
    assert_response :forbidden
    get adventure_path(adventure)
    assert_response :not_found
    post adventure_scenes_path(adventure), params: { scene_plan: { title: "Mine" } }
    assert_response :not_found
  end

  test "in Compact, the GM table has the rolls in the scene bar and the scene's notes in their own column" do
    identities(:gwen).update!(layout: "compact")
    sign_in_as identities(:gwen)
    PlaySession.start!(@campaign, characters: [ characters(:tibbs), characters(:bram) ], by: identities(:gwen))
    get campaign_table_path(@campaign)

    assert_select ".scene-bar__group--moves a.button--roll[data-turbo-frame=modal]", 3
    assert_select ".scene-bar__group--moves a.button--roll[href=?]", new_campaign_quarrel_path(@campaign), "Quarrel"
    assert_select ".scene-bar__group--moves a.button--move", "GM move"
    assert_select ".scene-bar__group--scene a.button--end", "End session"
    assert_select ".scene-bar__divider", 2
    assert_select "details#rolls.gm-fold--compact-hidden"
    assert_select ".gm-columns > .gm-columns__party #table"
    assert_select ".gm-columns > .gm-columns__middle #pools"
    assert_select ".gm-columns > .gm-columns__notes #notes-title", "Scene notes"
    assert_select ".gm-columns__notes section#kept_crucibles"
    assert_select "aside.gm-view__side section#kept_crucibles", 0

    get new_campaign_quarrel_path(@campaign)
    assert_select "turbo-frame#modal form.quarrel-form[data-turbo-frame=_top]"
  end
end
