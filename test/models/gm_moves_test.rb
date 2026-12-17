require "test_helper"

class GmMovesTest < ActiveSupport::TestCase
  test "the book's eight moves, four of each kind, each with a page and a summary of our own" do
    assert_equal %w[ build_up clue_in foreshadow resolve complicate_things counter hit_hard lock_down ], Grimwild.gm_moves.keys
    assert_equal({ "suspense" => 4, "impact" => 4 }, Grimwild.gm_moves.values.map { _1["kind"] }.tally)
    Grimwild.gm_moves.each do |key, move|
      assert move["name"].present?, key
      assert_includes 97..102, move["page"], key
      assert_includes 20..140, move["summary"].length, key
    end
  end

  test "a scene keeps up to three known moves, once each, with tidy notes" do
    plan = campaigns(:bramblewood).adventure!.scene_plans.create!(title: "The bridge", gm_moves: {
      "0" => { "move" => "foreshadow", "note" => "  The planks   creak. " }, "1" => { "move" => "", "note" => "dropped" },
      "2" => { "move" => "foreshadow" }, "3" => { "move" => "nonsense" }, "4" => { "move" => "hit_hard" }, "5" => { "move" => "lock_down", "note" => "x" * 200 }, "6" => { "move" => "resolve" }
    })
    assert_equal [ { "move" => "foreshadow", "note" => "The planks creak." }, { "move" => "hit_hard" }, { "move" => "lock_down", "note" => "x" * ScenePlan::GM_MOVE_NOTE_LIMIT } ], plan.gm_moves
  end

  test "copies, runs and shared snapshots keep a scene's moves" do
    tess = identities(:tess)
    adventure = tess.adventures.create!(title: "Mirefall", summary: "A bridge.")
    adventure.scene_plans.create!(title: "The bridge", gm_moves: [ { "move" => "build_up", "note" => "What do they carry?" } ])
    moves = [ { "move" => "build_up", "note" => "What do they carry?" } ]

    assert_equal moves, adventure.copy!(to: identities(:pip)).scene_plans.sole.gm_moves
    publication = adventure.publish!(by: tess).tap(&:approve!)
    assert_equal moves, Adventure::Library.find(publication.key).scenes.sole.gm_moves
    assert_equal moves, Adventure::Library.find(publication.key).run!(gm: tess).adventure.scene_plans.sole.gm_moves
    assert_equal [ "foreshadow", "hit_hard" ], Adventure::Official.find("drowned_bell").scenes.find { _1.title == "Low Tide" }.gm_moves.map { _1["move"] }
  end
end
