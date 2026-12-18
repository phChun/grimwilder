require "test_helper"

# Grimwilder's own adventures start as config/adventures/*.yml, imported as
# official shared ones (Adventure::Official.import!). Each seed is imported,
# copied and run here, so a change to talents.yml, grimwild.yml or the
# crucibles can't quietly break one: each pre-gen must save as a Character
# under the adventure's rules. The fixture is The Drowned Bell's version 1.
class AdventureOfficialTest < ActiveSupport::TestCase
  setup { @gm = identities(:tess) }

  test "there's a starter, and every seed reads cleanly" do
    assert_includes Adventure::Official.seeds.map(&:key), "drowned_bell"
    Adventure::Official.seeds.each do |adventure|
      assert adventure.title.present?, adventure.key
      assert adventure.scenes.any?, adventure.key
      adventure.scenes.each do |scene|
        assert scene.spotlight.nil? || Grimwild.spotlights.key?(scene.spotlight), "#{adventure.key}: #{scene.title}'s spotlight"
        scene.crucible_keys.each { |key| assert Crucible.find(key), "#{adventure.key}: #{scene.title}'s crucible #{key}" }
        scene.gm_moves.each { |row| assert Grimwild.gm_move(row["move"]), "#{adventure.key}: #{scene.title}'s GM move #{row["move"]}" }
      end
      adventure.pregens.each do |pregen|
        Array(pregen["talent_keys"]).each { |key| assert Talent.find_by_key(key), "#{adventure.key}: #{pregen["name"]}'s talent #{key}" }
        assert_includes Grimwild.paths.keys, pregen["path"], "#{adventure.key}: #{pregen["name"]}"
      end
    end
  end

  test "importing brings each seed into an admin's adventures, listed as official version 1, once" do
    PublishedAdventure.official.delete_all
    ada = identities(:ada)

    imported = Adventure::Official.import!(by: ada)

    assert_equal Adventure::Official.seeds.map(&:key), imported.map(&:key)
    bell = Adventure::Library.find("drowned_bell")
    assert_equal [ "“The Drowned Bell” by Grimwilder", 1, true ], [ bell.credit, bell.version, bell.published.official? ]
    assert_equal [ "drowned_bell" ], Adventure::Library.official.map(&:key)
    mine = ada.adventures.standalone.find_by!(title: "The Drowned Bell")
    assert_equal [ nil, nil, bell.published ], [ mine.credit, mine.source_key, mine.publication ], "the admin's own, uncredited, so usage doesn't count it"
    assert_equal Adventure::Official.seed("drowned_bell").pregens.size, mine.pregens.count
    assert_empty Adventure::Official.import!(by: ada), "nothing twice"
    assert_raises(ArgumentError) { Adventure::Official.import!(by: identities(:tess)) }
  end

  test "every imported adventure copies whole, its characters valid under its rules" do
    PublishedAdventure.official.delete_all
    Adventure::Official.import!(by: identities(:ada))

    Adventure::Official.seeds.each do |seed|
      official = Adventure::Library.find(seed.key)
      copy = official.copy!(to: @gm)

      assert_equal [ seed.title, "“#{seed.title}” by Grimwilder", seed.key, @gm, nil ], [ copy.title, copy.credit, copy.source_key, copy.identity, copy.campaign ]
      assert_equal seed.groups.map(&:title), copy.scene_collections.ordered.map(&:title)
      assert_equal seed.scenes.map(&:title), copy.scene_plans.ordered.map(&:title)
      assert_equal seed.scenes.map(&:spotlight), copy.scene_plans.ordered.map(&:spotlight)
      assert_equal seed.all_challenges.size, copy.challenges.count
      assert_equal seed.pregens.size, copy.pregens.count
      copy.pregens.each do |character|
        assert character.valid?, "#{seed.key}: #{character.name}: #{character.errors.full_messages.to_sentence}"
        assert_equal seed.starting_level || 1, character.level, character.name
        assert_equal 1, character.talents_to_choose + character.talent_keys.size, "#{character.name}: one talent at the start"
        assert_empty character.talent_keys - Talent.all.map(&:key)
      end
    end
  end

  test "The Drowned Bell: complete level 1 characters with their picks made and a secret each, two chapters, a linked challenge and a hidden campaign clock" do
    copy = Adventure::Library.find("drowned_bell").copy!(to: @gm)

    assert_equal [ 1, [], true, 3, 5 ], [ copy.starting_level, copy.optional_rules, copy.pregens_only?, copy.players_min, copy.players_max ]
    assert_equal [ "Salt and Fog", "The Bell Below" ], copy.scene_collections.ordered.map(&:title)
    assert_equal [ 6, 6 ], copy.scene_collections.ordered.map { _1.scene_plans.count }
    copy.scene_plans.where.not(title: "Before the Bridge").each { |plan| assert plan.spotlight_rule, "#{plan.title} teaches a rule" }
    garrick = copy.pregens.find_by!(name: "Garrick Thole")
    assert_equal [ 1, 8, [ "bulwark" ], 0 ], [ garrick.level, Grimwild::STATS.sum { garrick.stat(_1) }, garrick.talent_keys, garrick.talents_to_choose ]
    assert_equal [ "a broad, scarred back", "a carter's whip on his belt", "salt in his beard" ], garrick.features, "a quoted comma stays in its feature"
    assert_equal [ "Warrior", "Commoner" ], garrick.backgrounds.map { _1["name"] }
    assert_includes garrick.bonds, { "to" => "Wisp Callow", "bond" => "tense annoyance" }
    copy.pregens.each do |character|
      assert character.secret.present?, "#{character.name} has a secret"
      character.talent_entries.flat_map { |talent| Array(talent.try(:choices)) }.each do |choice|
        assert_equal character.choice_slots(choice), character.picks_for(choice).size, "#{character.name}: #{choice.label} all picked"
      end
    end
    warden = copy.challenges.find_by!(name: "The Bell-Warden")
    assert_equal [ "4d Barnacled Shell + 4d The Tolling", "The Bell-Warden" ], [ warden.dice_label, warden.scene_plan.title ]
    assert copy.challenges.adventure_wide.find_by!(name: "The Tide-Saint Stirs").hidden?
  end

  test "running one makes a campaign with its characters up for grabs, and leaves no copy behind" do
    official = Adventure::Library.find("drowned_bell")

    campaign = assert_no_difference -> { @gm.adventures.standalone.count } do
      official.run!(gm: @gm)
    end

    assert_equal [ official.title, official.credit, "drowned_bell", false ], [ campaign.name, campaign.adventure.credit, campaign.adventure.source_key, campaign.players_make_characters? ]
    assert_equal official.pregens.map { _1["name"] }.sort, campaign.characters.up_for_grabs.map(&:name).sort
    assert campaign.pools.find_by!(name: "The Tide-Saint Stirs").hidden?
    assert_equal 1, campaign.starting_level
  end

  test "over the plan's limit, running builds nothing" do
    gwen = identities(:gwen)
    assert_no_difference [ -> { Campaign.count }, -> { Adventure.count }, -> { Character.count } ] do
      assert_raises(ActiveRecord::RecordInvalid) { Adventure::Library.find("drowned_bell").run!(gm: gwen) }
    end
  end
end
