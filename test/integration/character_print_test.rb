require "test_helper"

class CharacterPrintTest < ActionDispatch::IntegrationTest
  setup { @tibbs = characters(:tibbs) }

  test "the sheet on paper: laid out like the book's, filled in as the character stands" do
    @tibbs.update!(marked_agility: true, bloodied: true, conditions: [ { "name" => "4d poisoned", "lasts" => "session" } ], vex: "freeze",
      desires: [ "glory", "Wealth" ], not_desire: "power", arcs: [ "pay the debt" ], xp: 1)
    sign_in_as identities(:pip)

    get character_print_path(@tibbs)
    assert_response :success
    assert_select "link[rel=stylesheet][href*=print_sheet]"
    assert_select "link[rel=stylesheet][href*=application]", 0, "paper, not the night table"
    assert_select ".app-header", 0
    assert_select ".paper-bar a[href=?]", character_path(@tibbs)
    assert_select ".paper-bar button[data-action='print#print']", "Print"
    assert_select "[data-controller=print] .print-page[data-print-target=page]", 1, "no second page with nothing for it"

    assert_select ".pp-value--name", @tibbs.name
    assert_select ".pp-value", /shock of brown hair, cane/
    assert_select ".pp-stat", 4
    assert_select ".pp-stat:nth-child(2) .pp-stat__dice", "3d"
    assert_select ".pp-stat .pp-diamond.pp-filled", 1, "Agility's mark"
    assert_select ".pp-harm--bloodied .pp-diamond.pp-filled"
    assert_select ".pp-harm--rattled .pp-diamond.pp-filled", 0
    assert_select ".pp-conditions li", /poisoned \(4d\)/
    assert_select ".pp-vex--on", "freeze"
    assert_select ".pp-backgrounds li", /Charlatan: Social Graces, Spotting Marks, Timely Misdirects/
    assert_select "#pp-spark .pp-circle", 2
    assert_select "#pp-spark .pp-circle.pp-filled", 1
    assert_select "#pp-thread .pp-diamond.pp-filled", 2

    assert_select ".pp-title--path", /Rogue\s+Level 1/
    assert_select ".pp-subtitle", "Core talent"
    assert_select ".pp-talent__name", /Mastermind/i

    # Every trait and desire, theirs filled, the one they're not crossed; matched without minding case.
    assert_select ".pp-choice", Grimwild.traits.size + Grimwild.desires.size
    assert_equal %w[ Curious Rash Glory Wealth ], css_select(".pp-choice--yes").map { _1.text.squish.delete_suffix(" (yes)") }
    assert_equal %w[ Quiet Power ], css_select(".pp-choice--not").map { _1.text.squish.delete_suffix(" (not)") }
    assert_select ".pp-arcs li", "Pay the Debt"
    assert_select ".pp-xp .pp-box-mark", 2
    assert_select ".pp-xp .pp-box-mark.pp-filled", 1
    assert_select ".pp-credit", /Grimwild by J\. D\. Maxwell \(Oddity Press\), CC BY 4\.0.*unofficial/

    # The owner's ⋯ menu prints it, in a new tab.
    get character_path(@tibbs)
    assert_select "#character-options a[href=?][target=_blank]", character_print_path(@tibbs), "Print Tibbs"
  end

  test "arcana, items, gear and notes go on a second page" do
    @tibbs.update!(weapons: "a cane sword", notes: "Owes the Gilded Hand.")
    @tibbs.items.create!(name: "Lockpicks")
    sign_in_as identities(:pip)

    get character_print_path(@tibbs)
    assert_select ".print-page", 2
    assert_select ".print-page--more #pp-items ~ *", /Carrying: a cane sword/
    assert_select ".print-page--more", /Lockpicks/
    assert_select ".print-page--more .pp-notes", /Owes the Gilded Hand/
  end

  test "anyone who can read the sheet can print it; others get 404" do
    sign_in_as identities(:gwen)
    get character_print_path(@tibbs)
    assert_response :success, "the GM at Tibbs' table"

    sign_out
    sign_in_as identities(:stranger)
    get character_print_path(@tibbs)
    assert_response :not_found
  end
end
