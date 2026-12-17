require "test_helper"

class CharacterPregensTest < ActiveSupport::TestCase
  setup do
    @tess = identities(:tess)
    @bell = @tess.adventures.create!(title: "The Drowned Bell", optional_rules: [ "level_zero" ], starting_level: 0, allowed_paths: [ "Fighter", "Rogue", "Cleric" ], pregens_only: true)
  end

  def pregen(**attributes)
    @tess.characters.create!({ name: "Maud", path: "Fighter", adventure: @bell, brawn: 2, agility: 2, wits: 2, presence: 1, talent_keys: [ "bulwark" ] }.merge(attributes))
  end

  test "a pre-gen takes its adventure's rules: its starting level, level 0 and open paths" do
    maud = pregen
    assert_equal [ 0, true, true ], [ maud.level, maud.level_zero, maud.pregen? ]
    assert_not @tess.characters.new(name: "Wiz", path: "Wizard", adventure: @bell, brawn: 1, agility: 2, wits: 2, presence: 2).valid?, "a path the adventure keeps closed"
    assert_not @tess.characters.new(name: "Big", path: "Rogue", adventure: @bell, brawn: 2, agility: 2, wits: 2, presence: 2).valid?, "4 points at level 0"
  end

  test "a pre-gen is its adventure owner's, at no table" do
    assert_not identities(:pip).characters.new(name: "Stray", path: "Rogue", adventure: @bell, brawn: 1, agility: 2, wits: 2, presence: 2).valid?
    assert_not @tess.characters.new(name: "Seated", path: "Rogue", adventure: @bell, campaign: Campaign.create_with_gm!(name: "Elsewhere", gm: @tess), brawn: 1, agility: 2, wits: 2, presence: 2).valid?
    plan = campaigns(:bramblewood).adventure!
    assert_not identities(:gwen).characters.new(name: "Planned", path: "Rogue", adventure: plan, brawn: 1, agility: 2, wits: 2, presence: 2).valid?, "a campaign's copy has no pre-gens"
  end

  test "pre-gens aren't the owner's own characters, can't be seated and don't play" do
    maud = pregen
    own = @tess.characters.create!(name: "Mine", path: "Rogue", brawn: 1, agility: 3, wits: 2, presence: 2)

    assert_equal [ own ], @tess.characters.own.to_a
    assert_not maud.seatable_by?(@tess)
    assert_raises(ArgumentError) { maud.seat!(Campaign.create_with_gm!(name: "Elsewhere", gm: @tess), by: @tess) }
    assert_not maud.in_play?
    assert own.in_play?
  end

  test "copying the adventure copies its pre-gens for the new owner" do
    maud = pregen(bonds: [ { "to" => "Bram", "bond" => "Rivals" } ])
    maud.update!(spark: 2)

    copy = @bell.copy!(to: identities(:pip))

    copied = copy.pregens.sole
    assert_equal [ "Maud", identities(:pip), copy, nil, 0, [ { "to" => "Bram", "bond" => "Rivals" } ] ],
      [ copied.name, copied.identity, copied.adventure, copied.campaign, copied.spark, copied.bonds ]
    assert_equal maud, @bell.pregens.sole, "the original keeps its own"
  end

  test "running puts copies at the table, up for grabs, for a player to claim" do
    maud = pregen
    campaign = @bell.run!(gm: @tess)

    held = campaign.characters.up_for_grabs.sole
    assert_equal [ "Maud", @tess, nil, 0 ], [ held.name, held.identity, held.adventure, held.level ]
    assert_not campaign.players_make_characters?
    assert_equal maud, @bell.pregens.reload.sole, "the adventure keeps its pre-gen"

    campaign.memberships.create!(identity: identities(:pip), role: :player)
    held.claim!(by: identities(:pip))
    assert_equal [ identities(:pip), false ], [ held.reload.identity, held.up_for_grabs? ]
    assert held.in_play?
  end

  test "deleting the adventure deletes its pre-gens" do
    maud = pregen
    @bell.destroy!
    assert_not Character.exists?(maud.id)
  end
end
