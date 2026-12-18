require "test_helper"

class MonstersControllerTest < ActionDispatch::IntegrationTest
  test "the bestiary lists every monster, the book's categories first and the rest by letter, no account needed" do
    get monsters_path
    assert_response :success
    assert_select "h1", "Bestiary"
    assert_select ".crucible-group h2", text: "Demons"
    assert_select ".crucible-group h2", text: "Fey"
    assert_select ".crucible-group h2", text: "B"
    assert_select "li[data-catalog-filter-target=item]", Monster.all.size
    assert_select "li[data-facet=lurker] a[href=?]", monster_path("basilisk"), text: /Basilisk.*Lurker · pg. 147/m
    assert_select "li[data-search*='petrifying gaze']"
  end

  test "it can be narrowed by role" do
    get monsters_path
    assert_select "select[data-catalog-filter-target=facet] option", Monster::Role.all.size + 1
    assert_select "select[data-catalog-filter-target=facet] option[value=brute]", "Brute"
  end

  test "a monster's page: its block, its table's crucible, and its role" do
    get monster_path("basilisk")
    assert_response :success
    assert_select "h1", "Basilisk"
    assert_select ".monster__meta a[href=?]", roles_monsters_path(anchor: "role-lurker"), "Lurker"
    assert_select ".monster-block li", "Petrifying gaze"
    assert_select ".monster-block li", "Wants to munch on a delicious statue, later."
    assert_select ".monster-facts dd", "chalky scent of ground stone, desiccated air"
    assert_select ".monster__colour", 3
    assert_select "turbo-frame#crucible[src=?]", crucible_path("monster_hiding_spots", embed: 1)
    assert_select "#role-lurker h2", "As a lurker"
    assert_select "#role-lurker .monster-role__suspense li", 6
  end

  test "a monster whose table isn't a crucible yet names it; the Balor shows its scene" do
    get monster_path("owlbear")
    assert_select "#monster-table", "Victims, still fresh"
    assert_select "turbo-frame#crucible", 0
    assert_match "isn't in Grimwilder's crucibles yet", response.body

    get monster_path("balor")
    assert_select ".monster-scene h2", "Hell to pay"
    assert_select ".monster-block li", text: "Hell to pay", count: 0
    assert_select ".eyebrow", /Demons/
  end

  test "an unknown monster is a 404" do
    get monster_path("tarrasque")
    assert_response :not_found
  end

  test "roles and tiers" do
    get roles_monsters_path
    assert_response :success
    assert_select ".monster-tier h3", Monster::Tier.all.size
    assert_select ".monster-role", Monster::Role.all.size
    assert_select "#role-brute h2", "Brute"
    assert_select "#role-brute .monster-role__when", "When challenged or taunted, it…"
  end

  test "the crucibles' Monsters group links here, the toolkit lists it, and the sitemap has every monster" do
    get crucibles_path
    assert_select "h2 a[href=?]", monsters_path

    get root_path
    assert_select "a[href=?]", monsters_path

    get sitemap_path
    assert_includes response.body, monsters_url
    assert_includes response.body, roles_monsters_url
    assert_includes response.body, monster_url("owlbear")
  end
end
