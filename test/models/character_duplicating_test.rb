require "test_helper"

class CharacterDuplicatingTest < ActiveSupport::TestCase
  setup do
    @campaign = campaigns(:bramblewood)
    @gwen = identities(:gwen)
    @ash = @gwen.characters.create!(name: "Ash", path: "Fighter", brawn: 3, agility: 2, wits: 2, presence: 1,
      campaign: @campaign, talent_keys: [ "bulwark" ], traits: [ "stubborn" ], notes: "Owes the ferryman.",
      bonds: [ { "character_id" => characters(:tibbs).id, "to" => "Gibbletibble \"Tibbs\"", "bond" => "Wary trust" }, { "to" => "Old Mag", "bond" => "Debt" } ])
  end

  test "every column on characters is copied or deliberately reset" do
    classified = Character::Duplicating::COPIED + Character::Duplicating::RESET
    assert_equal Character.column_names.sort, classified.sort,
      "Add each new column on characters to COPIED or RESET in Character::Duplicating"
    assert_empty Character::Duplicating::COPIED & Character::Duplicating::RESET
  end

  test "a copy keeps the sheet and starts play fresh" do
    @ash.update!(level: 2, xp: 1, spark: 2, thread: 0, marked_brawn: true, bloodied: true, desperate: true, vex: "fight",
      conditions: [ { "name" => "poisoned", "lasts" => "scene" } ], talent_uses: { "weapon-mastery/mastery" => 2 })
    @ash.end_story!("retired", by: @gwen, farewell: "Went home.")

    copy = @ash.duplicate(identity: identities(:pip))

    assert copy.persisted?
    assert_equal identities(:pip), copy.identity
    assert_nil copy.campaign
    Character::Duplicating::COPIED.without("bonds").each do |column|
      expected = @ash.public_send(column)
      expected.nil? ? assert_nil(copy.public_send(column), column) : assert_equal(expected, copy.public_send(column), column)
    end
    assert_equal [ 0, 0, 2 ], [ copy.xp, copy.spark, copy.thread ]
    assert_not copy.marked_brawn? || copy.bloodied? || copy.desperate?
    assert_empty copy.conditions
    assert_empty copy.talent_uses
    assert_nil copy.vex
    assert copy.active?
    assert_nil copy.farewell
    assert_not copy.archived?
  end

  test "bonds keep who they're toward by name, not by a character at the old table" do
    copy = @ash.duplicate(identity: @gwen)

    assert_equal [ { "to" => "Gibbletibble \"Tibbs\"", "bond" => "Wary trust" }, { "to" => "Old Mag", "bond" => "Debt" } ], copy.bonds
  end

  test "a copy keeps a level 0 character's level and stats" do
    kit = identities(:pip).characters.create!(name: "Kit", path: "Rogue", level_zero: true, brawn: 1, agility: 2, wits: 2, presence: 2, talent_keys: [ "mastermind" ])
    kit.gain_xp!
    kit.add_stat_point!(:brawn, by: identities(:pip))
    kit.gain_xp!
    kit.gain_xp!
    assert_equal 2, kit.reload.level

    copy = kit.duplicate(identity: identities(:pip))
    assert_equal [ 2, true, 2 ], [ copy.level, copy.level_zero, copy.brawn ]

    fresh = identities(:pip).characters.create!(name: "Kat", path: "Rogue", level_zero: true, brawn: 1, agility: 2, wits: 2, presence: 2)
    assert_equal [ 0, true ], fresh.duplicate(identity: identities(:pip)).then { [ _1.level, _1.level_zero ] }
  end

  test "a copy keeps its level at a table with a starting level" do
    @campaign.update!(starting_level: 0)

    copy = @ash.duplicate(identity: @gwen, campaign: @campaign)
    assert_equal 1, copy.level
  end

  test "items and arcana come along fresh, and the old ones stay" do
    @ash.items.create!(name: "Rope", description: "Fifty feet", counted: true, quantity: 3)
    scroll = @ash.arcana.create!(name: "Scroll of Mending", function: "restore", expendable: true, tier: "trivial", touchstones: [ "stitch" ])
    scroll.use_up!

    copy = @ash.duplicate(identity: @gwen)

    assert_equal [ [ "Rope", "Fifty feet", true, 3 ] ], copy.items.map { [ _1.name, _1.description, _1.counted, _1.quantity ] }
    copied = copy.arcana.sole
    assert_equal [ "Scroll of Mending", "restore", "trivial", true, [ "stitch" ] ], [ copied.name, copied.function, copied.tier, copied.expendable, copied.touchstones ]
    assert_not copied.used?, "a copy's expendable arcana are unused"
    assert_equal 1, @ash.items.count
    assert_not_equal scroll.id, copied.id
  end

  test "seated at a table, a copy gets fresh talent pools there" do
    PlaySession.start!(@campaign, characters: [ @ash ], by: @gwen)
    @ash.talent_pools.sole.roll!(by: @gwen, random: FixedDice.new([ 1, 1 ]))

    copy = @ash.duplicate(identity: @gwen, campaign: @campaign)

    pool = copy.talent_pools.sole
    assert_equal [ "Ash: Bulwark", 2, 2, @campaign ], [ pool.name, pool.size, pool.starting_size, pool.campaign ]
    assert_equal 0, @ash.talent_pools.sole.size, "the original's pool is untouched"
  end

  test "a copy takes no rolls, sessions or journal" do
    PlaySession.start!(@campaign, characters: [ @ash ], by: @gwen)
    @ash.roll!("brawn", by: @gwen, random: FixedDice.new([ 6, 6, 6 ]))

    copy = @ash.duplicate(identity: @gwen, campaign: @campaign)
    assert_empty copy.play_sessions
    assert_not Roll.exists?(character: copy)
  end

  test "a GM can hold a copy up for grabs, and a player can't" do
    copy = @ash.duplicate(identity: @gwen, campaign: @campaign, up_for_grabs: true)
    assert copy.up_for_grabs?
    assert copy.claimable_by?(identities(:pip))

    tibbs = characters(:tibbs)
    assert_raises(ActiveRecord::RecordInvalid) { tibbs.duplicate(identity: identities(:pip), campaign: @campaign, up_for_grabs: true) }
  end

  test "nothing's left behind when a copy can't be saved" do
    @campaign.update!(allowed_paths: [ "Rogue" ])

    assert_no_difference -> { Character.count } do
      assert_raises(ActiveRecord::RecordInvalid) { @ash.duplicate(identity: @gwen, campaign: @campaign) }
    end
  end
end
