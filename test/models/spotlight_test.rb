require "test_helper"

class SpotlightTest < ActiveSupport::TestCase
  KEYS = %w[ action_roll vantage_thorns story_details story_roll defense_roll suspense pools assists quarrel montage challenge session_start rest_downtime crucibles ].freeze

  test "every spotlight has a name, pages and a short summary in our own words" do
    assert_equal KEYS.sort, Grimwild.spotlights.keys.sort
    Grimwild.spotlights.each do |key, spotlight|
      assert spotlight["name"].present?, key
      assert_match(/\A\d+(–\d+)?(, \d+(–\d+)?)*\z/, spotlight["pages"], "#{key}: pages like 12–14 or 13, 26")
      assert_includes 100..520, spotlight["summary"].length, "#{key}: two to four lines"
      assert_no_match(/\u0002/, spotlight["summary"], key)
    end
  end

  test "a scene's spotlight is one of them, or none" do
    plan = campaigns(:bramblewood).adventure!.scene_plans.create!(title: "The bridge", spotlight: "montage")
    assert_equal "Montage", plan.spotlight_rule["name"]

    plan.spotlight = "hide_and_seek"
    assert_not plan.valid?
    plan.spotlight = ""
    assert plan.valid?
    assert_nil plan.spotlight
    assert_nil plan.spotlight_rule
  end

  test "copies keep the spotlight" do
    adventure = identities(:tess).adventures.create!(title: "The Drowned Bell")
    adventure.scene_plans.create!(title: "The bell tolls", spotlight: "story_roll")
    assert_equal "story_roll", adventure.copy!(to: identities(:pip)).scene_plans.sole.spotlight
  end
end
