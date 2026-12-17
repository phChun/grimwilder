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
    assert_select "details#overview input[name='adventure[pitch]']"
    assert_select "details#scene_collection_#{@fog.id}[open] .scene-plans__title", "The Rotten Bridge"
    assert_select ".tabs__link[aria-current=page][href=?]", adventures_path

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

  test "the quick outline adds sessions and scenes" do
    sign_in_as @tess

    get edit_adventure_outline_path(@bell)
    assert_select "textarea[name='adventure[outline]']", "# Salt and Fog\nThe Rotten Bridge"

    patch adventure_outline_path(@bell), params: { adventure: { outline: "# Salt and Fog\nThe Rotten Bridge\nSaltmere\n\n# The Bell Below\nThe Bell-Warden" } }
    assert_redirected_to adventure_path(@bell)
    follow_redirect!
    assert_select ".toast__message", /Added 1 session and 2 scenes/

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
