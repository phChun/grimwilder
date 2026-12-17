require "test_helper"

class AdventuresTest < ActionDispatch::IntegrationTest
  setup do
    @tess = identities(:tess)
    @bell = @tess.adventures.create!(title: "The Drowned Bell", summary: "A bell rings under the sea.")
    @fog = @bell.scene_collections.create!(title: "Salt and Fog")
    @bell.scene_plans.create!(title: "The Rotten Bridge", scene_collection: @fog)
  end

  test "the Adventures tab lists your own, and makes a new one" do
    campaigns(:bramblewood).adventure!
    sign_in_as identities(:gwen)

    get adventures_path
    assert_response :success
    assert_select ".tabs__link[aria-current=page][href=?]", adventures_path, "Adventures"
    assert_select ".campaign-card", 0, "a campaign's plan stays with its campaign"

    post adventures_path, params: { adventure: { title: "  The Long  Road " } }
    road = identities(:gwen).adventures.standalone.sole
    assert_redirected_to adventure_path(road)
    assert_equal "The Long Road", road.title

    post adventures_path, params: { adventure: { title: " " } }
    assert_response :unprocessable_entity
    assert_select "#adventure-new .form-error"

    get adventures_path
    assert_select ".campaign-card .tool-card__name", "The Long Road"
    assert_select ".campaign-card .campaign-card__fact", "0 sessions"
  end

  test "the owner edits the overview, and a stranger gets a 404" do
    sign_in_as @tess

    get adventure_path(@bell)
    assert_response :success
    assert_select "h1", "The Drowned Bell"
    assert_select ".page-header .eyebrow a[href=?]", adventures_path
    assert_select "form[action=?] button", adventure_run_path(@bell), "Run it"
    assert_equal [ "Overview", "Characters 0", "Chapters", "Salt and Fog 1" ], css_select(".adventure-tabs__link").map { _1.text.squish }
    assert_select ".adventure-tabs__link[aria-current=page]", "Overview", "the overview is first, and opens first"
    assert_select "[data-controller=plan-tabs] select#adventure_tab[data-action='change->plan-tabs#go']" do
      assert_select "option", 4, "the same tabs, for when they don't fit on one line"
      assert_select "option[selected][value=?]", adventure_path(@bell), "Overview"
      assert_select "option[value=?]", adventure_path(@bell, group: @fog.id), "Salt and Fog (1)"
    end
    assert_select "details#overview input[name='adventure[pitch]']"
    assert_select "details#overview input[type=radio][name='adventure[flow]'][value=linear][checked]"
    assert_select ".tabs__link[aria-current=page][href=?]", adventures_path

    get adventure_path(@bell, group: @fog.id)
    assert_select ".adventure-tabs__link[aria-current=page]", /Salt and Fog/
    assert_select ".scene-group .eyebrow", "Chapter 1"
    assert_select "#scene_group_title", "Salt and Fog"
    assert_select ".scene-card .scene-card__title", "Scene 1: The Rotten Bridge"

    patch adventure_path(@bell), params: { adventure: { title: "The Bell", pitch: "Something walks out.", players_min: "3", players_max: "5",
      optional_rules: [ "", "level_zero" ], starting_level: "0", allowed_paths: [ "", "Fighter" ], pregens_only: "1", party_is: [ "Escorts", "" ] } }
    assert_redirected_to adventure_path(@bell, anchor: "overview")
    @bell.reload
    assert_equal [ "The Bell", "Something walks out.", 3, 5, [ "level_zero" ], 0, [ "Fighter" ], true, [ "Escorts" ] ],
      [ @bell.title, @bell.pitch, @bell.players_min, @bell.players_max, @bell.optional_rules, @bell.starting_level, @bell.allowed_paths, @bell.pregens_only, @bell.party_is ]

    patch adventure_path(@bell), params: { adventure: { players_min: "5", players_max: "3" } }
    assert_response :unprocessable_entity
    assert_select "details#overview[open] .form-error"

    sign_out
    sign_in_as identities(:stranger)
    get adventure_path(@bell)
    assert_response :not_found
    post adventure_run_path(@bell)
    assert_response :not_found
    delete adventure_path(@bell)
    assert_response :not_found
  end

  test "choosing level 0 saves the overview, turning on the Level 0 rule, rather than refusing it all" do
    adventure = identities(:tess).adventures.create!(title: "The Monster of the Marsh")
    sign_in_as identities(:tess)

    patch adventure_path(adventure), params: { adventure: { title: "The Monster of the Marsh", summary: "Something in the marsh woke up.", pitch: "Home was boring, until today.",
      party_is: [ "Locals", "Oblivious" ], starting_level: "0", pregens_only: "1", allowed_paths: [ "", *Grimwild.paths.keys ], optional_rules: [ "" ] } }
    assert_redirected_to adventure_path(adventure, anchor: "overview")
    adventure.reload
    assert_equal [ "Something in the marsh woke up.", 0, [ "level_zero" ], [], true ], [ adventure.summary, adventure.starting_level, adventure.optional_rules, adventure.allowed_paths, adventure.pregens_only? ]
  end

  test "a campaign's plan takes only a title and summary, and co-GMs plan it too" do
    campaign = campaigns(:bramblewood)
    plan = campaign.adventure!
    campaign.memberships.create!(identity: @tess, role: :gm)
    sign_in_as @tess

    get adventure_path(plan)
    assert_response :success
    assert_select "details#overview input[name='adventure[pitch]']", 0
    assert_select "details#overview a[href=?]", edit_campaign_path(campaign)
    assert_select ".tabs__link", text: "Table", minimum: 1

    patch adventure_path(plan), params: { adventure: { title: "Bramblewood: the plan", pitch: "Ignored" } }
    assert_equal [ "Bramblewood: the plan", nil ], [ plan.reload.title, plan.pitch ]

    delete adventure_path(plan)
    assert_response :not_found
    assert Adventure.exists?(plan.id)

    campaign.archive!(by: identities(:gwen))
    get adventure_path(plan)
    assert_response :success, "an archived campaign's plan can still be read"
    post adventure_scenes_path(plan), params: { scene_plan: { title: "Too late" } }
    assert_redirected_to adventure_path(plan)
    assert_not plan.scene_plans.exists?(title: "Too late")
  end

  test "the owner plans challenges for a scene and for the whole adventure" do
    bridge = @bell.scene_plans.sole
    sign_in_as @tess

    get adventure_path(@bell, group: bridge.scene_collection_id || "none")
    assert_select "##{dom_id(bridge)} a[href=?]", new_adventure_challenge_path(@bell, scene: bridge.id), "Add a challenge"
    get adventure_path(@bell, tab: "groups")
    assert_select "#challenges a[href=?]", new_adventure_challenge_path(@bell), "Add a challenge"

    get new_adventure_challenge_path(@bell, scene: bridge.id)
    assert_select "form[action=?]", adventure_challenges_path(@bell) do
      assert_select "select[name='challenge[scene_plan_id]'] option[selected][value=?]", bridge.id.to_s
      assert_select "input[name='challenge[traits][]']", ChallengeDetails::TRAIT_COUNT
      assert_select "input[name='challenge[moves][]']", ChallengeDetails::MOVE_COUNT
    end

    post adventure_challenges_path(@bell), params: { challenge: { name: "Bell-Warden", kind: "task", size: "4", phases_text: "4d Barnacled Shell + 4d The Tolling",
      scene_plan_id: bridge.id, traits: [ "Each toll rattles", "" ], moves: [ "Ring once more", "", "" ], fail_state: "Three tolls before dawn" } }
    warden = @bell.challenges.sole
    assert_redirected_to adventure_path(@bell, group: bridge.scene_collection_id || "none", anchor: dom_id(warden))
    assert_equal [ bridge, "4d Barnacled Shell + 4d The Tolling", [ "Each toll rattles" ] ], [ warden.scene_plan, warden.dice_label, warden.traits ]

    post adventure_challenges_path(@bell), params: { challenge: { name: "The Tide-Saint Stirs", kind: "campaign", size: "6", scene_plan_id: "" } }
    saint = @bell.challenges.find_by!(name: "The Tide-Saint Stirs")
    assert_nil saint.scene_plan

    post adventure_challenges_path(@bell), params: { challenge: { name: "Broken", phases_text: "4d Alone" } }
    assert_response :unprocessable_entity
    assert_select ".form-error", /Phases/

    get adventure_path(@bell, group: bridge.scene_collection_id || "none")
    assert_select "##{dom_id(bridge)} ##{dom_id(warden)} .challenge-item__dice", "4d Barnacled Shell + 4d The Tolling"
    assert_select "##{dom_id(bridge)} ##{dom_id(warden)} .pool-card__challenge dd", "Three tolls before dawn"
    get adventure_path(@bell, tab: "groups")
    assert_select "#challenges ##{dom_id(saint)} .challenge-item__name", "The Tide-Saint Stirs"

    patch adventure_challenge_path(@bell, warden), params: { challenge: { scene_plan_id: "", size: "6", phases_text: "" } }
    assert_equal [ nil, 6, false ], warden.reload.then { [ _1.scene_plan, _1.size, _1.linked? ] }
    delete adventure_challenge_path(@bell, warden)
    assert_not Challenge.exists?(warden.id)

    sign_out
    sign_in_as identities(:stranger)
    get new_adventure_challenge_path(@bell)
    assert_response :not_found
  end

  test "the quick outline adds headings and scenes" do
    sign_in_as @tess

    get edit_adventure_outline_path(@bell)
    assert_select "textarea[name='adventure[outline]']", "# Salt and Fog\nThe Rotten Bridge"

    patch adventure_outline_path(@bell), params: { adventure: { outline: "# Salt and Fog\nThe Rotten Bridge\nSaltmere\n\n# The Bell Below\nThe Bell-Warden" } }
    assert_redirected_to adventure_path(@bell)
    follow_redirect!
    assert_select ".toast__message", /Added 1 chapter and 2 scenes/

    patch adventure_outline_path(@bell), params: { adventure: { outline: "The Rotten Bridge" } }
    follow_redirect!
    assert_select ".toast__message", /Nothing new to add/
  end

  test "copy makes one of your own, and the original stays" do
    sign_in_as @tess

    post adventure_copy_path(@bell)
    copy = @tess.adventures.standalone.order(:id).last
    assert_redirected_to adventure_path(copy)
    assert_equal [ "The Drowned Bell (copy)", @bell, [ "The Rotten Bridge" ] ], [ copy.title, copy.source_adventure, copy.scene_plans.map(&:title) ]

    delete adventure_path(@bell)
    assert_redirected_to adventures_path
    assert_not Adventure.exists?(@bell.id)
    assert copy.reload.scene_plans.any?
  end

  test "run it starts a campaign with the plan, or says why not" do
    sign_in_as @tess

    post adventure_run_path(@bell)
    campaign = @tess.memberships.gm.order(:id).last.campaign
    assert_redirected_to campaign_path(campaign)
    assert_equal [ "The Drowned Bell", [ "The Rotten Bridge" ] ], [ campaign.name, campaign.scene_plans.map(&:title) ]
    follow_redirect!
    assert_select ".campaign-hero__credit", "Based on “The Drowned Bell” by Tess"

    get campaign_plan_path(campaign)
    assert_redirected_to adventure_path(campaign.adventure)

    gwens = identities(:gwen).adventures.create!(title: "One too many")
    sign_out
    sign_in_as identities(:gwen)
    assert_no_difference -> { Campaign.count } do
      post adventure_run_path(gwens)
    end
    assert_redirected_to adventure_path(gwens)
    follow_redirect!
    assert_select ".toast__message", /campaign/
  end
end
