require "test_helper"

# The GM makes one of the book's moves at the table (Campaign::GmMoves).
class GmMoveLogTest < ActionDispatch::IntegrationTest
  setup do
    @campaign = campaigns(:bramblewood)
    @gwen, @pip = identities(:gwen), identities(:pip)
    @tibbs, @bram = characters(:tibbs), characters(:bram)
  end

  test "Build Up gives everyone here spark and the GM suspense, in the open" do
    @tibbs.update!(spark: 0)
    @bram.update!(spark: 2)
    PlaySession.start!(@campaign, characters: [ @tibbs, @bram ], by: @gwen)
    suspense = @campaign.reload.suspense
    sign_in_as @gwen

    get new_campaign_gm_move_path(@campaign, move: "build_up", note: "The bell's shadow")
    assert_select "turbo-frame#modal form[action=?][data-modal-submit]", campaign_gm_moves_path(@campaign) do
      assert_select "input[type=radio][name=move]", Grimwild.gm_moves.size
      assert_select "input[type=radio][name=move][value=build_up][checked]"
      assert_select ".gm-move-option__effect", /Everyone here takes spark/
      assert_select "input[name=note][value=?]", "The bell's shadow"
    end

    post campaign_gm_moves_path(@campaign), params: { move: "build_up", note: "The bell's shadow", gm_only: "1" }
    assert_redirected_to campaign_table_path(@campaign, anchor: "roll-log")
    roll = @campaign.rolls.move.sole
    assert_equal [ "Build Up", "build_up", "The bell's shadow", false ], [ roll.name, roll.stat, roll.question, roll.gm_only? ], "spark for players is never hidden"
    assert_equal [ 1, 2 ], [ @tibbs.reload.spark, @bram.reload.spark ], "up to 2"
    assert_equal [ @tibbs.name ], roll.sides.map { _1["name"] }
    assert_equal suspense + 1, @campaign.reload.suspense

    sign_out
    sign_in_as @pip
    get campaign_play_session_path(@campaign, @campaign.current_session)
    assert_select ".log-entry--move .chip--gm-move", "Build Up"
    assert_select ".log-entry--move", /Spark for #{@tibbs.name}\. The GM takes suspense\./

    # The table's feed says it in one line.
    get campaign_path(@campaign)
    assert_select ".feed-item--move .feed-move strong.feed-move__name", "Build Up"
    assert_select ".feed-item--move .feed-move", /Build Up used: #{@tibbs.name} takes spark, and the GM takes suspense\. “The bell's shadow”/
  end

  test "a move kept to the GM, and one that changes nothing" do
    sign_in_as @gwen
    post campaign_gm_moves_path(@campaign), params: { move: "foreshadow", note: "Water seeps under the door.", gm_only: "1" }
    roll = @campaign.rolls.move.sole
    assert roll.gm_only?
    assert_equal 0, @campaign.reload.suspense
    assert_includes Roll.visible_to(memberships(:gwen_gm)), roll
    assert_not_includes Roll.visible_to(memberships(:pip_player)), roll

    post campaign_gm_moves_path(@campaign), params: { move: "clue_in" }
    assert_equal 1, @campaign.reload.suspense

    post campaign_gm_moves_path(@campaign), params: { move: "nope" }
    assert_response :unprocessable_entity
    assert_select "turbo-frame#modal .form-error", "Pick a move."
  end

  test "the scene's suggested moves open the modal with the move picked; only the GM makes moves" do
    adventure = @campaign.adventure!
    plan = adventure.scene_plans.create!(title: "Low Tide", gm_moves: [ { "move" => "hit_hard", "note" => "The wall gives." } ])
    PlaySession.start!(@campaign, characters: [ @tibbs ], by: @gwen)
    Scene.start!(@campaign.current_session, title: plan.title, plan: plan, by: @gwen)
    sign_in_as @gwen
    get campaign_table_path(@campaign)
    assert_select ".scene-bar__notes a.chip--gm-move-impact[data-turbo-frame=modal][href=?]", new_campaign_gm_move_path(@campaign, move: "hit_hard", note: "The wall gives."), /Hit Hard/
    sign_out

    sign_in_as @pip
    post campaign_gm_moves_path(@campaign), params: { move: "clue_in" }
    assert_response :forbidden
    assert_empty @campaign.rolls.move
  end
end
