require "test_helper"

class ChallengeTest < ActiveSupport::TestCase
  setup do
    @tess = identities(:tess)
    @bell = @tess.adventures.create!(title: "The Drowned Bell")
    @wall = @bell.scene_plans.create!(title: "Shore the Seawall")
  end

  test "a challenge is a pool's name, kind and dice, or linked phases" do
    shore = @bell.challenges.create!(name: " Shore  the Wall ", kind: "task", size: 4, scene_plan: @wall)
    assert_equal [ "Shore the Wall", "4d", false ], [ shore.name, shore.dice_label, shore.linked? ]

    warden = @bell.challenges.create!(name: "Bell-Warden", phases_text: "4d Barnacled Shell + 6d The Tolling", traits: [ "Barnacles turn blades" ])
    assert_equal [ 4, "4d Barnacled Shell + 6d The Tolling", [ "Barnacles turn blades" ] ], [ warden.size, warden.dice_label, warden.traits ]

    assert_not @bell.challenges.new(name: "Huge", size: 21).valid?
    assert_not @bell.challenges.new(name: "Odd", phases_text: "4d Only one").valid?
    assert_not @bell.challenges.new(name: "Odd", kind: "nonsense").valid?
    assert_not @bell.challenges.new(name: "x" * 61).valid?
    other = identities(:pip).adventures.create!(title: "Elsewhere").scene_plans.create!(title: "Docks")
    assert_not @bell.challenges.new(name: "Stray", scene_plan: other).valid?
  end

  test "placing makes the pool on the campaign's table, once" do
    campaign = @bell.run!(gm: @tess)
    challenge = campaign.adventure.scene_plans.sole.then { |wall| campaign.adventure.challenges.create!(name: "Bell-Warden", kind: "task", phases_text: "4d Shell + 4d Tolling", hidden: true, tick: true, moves: [ "Drag someone under" ], fail_state: "Three tolls", scene_plan: wall) }

    pool = challenge.place!

    assert_equal [ campaign, "Bell-Warden", "task", 4, 4, true, true, [ "Shell", "Tolling" ], [ "Drag someone under" ], "Three tolls" ],
      [ pool.campaign, pool.name, pool.kind, pool.size, pool.starting_size, pool.hidden, pool.tick, pool.phases.map { _1["name"] }, pool.moves, pool.fail_state ]
    assert_equal pool, challenge.reload.pool
    assert_raises(ArgumentError) { challenge.place! }

    pool.destroy!
    assert_not challenge.reload.placed?, "deleting the pool frees it to place again"
    assert challenge.place!.persisted?

    assert_raises(ArgumentError, "not on a table") { @bell.challenges.create!(name: "Unrun", size: 2).place! }
  end

  test "removing a scene removes its challenges, and a placed one's pool stays" do
    campaign = @bell.run!(gm: @tess)
    wall = campaign.adventure.scene_plans.sole
    pool = campaign.adventure.challenges.create!(name: "Shore the Wall", size: 4, scene_plan: wall).place!

    wall.destroy!
    assert_empty campaign.adventure.challenges.reload
    assert Pool.exists?(pool.id)
  end
end
