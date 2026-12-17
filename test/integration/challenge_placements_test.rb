require "test_helper"

class ChallengePlacementsTest < ActionDispatch::IntegrationTest
  setup do
    @campaign = campaigns(:bramblewood)
    @plan = @campaign.adventure!
    @bridge = @plan.scene_plans.create!(title: "The Rotten Bridge")
    @shore = @plan.challenges.create!(name: "Shore the Wall", kind: "task", size: 4, scene_plan: @bridge, moves: [ "The planks give" ])
    @tide = @plan.challenges.create!(name: "The Tide Turns", kind: "timer", size: 4, hidden: true)
  end

  test "while its scene is on, the GM places a scene's challenge, once" do
    sign_in_as identities(:gwen)
    get campaign_table_path(@campaign)
    assert_select "#scene-notes", 0, "no scene on"
    assert_select "#ready-to-place ##{dom_id(@tide, :table)} form[action=?] button", campaign_challenge_placement_path(@campaign, @tide), "Place"
    assert_select "#ready-to-place ##{dom_id(@shore, :table)}", 0, "a scene's challenge waits for its scene"

    session = PlaySession.start!(@campaign, characters: [], by: identities(:gwen))
    Scene.start!(session, title: @bridge.title, plan: @bridge, by: identities(:gwen))
    get campaign_table_path(@campaign)
    assert_select "#scene-notes .scene-bar__challenges ##{dom_id(@shore, :table)} form[action=?] button", campaign_challenge_placement_path(@campaign, @shore), "Place"

    post campaign_challenge_placement_path(@campaign, @shore)
    pool = @shore.reload.pool
    assert_redirected_to campaign_table_path(@campaign, anchor: dom_id(pool))
    assert_equal [ "Shore the Wall", 4, [ "The planks give" ] ], [ pool.name, pool.size, pool.moves ]

    follow_redirect!
    assert_select "##{dom_id(@shore, :table)} a[href=?]", "##{dom_id(pool)}", "Placed"
    assert_select "##{dom_id(pool)} .pool-card__name", "Shore the Wall"

    assert_no_difference -> { @campaign.pools.count } do
      post campaign_challenge_placement_path(@campaign, @shore)
    end
    follow_redirect!
    assert_select ".toast__message", /already on the table/

    post campaign_challenge_placement_path(@campaign, @tide)
    assert @campaign.pools.find_by!(name: "The Tide Turns").hidden?
    get campaign_table_path(@campaign)
    assert_select "#ready-to-place", 0, "nothing left to place"
  end

  test "players don't see or place the plan's challenges" do
    session = PlaySession.start!(@campaign, characters: [ characters(:tibbs) ], by: identities(:gwen))
    Scene.start!(session, title: @bridge.title, plan: @bridge, by: identities(:gwen))
    sign_in_as identities(:pip)

    get campaign_path(@campaign)
    assert_response :success
    assert_no_match "Shore the Wall", response.body
    get character_path(characters(:tibbs))
    assert_no_match "Shore the Wall", response.body

    post campaign_challenge_placement_path(@campaign, @shore)
    assert_response :forbidden
    assert_not @shore.reload.placed?
  end

  test "outsiders get a 404, and a challenge from another plan isn't found" do
    elsewhere = identities(:tess).adventures.create!(title: "Elsewhere").challenges.create!(name: "Not here", size: 2)
    sign_in_as identities(:gwen)
    post campaign_challenge_placement_path(@campaign, elsewhere)
    assert_response :not_found

    sign_out
    sign_in_as identities(:stranger)
    post campaign_challenge_placement_path(@campaign, @shore)
    assert_response :not_found
  end

  test "nothing's placed while the campaign is on hold" do
    @campaign.memberships.gm.update_all(held_at: Time.current)
    sign_in_as identities(:gwen)

    post campaign_challenge_placement_path(@campaign, @tide)
    assert_not @tide.reload.placed?
    follow_redirect!
    assert_select ".toast__message", /hold/
  end
end
