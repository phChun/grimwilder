require "test_helper"

class LibraryTest < ActionDispatch::IntegrationTest
  test "anyone can read the library, signed out too, and is asked to sign in to run one" do
    get library_adventures_path
    assert_response :success
    assert_select "a.campaign-card__link[href=?]", library_adventure_path("drowned_bell") do
      assert_select ".tool-card__name", "The Drowned Bell"
      assert_select ".campaign-card__role", "“The Drowned Bell” by Grimwilder"
    end

    get library_adventure_path("drowned_bell")
    assert_response :success
    assert_select "meta[name=description][content^=?]", "In the fen village of Saltmere"
    assert_select ".library-adventure__facts", /Linear: 12 scenes in 2 chapters/
    assert_equal [ "Overview", "Characters 5", "Salt and Fog 6", "The Bell Below 6" ], css_select(".adventure-tabs__link").map { _1.text.squish }
    assert_select ".adventure-tabs__link[aria-current=page]", "Overview"
    assert_select ".library-adventure__overview dd", /Linear: in a loose order/
    assert_select ".challenge-item__head strong", "The Tide-Saint Stirs"
    assert_select ".library-adventure__scene", 0, "scenes are in their chapters' tabs"

    get library_adventure_path("drowned_bell", chapter: 1)
    assert_select ".adventure-tabs__link[aria-current=page]", /Salt and Fog/
    assert_select ".scene-group__heading .eyebrow", "Chapter 1"
    assert_select ".library-adventure__scene", 6
    assert_select ".library-adventure__scene .gm-moves__note", "Under the water, the bell rings once."

    get library_adventure_path("drowned_bell", chapter: 2)
    assert_select ".library-adventure__scene", 6
    assert_select ".library-adventure__scene .scene-card__title", /\AScene 7: /, "numbers run on through the chapters"
    assert_select ".library-adventure__scene .chip--spotlight", "Spotlight: Montage"
    assert_select ".library-adventure__scene .scene-plans__notes", /Abeline wants it rung, Garrick wants it sunk/, "GM notes are open to read"
    assert_select ".challenge-item__head", /The Bell-Warden\s*4d Barnacled Shell \+ 4d The Tolling · Task pool/

    get library_adventure_path("drowned_bell", tab: "characters")
    assert_select ".library-adventure__characters > li.library-character", 5
    assert_select ".library-character", text: /Garrick Thole/ do |cards|
      garrick = cards.first
      assert_match(/Brawn\s*3/, garrick.text)
      assert_match(/Warrior \(battle plans, improvised weapons, and seawalls\)/, garrick.text)
      assert_match(/Bulwark:/, garrick.text, "talents with our summaries")
      assert_match(/Secret, for whoever plays them: Your brother rang the bell/, garrick.text)
      assert_match(/Wisp Callow: tense annoyance/, garrick.text)
    end
    assert_select ".library-adventure__actions a[href=?]", new_session_path, "Sign in to run it"
    assert_select ".library-adventure__actions form", 0

    get library_adventure_path("no-such-adventure")
    assert_response :not_found
  end

  test "signed in, copy one to your adventures, or run it" do
    tess = identities(:tess)
    sign_in_as tess

    get adventures_path
    assert_select ".page-header__lede a[href=?]", library_adventures_path

    get library_adventure_path("drowned_bell")
    assert_select ".library-adventure__actions form[action=?] button", library_adventure_run_path("drowned_bell"), "Run it"

    post library_adventure_copy_path("drowned_bell")
    copy = tess.adventures.standalone.sole
    assert_redirected_to adventure_path(copy)
    assert_equal [ "The Drowned Bell", 5 ], [ copy.title, copy.pregens.count ]

    post library_adventure_run_path("drowned_bell")
    campaign = tess.memberships.gm.order(:id).last.campaign
    assert_redirected_to campaign_path(campaign)
    assert_equal 5, campaign.characters.up_for_grabs.count
    follow_redirect!
    assert_select ".campaign-hero__credit", /From the library: “The Drowned Bell” by Grimwilder/
    assert_select ".campaign-hero__credit a[href=?]", library_adventure_path("drowned_bell"), "“The Drowned Bell” by Grimwilder"
  end

  test "over the plan's limit, Run it says why and makes nothing" do
    sign_in_as identities(:gwen)

    assert_no_difference -> { Campaign.count } do
      post library_adventure_run_path("drowned_bell")
    end
    assert_redirected_to library_adventure_path("drowned_bell")
    assert flash[:alert].present?
  end

  test "copying and running need an account" do
    post library_adventure_copy_path("drowned_bell")
    assert_redirected_to new_session_path
    post library_adventure_run_path("drowned_bell")
    assert_redirected_to new_session_path
  end
end
