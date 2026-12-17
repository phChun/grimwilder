require "test_helper"

class LibraryPublishingTest < ActionDispatch::IntegrationTest
  setup do
    @tess, @pip, @ada = identities(:tess), identities(:pip), identities(:ada)
    @mire = @tess.adventures.create!(title: "Mirefall", summary: "A bridge, a toll, a flood.")
    @mire.scene_plans.create!(title: "The bridge")
  end

  test "an author shares under CC BY 4.0, an admin approves, and it's in the library for anyone to run" do
    sign_in_as @tess
    get adventure_path(@mire, tab: "overview")
    assert_select "details#sharing" do
      assert_select ".sheet-fold__title small", "not shared"
      assert_select "input[type=checkbox][name=licence][required]"
      assert_select ".sharing__actions button[type=submit][form=adventure_share]", "Send for review"
      assert_select "a[href=?][rel~=license]", PublishedAdventure::LICENCE_URL, "CC BY 4.0"
    end

    post adventure_publication_path(@mire)
    assert_redirected_to adventure_path(@mire, anchor: "sharing")
    assert_nil @mire.reload.publication, "not without agreeing to the licence"

    post adventure_publication_path(@mire), params: { licence: "1" }
    publication = @mire.reload.publication
    assert publication.waiting?
    follow_redirect!
    assert_select "details#sharing .sheet-fold__title small", "waiting for review"
    get library_adventures_path
    assert_select ".tool-card__name", text: "Mirefall", count: 0

    sign_out
    sign_in_as @ada
    get admin_root_path
    assert_select ".admin-nav a[href=?] .admin-nav__count", admin_published_adventures_path, "1 to review"
    get admin_published_adventures_path
    assert_select ".admin-review-list a[href=?]", library_adventure_path(publication.key), "Mirefall"
    assert_select ".admin-review__chips .badge", "Version 1 waiting"

    # Not listed yet: only admins can open its library page, which gives them the review.
    get library_adventure_path(publication.key)
    assert_select ".admin-library", /Version 1 is waiting for review/
    assert_select ".library-adventure__actions a[data-turbo-frame=modal][href=?]", new_admin_published_adventure_review_path(publication), "Review"
    assert_select ".library-adventure__actions a", { text: "Take down", count: 0 }, "nothing listed to take down"
    assert_select ".library-adventure__actions form", 0, "nothing to run or copy until it's listed"
    assert_equal [ "Overview", "Scenes 1", "Reports 0" ], css_select(".adventure-tabs__link").map { _1.text.squish }
    get library_adventure_path(publication.key, chapter: "none")
    assert_select ".library-adventure__scene .scene-card__title", /The bridge/

    get new_admin_published_adventure_review_path(publication)
    assert_select "turbo-frame#modal form[action=?][data-modal-submit]:not([data-turbo-frame])", admin_published_adventure_review_path(publication) do
      assert_select "input[type=radio][name=decision][value=approve][checked]"
      assert_select "input[type=radio][name=decision][value=decline]"
      assert_select "textarea[name=note]"
    end
    post admin_published_adventure_review_path(publication), params: { decision: "approve", note: "Lovely bridge." }
    assert_redirected_to library_adventure_path(publication.key)
    assert publication.reload.listed?
    get admin_published_adventures_path
    assert_select ".empty", "Nothing needs a look."

    sign_out
    get library_adventures_path
    assert_select "#library-shared ~ ul .campaign-card__role", "“Mirefall” by Tess (CC BY 4.0)"
    get library_adventure_path(publication.key)
    assert_select ".library-adventure__facts a[href=?]", PublishedAdventure::LICENCE_URL, "CC BY 4.0"
    assert_select ".library-adventure__facts span", "version 1"
    assert_select ".library-adventure__facts", /Not run yet/
    assert_select "#report", 0, "signed out, no report"

    sign_in_as @pip
    post library_adventure_copy_path(publication.key)
    assert_equal "“Mirefall” by Tess (CC BY 4.0)", @pip.adventures.standalone.sole.credit
    get library_adventure_path(publication.key)
    assert_select ".library-adventure__facts", /Copied once/
  end

  test "a report goes to admin, who can take the adventure down; the author sees why" do
    publication = @mire.publish!(by: @tess).tap(&:approve!)

    sign_in_as @tess
    get library_adventure_path(publication.key)
    assert_select "#report", 0, "not on your own"
    post library_adventure_report_path(publication.key), params: { reason: "Mine" }
    assert_response :not_found
    sign_out

    sign_in_as @pip
    get library_adventure_path(publication.key)
    assert_select "#report form[action=?]", library_adventure_report_path(publication.key)
    post library_adventure_report_path(publication.key), params: { reason: "It copies a published book." }
    assert_redirected_to library_adventure_path(publication.key)
    assert_equal [ "It copies a published book.", @pip ], publication.reports.sole.then { [ _1.reason, _1.identity ] }
    sign_out

    sign_in_as @ada
    get admin_published_adventures_path
    assert_select ".admin-review__chips .badge", "1 report"
    get library_adventure_path(publication.key)
    assert_select ".admin-library a[href=?]", library_adventure_path(publication.key, tab: "reports"), "1 open report"
    assert_select ".library-adventure__actions a[data-turbo-frame=modal][href=?]", new_admin_published_adventure_listing_path(publication), "Take down"
    assert_select ".library-adventure__actions form button", "Run it", "beside Run it and Copy"
    assert_select ".library-adventure__actions .library-adventure__divider ~ a.button--delete", "Take down"
    get library_adventure_path(publication.key, tab: "reports")
    assert_select ".adventure-tabs__link[aria-current=page]", "Reports 1"
    assert_select ".admin-review__reason", "It copies a published book."

    get new_admin_published_adventure_listing_path(publication)
    assert_select "turbo-frame#modal form[action=?][data-modal-submit] textarea[name=note]", admin_published_adventure_listing_path(publication)
    delete admin_published_adventure_listing_path(publication), params: { note: "Copies a published book." }
    assert_redirected_to library_adventure_path(publication.key)
    assert_not publication.reload.listed?
    get library_adventure_path(publication.key)
    assert_select ".admin-library", /Taken down: Copies a published book/
    sign_out
    get library_adventure_path(publication.key)
    assert_response :not_found, "out of the library for everyone else"

    sign_in_as @tess
    get adventure_path(@mire, tab: "overview")
    assert_select "details#sharing .form-error", /took it out of the library: Copies a published book/
  end

  test "a declined one tells its author why, and only admins review" do
    publication = @mire.publish!(by: @tess)

    sign_in_as @pip
    get admin_published_adventures_path
    assert_response :not_found
    post admin_published_adventure_review_path(publication), params: { decision: "approve" }
    assert_response :not_found
    sign_out

    sign_in_as @ada
    post admin_published_adventure_review_path(publication), params: { decision: "decline", note: "  " }
    assert_response :unprocessable_entity
    assert_select "turbo-frame#modal .form-error[role=alert]", /a decline needs a comment/, "the refusal shows in the modal"
    assert_select "turbo-frame#modal input[type=radio][name=decision][value=decline][checked]", 1, "keeping what was picked"
    assert publication.reload.waiting?, "a decline with no comment changes nothing"
    post admin_published_adventure_review_path(publication), params: { decision: "decline", note: "Add a second scene." }
    assert_redirected_to admin_published_adventures_path, "never listed, so back to the list"
    sign_out

    sign_in_as @tess
    get adventure_path(@mire, tab: "overview")
    assert_select "details#sharing .form-error", "Not approved: Add a second scene."
  end

  test "an admin makes an adventure official: listed first at its slug, credited to Grimwilder only when an admin owns it" do
    tides = @ada.adventures.create!(title: "The Second Tide", summary: "The bell rings again.")
    tides.scene_plans.create!(title: "High water")
    publication = tides.publish!(by: @ada).tap(&:approve!)
    gm_one = @mire.publish!(by: @tess).tap(&:approve!)

    sign_in_as @ada
    get library_adventure_path(publication.key)
    assert_select ".library-adventure__actions a[data-turbo-frame=modal][href=?]", new_admin_published_adventure_official_path(publication), "Make official"
    get new_admin_published_adventure_official_path(publication)
    assert_select "turbo-frame#modal form[data-modal-submit] input[name=slug][value=second_tide]"
    post admin_published_adventure_official_path(publication), params: { slug: "drowned_bell" }
    assert_response :unprocessable_entity, "taken"
    assert_select "turbo-frame#modal .form-error", /Slug has already been taken/
    post admin_published_adventure_official_path(publication), params: { slug: "second_tide" }
    assert_redirected_to library_adventure_path("second_tide")
    follow_redirect!
    assert_select ".library-adventure__actions a", { text: "Make official", count: 0 }
    sign_out

    get library_adventures_path
    assert_equal [ "“The Drowned Bell” by Grimwilder", "“The Second Tide” by Grimwilder" ], css_select("#library-official ~ ul .campaign-card__role").map(&:text)
    assert_select "#library-shared ~ ul .campaign-card__role", "“Mirefall” by Tess (CC BY 4.0)"

    sign_in_as @ada
    get library_adventure_path(gm_one.key)
    assert_select ".library-adventure__actions a[href=?]", new_admin_published_adventure_official_path(gm_one), "Make official"
    get new_admin_published_adventure_official_path(gm_one)
    assert_select ".page-header__lede", /stays credited to Tess, under CC BY 4.0/
    post admin_published_adventure_official_path(gm_one), params: { slug: "mirefall" }
    assert_redirected_to library_adventure_path("mirefall")
    sign_out
    get library_adventures_path
    assert_equal [ "“The Drowned Bell” by Grimwilder", "“The Second Tide” by Grimwilder", "“Mirefall” by Tess (CC BY 4.0)" ], css_select("#library-official ~ ul .campaign-card__role").map(&:text), "a GM's official one keeps its author's credit"
    assert_select "#library-shared ~ .empty", "Nothing shared yet."
    get library_adventure_path("second_tide")
    assert_response :success
    get library_adventure_path(publication.id.then { "shared-#{_1}" })
    assert_response :not_found, "an official one answers only to its slug"

    sign_in_as @ada
    get adventure_path(tides, tab: "overview")
    assert_select "details#sharing", /One of Grimwilder's own/
    assert_select "details#sharing", /credited to Grimwilder/
  end

  test "only the owner shares, and a campaign's plan has no sharing" do
    sign_in_as @pip
    post adventure_publication_path(@mire), params: { licence: "1" }
    assert_response :not_found
    sign_out

    sign_in_as identities(:gwen)
    plan = campaigns(:bramblewood).adventure!
    get adventure_path(plan)
    assert_select "details#sharing", 0
  end
end
