require "test_helper"

class AdventureTest < ActiveSupport::TestCase
  setup do
    @tess = identities(:tess)
    @bell = @tess.adventures.create!(title: "The Drowned Bell", summary: "A bell rings under the sea.", pitch: "Something walks out.",
      party_is: [ "Escorts", "Outsiders" ], players_min: 3, players_max: 5, optional_rules: [ "level_zero" ], starting_level: 0,
      allowed_paths: [ "Fighter", "Rogue" ], pregens_only: true)
    @fog = @bell.scene_collections.create!(title: "Salt and Fog", notes: "Arrive at Saltmere.")
    @bridge = @bell.scene_plans.create!(title: "The Rotten Bridge", scene_collection: @fog, opening: "The wheel's through.", crucible_keys: [ Crucible.all.first.key ])
    @loose = @bell.scene_plans.create!(title: "A storm")
  end

  test "an overview is checked like a campaign's" do
    assert_not @tess.adventures.new(title: " ").valid?
    assert_not @tess.adventures.new(title: "Odd", players_min: 5, players_max: 3).valid?
    assert_not @tess.adventures.new(title: "Odd", players_max: 9).valid?
    zero = @tess.adventures.create!(title: "Zero", starting_level: 0, optional_rules: [ "" ])
    assert zero.optional_rule?(:level_zero), "starting at level 0 turns on its rule, rather than refusing the whole overview"
    assert_not Adventure.new(title: "Nobody's").valid?, "a standalone adventure has an owner"

    adventure = @tess.adventures.new(title: "Odd", optional_rules: [ "level_zero", "nonsense" ], allowed_paths: Grimwild.paths.keys, party_is: [ " a ", "", "b", "c" ])
    assert_equal [ [ "level_zero" ], [], [ "a", "b" ] ], [ adventure.optional_rules, adventure.allowed_paths, adventure.party_is ]
    assert_equal [ "3–5 players", "4 players", "Up to 5 players", nil ],
      [ @bell.players_label, Adventure.new(players_min: 4, players_max: 4).players_label, Adventure.new(players_max: 5).players_label, Adventure.new.players_label ]
  end

  test "who may edit: the owner of their own, any GM of a campaign's copy" do
    campaign = campaigns(:bramblewood)
    copy = campaign.adventure!

    assert @bell.editable_by?(@tess)
    assert_not @bell.editable_by?(identities(:gwen))
    assert copy.editable_by?(identities(:gwen))
    assert_not copy.editable_by?(identities(:pip)), "players never see a campaign's plan"
    assert_equal [ copy ], Adventure.editable_by(identities(:gwen)).to_a
    assert_equal [ @bell ], Adventure.editable_by(@tess).to_a

    campaign.memberships.create!(identity: @tess, role: :gm)
    assert copy.editable_by?(@tess), "a co-GM plans too"
    assert_equal [ @bell ], @tess.adventures.standalone.to_a, "a campaign's copy isn't on the Adventures page"
  end

  test "a campaign's plan is made once, titled like the campaign and owned by its GM" do
    campaign = campaigns(:bramblewood)
    adventure = campaign.adventure!

    assert_equal [ campaign.name, identities(:gwen), campaign ], [ adventure.title, adventure.identity, adventure.campaign ]
    assert_equal adventure, campaign.reload.adventure!
  end

  test "a copy is deep, independent, credited and ready to play" do
    session = PlaySession.start!(campaign = Campaign.create_with_gm!(name: "Elsewhere", gm: @tess), characters: [], by: @tess)
    played = @bell.scene_plans.create!(title: "Already played", scene_collection: @fog)
    Scene.start!(session, title: "Already played", plan: played, by: @tess)

    copy = @bell.copy!(to: identities(:pip))

    assert_equal [ identities(:pip), @bell, "Based on “The Drowned Bell” by Tess" ], [ copy.identity, copy.source_adventure, copy.credit ]
    assert_equal Adventure::Copying::COPIED.map { @bell.public_send(_1) }, Adventure::Copying::COPIED.map { copy.public_send(_1) }
    assert_equal [ "Salt and Fog" ], copy.scene_collections.map(&:title)
    session_copy = copy.scene_collections.sole
    assert_equal [ [ "The Rotten Bridge", session_copy, "The wheel's through.", [ Crucible.all.first.key ] ], [ "A storm", nil, nil, [] ], [ "Already played", session_copy, nil, [] ] ],
      copy.scene_plans.ordered.map { [ _1.title, _1.scene_collection, _1.opening, _1.crucible_keys ] }
    assert copy.scene_plans.none?(&:played?), "nothing played comes along"

    copy.scene_plans.find_by!(title: "The Rotten Bridge").update!(title: "The Sound Bridge")
    assert_equal "The Rotten Bridge", @bridge.reload.title

    assert_equal copy.credit, copy.copy!(to: @tess).credit, "a copy of a copy still credits the writer"
    assert_not_includes campaign.scene_plans, copy.scene_plans.first
  end

  test "running makes a campaign from the overview, with its own copy as prep" do
    campaign = @bell.run!(gm: identities(:pip))

    assert_equal [ "The Drowned Bell", "Something walks out.", [ "Escorts", "Outsiders" ], 0, [ "level_zero" ], [ "Fighter", "Rogue" ], false ],
      [ campaign.name, campaign.pitch, campaign.party_is, campaign.starting_level, campaign.optional_rules, campaign.allowed_paths, campaign.players_make_characters ]
    assert identities(:pip).membership_in(campaign).gm?
    plan = campaign.adventure
    assert_equal [ identities(:pip), @bell, "Based on “The Drowned Bell” by Tess" ], [ plan.identity, plan.source_adventure, plan.credit ]
    assert_equal [ "The Rotten Bridge", "A storm" ], campaign.scene_plans.ordered.map(&:title)
    assert_equal [ "Salt and Fog" ], campaign.scene_collections.map(&:title)

    every_path = identities(:pip).adventures.create!(title: "Open road").run!(gm: @tess)
    assert_empty every_path.allowed_paths
    assert every_path.players_make_characters?
  end

  test "starting a scene from a run campaign's plan works as before" do
    campaign = @bell.run!(gm: identities(:pip))
    session = PlaySession.start!(campaign, characters: [], by: identities(:pip))
    plan = campaign.scene_plans.find_by!(title: "The Rotten Bridge")

    assert_equal [ [ plan.scene_collection, [ plan ] ], [ nil, [ campaign.scene_plans.find_by!(title: "A storm") ] ] ], session.scene_choices
    scene = Scene.start!(session, title: plan.title, plan: plan, by: identities(:pip))
    assert_equal scene, plan.reload.scene
    assert_nil @bridge.reload.scene, "the original stays ready to run again"
  end

  test "a copy takes the challenges, each with its own scene, none placed" do
    @bell.challenges.create!(name: "Shore the Wall", size: 4, scene_plan: @bridge, traits: [ "Slick stones" ])
    @bell.challenges.create!(name: "The Tide-Saint Stirs", kind: "campaign", size: 6)

    copy = @bell.copy!(to: identities(:pip))

    shore, saint = copy.challenges.ordered.to_a
    assert_equal [ "Shore the Wall", copy.scene_plans.find_by!(title: "The Rotten Bridge"), [ "Slick stones" ], nil ], [ shore.name, shore.scene_plan, shore.traits, shore.pool ]
    assert_equal [ "The Tide-Saint Stirs", nil ], [ saint.name, saint.scene_plan ]
    assert_equal 2, @bell.challenges.count
  end

  test "running places the adventure-wide campaign challenges, hidden, and leaves the rest to place" do
    @bell.challenges.create!(name: "The Tide-Saint Stirs", kind: "campaign", size: 6)
    @bell.challenges.create!(name: "Smugglers' patience", kind: "timer", size: 4)
    @bell.challenges.create!(name: "Shore the Wall", kind: "campaign", size: 4, scene_plan: @bridge)

    campaign = @bell.run!(gm: identities(:pip))

    assert_equal [ [ "The Tide-Saint Stirs", "campaign", 6, true ] ], campaign.pools.map { [ _1.name, _1.kind, _1.size, _1.hidden ] }
    assert_equal [ "Smugglers' patience", "Shore the Wall" ], campaign.adventure.challenges.unplaced.ordered.map(&:name)
  end

  test "running over the plan's limit makes nothing" do
    assert_no_difference [ -> { Campaign.count }, -> { Adventure.count }, -> { ScenePlan.count } ] do
      assert_raises(ActiveRecord::RecordInvalid) { @bell.run!(gm: identities(:gwen)) }
    end
    assert_raises(ArgumentError) { campaigns(:bramblewood).adventure!.run!(gm: @tess) }
  end

  test "the outline adds new sessions and scenes, matched by title, and never deletes" do
    @bell.apply_outline!("Loose end\n")
    assert_equal "A storm\nLoose end\n\n# Salt and Fog\nThe Rotten Bridge", @bell.outline

    added = @bell.apply_outline!(<<~OUTLINE)
      the rotten bridge
      # Salt and Fog
      - Fog on the Causeway
      1. Saltmere

      # Session 2: The Bell Below
      * Ring It or Sink It
      #
      After it all
    OUTLINE

    assert_equal [ 1, 4 ], added
    assert_equal [ "Salt and Fog", "Session 2: The Bell Below" ], @bell.scene_collections.ordered.map(&:title)
    fog, below = @bell.scene_collections.ordered.to_a
    assert_equal [ "The Rotten Bridge", "Fog on the Causeway", "Saltmere" ], fog.scenes_to_play.map(&:title)
    assert_equal [ "Ring It or Sink It" ], below.scenes_to_play.map(&:title)
    assert_equal [ "A storm", "Loose end", "After it all" ], @bell.unsorted_scenes.map(&:title), "a bare # ends the session above"

    assert_equal [ 0, 0 ], @bell.apply_outline!(@bell.outline), "its own outline adds nothing"
    assert_equal [ 0, 0 ], @bell.apply_outline!("")
    assert_equal 7, @bell.scene_plans.count
  end

  test "an owner's removal takes their adventures, and a campaign keeps its plan" do
    campaign = Campaign.create_with_gm!(name: "Shared", gm: @tess)
    campaign.memberships.create!(identity: identities(:pip), role: :gm)
    plan = campaign.adventure!
    copy = @bell.copy!(to: identities(:pip))

    @tess.remove!

    assert_not Adventure.exists?(@bell.id)
    assert_nil plan.reload.identity
    assert plan.valid?
    assert_nil copy.reload.source_adventure, "a copy outlives its original"
    assert_equal "Based on “The Drowned Bell” by Tess", copy.credit
  end

  test "deleting a campaign deletes its plan, not the adventure it ran" do
    campaign = @bell.run!(gm: identities(:pip))
    plan = campaign.adventure

    campaign.destroy!
    assert_not Adventure.exists?(plan.id)
    assert_not ScenePlan.exists?(adventure_id: plan.id)
    assert @bell.reload.scene_plans.any?
  end

  test "an adventure is linear or open, its groups chapters either way, and copies and shares keep it" do
    adventure = @tess.adventures.create!(title: "The Marsh")
    assert_equal [ "linear", "chapter" ], [ adventure.flow, adventure.group_word ]
    assert_not adventure.update(flow: "sideways")
    adventure.update!(flow: "open")
    assert_equal "chapter", adventure.group_word

    village = adventure.scene_collections.create!(title: "The Village")
    adventure.scene_plans.create!(title: "A midnight visitor", scene_collection: village)
    adventure.scene_plans.create!(title: "Fog rolls in")
    assert_equal [ [ nil, [ "Fog rolls in" ] ], [ village, [ "A midnight visitor" ] ] ], adventure.outline_sections.map { [ _1, _2.map(&:title) ] }

    assert_equal "open", adventure.copy!(to: identities(:pip)).flow
    blueprint = Adventure::Blueprint.new(adventure.snapshot, key: "x", author: "Tess")
    assert_equal [ "open", [ "The Village" ], "2 scenes in 1 chapter" ], [ blueprint.flow, blueprint.groups.map(&:title), blueprint.scenes_label ]

    older = Adventure::Blueprint.new({ "title" => "Old", "sessions" => [ { "title" => "Night one", "scenes" => [ { "title" => "The inn" } ] } ] }, key: "y", author: "Tess")
    assert_equal [ "linear", [ "Night one" ], "1 scene in 1 chapter" ], [ older.flow, older.groups.map(&:title), older.scenes_label ], "older data's sessions: are its groups"
  end
end
