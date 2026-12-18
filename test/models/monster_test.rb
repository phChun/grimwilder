require "test_helper"

class MonsterTest < ActiveSupport::TestCase
  test "every monster block is whole: unique keys, a known role and crucible, 1–3 traits, 3 moves, 2 goals, 3 sensories" do
    monsters = Monster.all
    assert_equal 90, monsters.size
    assert_equal monsters.size, monsters.map(&:key).uniq.size

    monsters.each do |monster|
      assert_kind_of Monster::Role, monster.role, monster.key
      assert_kind_of Crucible, monster.crucible, monster.key if monster.crucible_key
      assert_includes Monster::CATEGORIES.keys, monster.category, monster.key if monster.category
      assert_includes 146..172, monster.page, monster.key
      assert_includes 1..3, monster.traits.size, "#{monster.key} traits"
      assert_equal 3, monster.moves.size, "#{monster.key} moves"
      assert_includes [ 1, 3 ], monster.palette.size, "#{monster.key} palette: three colours, or one phrase"
      assert_match(/\AWants /, monster.wants, monster.key)
      assert_match(/\ADoesn’t want /, monster.doesnt_want, monster.key)
      assert_equal Monster::SENSES, monster.sensories.keys, monster.key
      assert [ monster.details, monster.table, *monster.sensories.values, *monster.traits, *monster.moves, *monster.palette ].all?(&:present?), "#{monster.key} has a blank"
    end
  end

  test "no hyphenation marks are left from the PDF's text layer" do
    text = [ File.read(Rails.root.join("config/monsters.yml")), File.read(Rails.root.join("config/monster_roles.yml")) ].join
    assert_no_match(/\u0002|\\x02/, text)
    assert_match "beyond comprehension", Monster.find("kraken").details
    assert_match "razor-sharp", Monster.find("dire_eagle").details
  end

  test "blocks checked against the book" do
    basilisk = Monster.find("basilisk")
    assert_equal [ 147, "lurker", [ "Sluggish stealth", "Spiny hide", "Keen sense of smell" ], [ "Petrifying gaze", "Bite & thrash", "Slink away" ], "monster_hiding_spots" ],
      [ basilisk.page, basilisk.role_key, basilisk.traits, basilisk.moves, basilisk.crucible_key ]

    owlbear = Monster.find("owlbear")
    assert_equal [ "brute", [ "Nocturnal hunter", "Lumbering speed" ], "Victims, still fresh", nil ], [ owlbear.role_key, owlbear.traits, owlbear.table, owlbear.crucible ]

    fire_giant = Monster.find("fire_giant")
    assert_equal [ "Fire Giant", "Giant", [ "Flaming hammer", "Hurl magma", "Blaze wave" ] ], [ fire_giant.name, fire_giant.category, fire_giant.moves ]

    assert_equal [ "Ancient intelligence", "Endless tentacles", "Telepathic speech" ], Monster.find("kraken").traits

    balor = Monster.find("balor")
    assert_equal [ 3, "Hell to pay" ], [ balor.moves.size, balor.scene_title ]
    assert_not_includes balor.moves, "Hell to pay", "a scene's heading, not a move"
    assert_match "cathedral erupts in flames", balor.scene
  end

  test "find raises for an unknown key; find_by doesn't" do
    assert_raises(ActiveRecord::RecordNotFound) { Monster.find("tarrasque") }
    assert_nil Monster.find_by("tarrasque")
    assert_nil Monster.find_by(nil)
    assert_equal "Owlbear", Monster.find_by("owlbear").name
  end

  test "grouped: the book's categories first, then the rest by letter, A–Z" do
    groups = Monster.grouped
    assert_equal %w[ Demons Devils ], groups.first(2).map(&:first)
    assert_equal [ "Dire animals", "Elementals", "Fey", "Giants", "Hags", "Undead" ], groups[2, 6].map(&:first)
    letters = groups.drop(8).map(&:first)
    assert_equal letters.sort, letters
    assert letters.all? { _1.match?(/\A[A-Z]\z/) }
    assert_equal 90, groups.sum { _2.size }
    assert_includes groups.to_h["B"].map(&:name), "Basilisk"
    assert_includes groups.to_h["Giants"].map(&:name), "Fire Giant"
  end

  test "search text covers the name, role, traits, moves and sensories" do
    text = Monster.find("basilisk").search_text
    %w[ basilisk lurker spiny petrifying chalky ].each { assert_includes text, _1 }
  end

  test "the combat kit: four tiers and ten roles, each with 2 strengths, a weakness, 3 moves and a d6 of suspense" do
    assert_equal %w[ mook tough elite boss ], Monster::Tier.all.map(&:key)
    Monster::Tier.all.each { |tier| assert tier.blurb.present? && tier.examples.size == 3, tier.key }

    roles = Monster::Role.all
    assert_equal 10, roles.size
    assert_equal roles.size, roles.map(&:key).uniq.size
    roles.each do |role|
      assert_equal 2, role.strengths.size, role.key
      assert role.weakness.present?, role.key
      assert_equal 3, role.moves.size, role.key
      assert_match(/…\z/, role.suspense.when, role.key)
      assert_equal 6, role.suspense.rows.size, role.key
    end
    lurker = Monster::Role.find("lurker")
    assert_equal [ [ "perfectly silent", "watchful" ], "fragile when revealed", [ "Ambush", "Vanish", "Misdirect" ], "When their cover is blown, it…" ],
      [ lurker.strengths, lurker.weakness, lurker.moves, lurker.suspense.when ]
  end
end
