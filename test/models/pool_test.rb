require "test_helper"

class PoolTest < ActiveSupport::TestCase
  setup { @pool = pools(:lookouts) }

  test "a new pool starts full" do
    pool = campaigns(:bramblewood).pools.create!(name: "Sunrise", kind: "timer", starting_size: 8)
    assert_equal 8, pool.size
  end

  test "challenge details are cleaned and capped" do
    @pool.update!(traits: { "1" => "second", "0" => "  first  trait " }, moves: [ "a", "", "b", "c", "d" ], fail_state: "x" * 300)

    assert_equal [ "first trait", "second" ], @pool.traits
    assert_equal %w[ a b c ], @pool.moves
    assert_equal ChallengeDetails::FAIL_STATE_LIMIT, @pool.fail_state.length
    assert @pool.challenge?

    @pool.update!(traits: nil, moves: [], fail_state: " ")
    assert_not @pool.challenge?
    assert_nil @pool.fail_state
  end

  test "rolling drops every die showing 1-3" do
    @pool.roll!(by: identities(:gwen), random: FixedDice.new([ 1, 2, 3, 4, 5, 6 ]))

    assert_equal 3, @pool.size
    assert_equal 3, @pool.last_dropped
    assert_equal [ 1, 2, 3, 4, 5, 6 ], @pool.last_dice
    assert_equal identities(:gwen), @pool.last_rolled_by
  end

  test "dropping 1d first rolls one die fewer" do
    @pool.roll!(by: identities(:gwen), drop_first: true, random: FixedDice.new([ 6, 6, 6, 6, 6 ]))

    assert_equal 5, @pool.size
    assert_equal 1, @pool.last_dropped
    assert_equal "rolled_after_drop", @pool.last_action
  end

  test "at 0d the event happens and the pool can't roll" do
    @pool.roll!(by: identities(:gwen), random: FixedDice.new([ 1, 1, 1, 1, 1, 1 ]))

    assert @pool.depleted?
    assert_equal "It arrives.", @pool.outcome
    assert_raises(ArgumentError) { @pool.roll!(by: identities(:gwen)) }
  end

  test "only a task roll that dropped nothing can be pushed" do
    brawl = pools(:brawl)
    assert brawl.pushable?

    brawl.push!(by: identities(:pip))
    assert_equal 3, brawl.size
    assert_equal "pushed", brawl.last_action
    assert_not brawl.pushable?

    @pool.roll!(by: identities(:gwen), random: FixedDice.new([ 6, 6, 6, 6, 6, 6 ]))
    assert_not @pool.pushable?, "pressure pools can't be pushed"
  end

  test "reset refills the pool and clears the last roll" do
    @pool.roll!(by: identities(:gwen), random: FixedDice.new([ 1, 1, 6, 6, 6, 6 ]))
    @pool.reset!

    assert_equal 6, @pool.size
    assert_empty @pool.last_dice
    assert_not @pool.resettable?
  end

  test "every roll, drop-first and push goes in the campaign log" do
    brawl = pools(:brawl)

    assert_difference -> { campaigns(:bramblewood).rolls.pool.count }, 3 do
      brawl.roll!(by: identities(:pip), random: FixedDice.new([ 4, 5, 6, 6 ]))
      brawl.push!(by: identities(:pip))
      brawl.roll!(by: identities(:pip), drop_first: true, random: FixedDice.new([ 1, 6 ]))
    end

    rolled, pushed, dropped_first = brawl.rolls.order(:id).last(3)
    assert_equal [ "rolled", [ 4, 5, 6, 6 ], 0, 4 ], rolled.values_at(:pool_action, :dice, :dropped, :remaining)
    assert_equal [ "pushed", [], 1, 3 ], pushed.values_at(:pool_action, :dice, :dropped, :remaining)
    assert_equal [ "rolled_after_drop", [ 1, 6 ], 2, 1 ], dropped_first.values_at(:pool_action, :dice, :dropped, :remaining)
    assert_equal "Barroom brawl", rolled.name
  end

  test "rolls on a hidden pool are for the GM only" do
    roll = pools(:ambush).roll!(by: identities(:gwen))

    assert roll.gm_only?
    assert_includes Roll.visible_to(memberships(:gwen_gm)), roll
    assert_not_includes Roll.visible_to(memberships(:pip_player)), roll
  end

  test "a power pool rolls as an action: highest die is the result, then 1-3s drop" do
    wand = campaigns(:bramblewood).pools.create!(name: "Blasting Wand", kind: "power", starting_size: 4)
    tibbs = characters(:tibbs)

    roll = wand.roll!(by: identities(:pip), as_action: true, thorns: 1, character: tibbs, spend_spark: 1,
      random: FixedDice.new([ 5, 2, 1, 4, 6, 3 ]))

    assert_equal 2, wand.size, "the 2 and 1 drop; the spark die never joins the pool"
    assert_equal [ 5, 2, 1, 4 ], wand.last_dice
    assert_equal [ [ 5, 2, 1, 4, 6 ], [ 3 ] ], [ roll.dice, roll.thorns ]
    assert_equal [ "perfect", 2, 1 ], [ roll.outcome, roll.dropped, roll.spark_spent ]
    assert_equal 0, tibbs.reload.spark
  end

  test "a disaster on a power pool gives its character spark" do
    wand = campaigns(:bramblewood).pools.create!(name: "Blasting Wand", kind: "power", starting_size: 2)

    roll = wand.roll!(by: identities(:pip), as_action: true, thorns: 1, character: characters(:tibbs), random: FixedDice.new([ 2, 3, 8 ]))
    assert_equal "disaster", roll.outcome
    assert roll.spark_gained?
    assert_equal 2, characters(:tibbs).reload.spark
    assert wand.depleted?
  end

  test "only power pools roll as an action, and only action rolls take thorns and spark" do
    wand = campaigns(:bramblewood).pools.create!(name: "Blasting Wand", kind: "power", starting_size: 4)

    assert_raises(ArgumentError) { @pool.roll!(by: identities(:gwen), as_action: true) }
    assert_raises(ArgumentError) { wand.roll!(by: identities(:gwen), thorns: 1) }
    assert_raises(ArgumentError) { wand.roll!(by: identities(:gwen), as_action: true, spend_spark: 1) }
    assert_raises(ArgumentError) { wand.roll!(by: identities(:gwen), as_action: true, character: characters(:loner)) }
    assert_raises(ArgumentError) { wand.roll!(by: identities(:pip), as_action: true, character: characters(:tibbs), spend_spark: 2) }
    assert_equal 4, wand.reload.size
  end

  test "a linked pool is written like the book, and starts on its first phase" do
    ogre = campaigns(:bramblewood).pools.create!(name: "Ogre", kind: "task", starting_size: 99, phases_text: "4d Claws + 2d Tail+ 6D  Body ")

    assert ogre.linked?
    assert_equal [ { "name" => "Claws", "size" => 4 }, { "name" => "Tail", "size" => 2 }, { "name" => "Body", "size" => 6 } ], ogre.phases
    assert_equal [ 0, "Claws", 4, 4 ], [ ogre.phase, ogre.phase_name, ogre.starting_size, ogre.size ]
    assert_equal "4d Claws + 2d Tail + 6d Body", ogre.reload.phases_text
  end

  test "linked phases need two or more, each with dice and a name" do
    [ "4d Claws", "4d Claws + Tail", "4d Claws + 0d Tail", "4d Claws + 21d Tail", "4d Claws + 2d " ].each do |text|
      pool = campaigns(:bramblewood).pools.new(name: "Ogre", starting_size: 4, phases_text: text)
      assert_not pool.valid?, text
      assert pool.errors[:phases].any?, text
    end
  end

  test "only the current phase drops; at 0d the next begins, and the last ends the pool" do
    ogre = campaigns(:bramblewood).pools.create!(name: "Ogre", starting_size: 2, phases_text: "2d Claws + 1d Body")

    roll = ogre.roll!(by: identities(:gwen), random: FixedDice.new([ 1, 2 ]))
    assert_equal [ 1, "Body", 1, 1 ], [ ogre.phase, ogre.phase_name, ogre.starting_size, ogre.size ]
    assert_not ogre.depleted?
    assert_equal [ "Claws", "1d Body", 0 ], [ roll.phase, roll.next_phase, roll.remaining ]

    roll = ogre.roll!(by: identities(:gwen), random: FixedDice.new([ 3 ]))
    assert ogre.depleted?
    assert_equal [ "Body", nil ], [ roll.phase, roll.next_phase ]

    ogre.reset!
    assert_equal [ 0, 2, 2 ], [ ogre.phase, ogre.starting_size, ogre.size ]
  end

  test "pushing a linked task pool's last die unlocks the next phase" do
    ogre = campaigns(:bramblewood).pools.create!(name: "Ogre", kind: "task", starting_size: 1, phases_text: "1d Claws + 4d Body")
    ogre.roll!(by: identities(:pip), random: FixedDice.new([ 6 ]))

    ogre.push!(by: identities(:pip))
    assert_equal [ "Body", 4 ], [ ogre.phase_name, ogre.size ]
  end

  test "players don't see hidden pools" do
    assert_includes Pool.visible_to(memberships(:gwen_gm)), pools(:ambush)
    assert_not_includes Pool.visible_to(memberships(:pip_player)), pools(:ambush)
  end

  test "size is limited to 1-20 dice" do
    assert_not Pool.new(campaign: campaigns(:bramblewood), name: "Too big", starting_size: 21).valid?
    assert_not Pool.new(campaign: campaigns(:bramblewood), name: "Empty", starting_size: 0).valid?
  end

  test "who may drop 1d before rolling" do
    assert pools(:brawl).drops_first_for?(gm: false), "a task pool, for a critical's greater effect"
    assert_not pools(:lookouts).drops_first_for?(gm: false)
    assert pools(:lookouts).drops_first_for?(gm: true), "the GM, with suspense"

    campaign = campaigns(:bramblewood)
    cleric = identities(:pip).characters.create!(name: "Ash", path: "Cleric", brawn: 2, agility: 1, wits: 2, presence: 3, campaign: campaign, level: 2, talent_keys: [ "lucky" ])
    cleric.refresh_talent_pools!(per: :session)
    assert cleric.talent_pools.find_by!(use_key: "channel-divinity/major-rite").drops_first_for?(gm: false), "a potent spell"
    assert_not cleric.talent_pools.find_by!(use_key: "lucky/luck").drops_first_for?(gm: true), "Luck never does"
  end

  test "a bonus-dice talent pool just rolls, never as an action" do
    cleric = identities(:pip).characters.create!(name: "Ash", path: "Cleric", brawn: 2, agility: 1, wits: 2, presence: 3,
      campaign: campaigns(:bramblewood), level: 2, talent_keys: [ "lucky" ])
    cleric.refresh_talent_pools!(per: :session)
    luck = cleric.talent_pools.find_by!(use_key: "lucky/luck")

    assert cleric.talent_pools.find_by!(use_key: "channel-divinity/major-rite").rolls_as_action?
    assert_not luck.rolls_as_action?
    assert_raises(ArgumentError) { luck.roll!(by: identities(:pip), as_action: true) }
  end

  test "a tick pool drops exactly 1d each time and is never rolled" do
    pool = campaigns(:bramblewood).pools.create!(name: "Torches burn down", kind: "timer", starting_size: 3, size: 3, tick: true)
    refute pool.rolls_as_action?
    refute pool.drops_first_for?(gm: true)

    pool.roll!(by: identities(:gwen))
    roll = pool.rolls.last
    assert_equal [ 2, "ticked", [] ], [ pool.reload.size, roll.pool_action, roll.dice ]
    assert_equal "Ticked: 1d dropped. 2d left.", ApplicationController.helpers.pool_roll_summary(roll)
  end
end
