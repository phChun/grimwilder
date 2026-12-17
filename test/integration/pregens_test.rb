require "test_helper"

class PregensTest < ActionDispatch::IntegrationTest
  setup do
    @tess = identities(:tess)
    @bell = @tess.adventures.create!(title: "The Drowned Bell", optional_rules: [ "level_zero" ], starting_level: 0, pregens_only: true)
  end

  test "the owner adds a pre-gen with the normal form, and it stays with the adventure" do
    sign_in_as @tess

    get adventure_path(@bell, tab: "characters")
    assert_select "details#pregens a.add-card[href=?]", new_character_path(adventure_id: @bell.id), /Create new character/
    assert_select "details#pregens .field__hint", /Players pick from these/
    assert_select "details#pregens .sheet-fold__title", /Make Characters/

    get new_character_path(adventure_id: @bell.id)
    assert_select "h1", "New character"
    assert_select ".page-header .eyebrow a[href=?]", adventure_path(@bell, tab: "characters", anchor: "pregens")
    assert_select "input[type=hidden][name='character[adventure_id]'][value=?]", @bell.id.to_s
    assert_select "select[name='character[campaign_id]']", 0
    assert_select ".field__hint", /New characters at The Drowned Bell start at level 0/
    assert_select ".tabs__link[aria-current=page]", "Adventures"

    post characters_path, params: { character: { name: "Maud", path: "Fighter", adventure_id: @bell.id, brawn: 2, agility: 2, wits: 2, presence: 1 } }
    maud = @bell.pregens.sole
    assert_redirected_to new_character_talent_path(maud)
    assert_equal [ 0, @tess ], [ maud.level, maud.identity ]

    get characters_path
    assert_select ".character-list__card", { text: /Maud/, count: 0 }, "pre-gens aren't on the Characters page"

    get character_path(maud)
    assert_select ".identity__line", /made for The Drowned Bell/
    assert_select ".identity__line a[href=?]", adventure_path(@bell, tab: "characters", anchor: "pregens"), "The Drowned Bell"
    assert_select "#character-options form[action=?]", character_archive_path(maud), 0
    assert_select "#character-options a[href=?]", edit_character_path(maud, anchor: "story-ends"), 0
    get edit_character_path(maud)
    assert_select "#at-the-table", 0
    assert_select "#story-ends", 0
    assert_select "#archive", 0

    patch character_path(maud), params: { character: { name: "Maud the Bold", adventure_id: "" } }
    assert_equal [ "Maud the Bold", @bell ], [ maud.reload.name, maud.adventure ]

    patch character_seat_path(maud), params: { campaign_id: Campaign.create_with_gm!(name: "Elsewhere", gm: @tess).id }
    assert_nil maud.reload.campaign

    get adventure_path(@bell, tab: "characters")
    assert_select "details#pregens .tool-card__name", "Maud the Bold"
    delete character_path(maud)
    assert_redirected_to adventure_path(@bell, tab: "characters", anchor: "pregens")
    assert_empty @bell.pregens
  end

  test "no one adds a pre-gen to someone else's adventure" do
    sign_in_as identities(:pip)

    get new_character_path(adventure_id: @bell.id)
    assert_select "input[name='character[adventure_id]']", 0
    post characters_path, params: { character: { name: "Stray", path: "Rogue", adventure_id: @bell.id, brawn: 1, agility: 2, wits: 2, presence: 2, level_zero: "1" } }
    assert_response :unprocessable_entity
    assert_empty @bell.pregens
  end

  test "a run campaign offers the pre-gens up for grabs" do
    @tess.characters.create!(name: "Maud", path: "Fighter", adventure: @bell, brawn: 2, agility: 2, wits: 2, presence: 1)
    sign_in_as @tess

    post adventure_run_path(@bell)
    campaign = @tess.memberships.gm.order(:id).last.campaign
    follow_redirect!
    assert_select "body", /Maud/
    assert_equal [ "Maud" ], campaign.characters.up_for_grabs.map(&:name)

    get adventure_path(campaign.adventure)
    assert_select "details#pregens", 0, "at a table, they're the campaign's up-for-grabs characters"
  end
end
