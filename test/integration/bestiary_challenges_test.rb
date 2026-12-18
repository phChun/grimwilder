require "test_helper"

# Part 3 of the bestiary: a monster as a challenge (planned) or a pool (on the
# table), filled in by From the bestiary, remembered as monster_key.
class BestiaryChallengesTest < ActionDispatch::IntegrationTest
  setup do
    @tess = identities(:tess)
    @bell = @tess.adventures.create!(title: "The Drowned Bell", summary: "A bell rings under the sea.")
    @bridge = @bell.scene_plans.create!(title: "The Rotten Bridge")
    @campaign = campaigns(:bramblewood)
  end

  test "a monster's block as JSON, for the picker" do
    get monster_path("basilisk", format: :json)
    assert_response :success
    assert_equal({ "key" => "basilisk", "name" => "Basilisk", "role" => "lurker", "traits" => [ "Sluggish stealth", "Spiny hide", "Keen sense of smell" ], "moves" => [ "Petrifying gaze", "Bite & thrash", "Slink away" ] }, response.parsed_body)
  end

  test "the challenge form has From the bestiary, and saves the monster's key with the challenge" do
    sign_in_as @tess
    get new_adventure_challenge_path(@bell, scene: @bridge.id)
    assert_select "form[data-controller=bestiary-picker][data-bestiary-picker-url-value=?]", monster_path("__key__", format: :json) do
      assert_select "select[name='challenge[monster_key]'] optgroup[label=Demons] option[value=balor]", "Balor"
      assert_select "select[name='challenge[monster_key]'] option", Monster.all.size + 1
      assert_select "select[data-bestiary-picker-target=tier] option[value=elite][data-dice='6']"
      assert_select "input[name='challenge[name]'][data-bestiary-picker-target=name]"
      assert_select "input[name='challenge[size]'][data-bestiary-picker-target=size]"
      assert_select "input[name='challenge[traits][]'][data-bestiary-picker-target=trait]", ChallengeDetails::TRAIT_COUNT
      assert_select "input[name='challenge[moves][]'][data-bestiary-picker-target=move]", ChallengeDetails::MOVE_COUNT
    end

    post adventure_challenges_path(@bell), params: { challenge: { monster_key: "basilisk", name: "Basilisk in the Cistern", kind: "task", size: "6", scene_plan_id: @bridge.id,
      traits: [ "Spiny hide", "Keen sense of smell" ], moves: [ "Petrifying gaze", "Bite & thrash", "Slink away" ] } }
    challenge = @bell.challenges.find_by!(name: "Basilisk in the Cistern")
    assert_equal [ "basilisk", "Basilisk", [ "Spiny hide", "Keen sense of smell" ] ], [ challenge.monster_key, challenge.monster.name, challenge.traits ]

    get edit_adventure_challenge_path(@bell, challenge)
    assert_select "select[name='challenge[monster_key]'] option[selected][value=basilisk]"
  end

  test "the monster's key goes with the challenge: copied, published, run and placed" do
    @bell.challenges.create!(name: "Owlbear", size: 4, scene_plan: @bridge, monster_key: "owlbear", moves: [ "Crushing beak" ])

    assert_equal "owlbear", @bell.copy!(to: identities(:pip)).challenges.sole.monster_key
    snapshot_challenge = @bell.snapshot["scenes"].sole["challenges"].sole
    assert_equal "owlbear", snapshot_challenge["monster_key"]
    copied = Adventure::Blueprint.new(@bell.snapshot, key: "shared-test", author: "Tess").copy!(to: identities(:pip))
    assert_equal "owlbear", copied.challenges.sole.monster_key

    campaign = @bell.run!(gm: @tess)
    pool = campaign.adventure.challenges.sole.place!
    assert_equal [ "owlbear", "Owlbear" ], [ pool.monster_key, pool.monster.name ]
  end

  test "an unknown or blank key is harmless" do
    challenge = @bell.challenges.create!(name: "Tarrasque", size: 8, monster_key: "tarrasque")
    assert_nil challenge.monster
    assert_nil @bell.challenges.create!(name: "Goblins", size: 4, monster_key: " ").monster_key
  end

  test "the GM adds a pool from the bestiary; its card shows the monster's goals, senses and role to the GM" do
    sign_in_as identities(:gwen)
    get new_campaign_pool_path(@campaign)
    assert_select "form.pool-form[data-controller=bestiary-picker] select[name='pool[monster_key]']"
    assert_select "form.pool-form input[name='pool[starting_size]'][data-bestiary-picker-target=size]"

    post campaign_pools_path(@campaign), params: { pool: { monster_key: "basilisk", name: "Basilisk", kind: "task", starting_size: 4, traits: [ "Spiny hide" ], moves: [ "Petrifying gaze" ] } }
    pool = @campaign.pools.find_by!(name: "Basilisk")
    assert_equal "basilisk", pool.monster_key

    follow_redirect!
    assert_select "##{dom_id(pool)} .pool-card__monster" do
      assert_select "summary", /Basilisk\s*Lurker/
      assert_select "dd", "Wants to munch on a delicious statue, later."
      assert_select "dd", "chalky scent of ground stone, desiccated air"
      assert_select ".pool-card__monster-when", "When their cover is blown, it…"
      assert_select ".monster-role__suspense li", 6
      assert_select "a[href=?]", monster_path("basilisk")
    end
  end

  test "a pool with an unknown key shows no monster; players never see the fold" do
    @campaign.pools.create!(name: "Tarrasque", kind: "task", starting_size: 8, monster_key: "tarrasque")
    @campaign.pools.create!(name: "Owlbear", kind: "task", starting_size: 4, monster_key: "owlbear")

    sign_in_as identities(:gwen)
    get campaign_table_path(@campaign)
    assert_select ".pool-card__monster", 1

    sign_out
    sign_in_as identities(:pip)
    get campaign_path(@campaign)
    assert_no_match "pool-card__monster", response.body
    get character_path(characters(:tibbs))
    assert_no_match "Wants to protect its territory", response.body
  end

  test "with no monster, a tier and a role build the foe: the role's options carry its strengths, weakness and moves" do
    sign_in_as @tess
    get new_adventure_challenge_path(@bell)
    assert_select "select[name='challenge[role_key]'][data-bestiary-picker-target=role]" do
      assert_select "option", Monster::Role.all.size + 1
      assert_select "option[value=brute][data-weakness=impulsive][data-strengths=?][data-moves=?]", [ "unstoppable force", "towering resilience" ].to_json, [ "Wild smash", "Mad dash", "Wreak havoc" ].to_json, "Brute"
    end

    post adventure_challenges_path(@bell), params: { challenge: { monster_key: "", role_key: "brute", name: "Goblin raiders", kind: "task", size: "4",
      traits: [ "Unstoppable force", "Towering resilience" ], moves: [ "Wild smash", "Mad dash", "Wreak havoc" ] } }
    challenge = @bell.challenges.find_by!(name: "Goblin raiders")
    assert_equal [ nil, "brute", "Brute" ], [ challenge.monster_key, challenge.role_key, challenge.role.name ]

    get edit_adventure_challenge_path(@bell, challenge)
    assert_select "select[name='challenge[role_key]'] option[selected][value=brute]"
  end

  test "a challenge's role is its own, else its monster's usual one; the key goes with copies and placing" do
    assert_equal "Lurker", @bell.challenges.create!(name: "Basilisk", size: 4, monster_key: "basilisk").role.name
    assert_equal "Brute", @bell.challenges.create!(name: "Basilisk", size: 4, monster_key: "basilisk", role_key: "brute").role.name
    assert_nil @bell.challenges.create!(name: "Mystery", size: 4, role_key: "juggler").role

    @bell.challenges.delete_all
    @bell.challenges.create!(name: "Bandits", size: 4, scene_plan: @bridge, role_key: "marksman")
    assert_equal "marksman", @bell.copy!(to: identities(:pip)).challenges.sole.role_key
    assert_equal "marksman", @bell.snapshot["scenes"].sole["challenges"].sole["role_key"]
    assert_equal "marksman", @bell.run!(gm: @tess).adventure.challenges.sole.place!.role_key
  end

  test "a pool built from a role alone shows its strengths, weakness and suspense table to the GM" do
    sign_in_as identities(:gwen)
    post campaign_pools_path(@campaign), params: { pool: { monster_key: "", role_key: "marksman", name: "Bandit archers", kind: "task", starting_size: 4 } }
    pool = @campaign.pools.find_by!(name: "Bandit archers")
    assert_equal "marksman", pool.role_key

    follow_redirect!
    assert_select "##{dom_id(pool)} .pool-card__monster" do
      assert_select "summary", "Marksman"
      assert_select "dd", "Lethal Precision and Exceptional Range"
      assert_select "dd", "Panics Close Up"
      assert_select ".pool-card__monster-when", "When under pressure, it…"
      assert_select ".monster-role__suspense li", 6
      assert_select "a[href=?]", roles_monsters_path(anchor: "role-marksman")
    end
  end
end
