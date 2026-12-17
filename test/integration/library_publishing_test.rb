require "test_helper"

class LibraryPublishingTest < ActionDispatch::IntegrationTest
  setup do
    @tess, @pip, @ada = identities(:tess), identities(:pip), identities(:ada)
    @mire = @tess.adventures.create!(title: "Mirefall", summary: "A bridge, a toll, a flood.")
    @mire.scene_plans.create!(title: "The bridge")
  end

  test "an author shares under CC BY 4.0, an admin approves, and it's in the library for anyone to run" do
    sign_in_as @tess
    get adventure_path(@mire)
    assert_select "details#sharing" do
      assert_select ".sheet-fold__title small", "not shared"
      assert_select "input[type=checkbox][name=licence][required]"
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
    assert_select "#library-waiting ~ .admin-review-list a[href=?]", admin_published_adventure_path(publication), "Mirefall"
    get admin_published_adventure_path(publication)
    assert_select ".library-adventure__scene .scene-plans__title", /The bridge/
    post admin_published_adventure_approval_path(publication)
    assert publication.reload.listed?

    sign_out
    get library_adventures_path
    assert_select "#library-shared ~ ul .campaign-card__role", "“Mirefall” by Tess (CC BY 4.0)"
    get library_adventure_path(publication.key)
    assert_select ".library-adventure__facts a[href=?]", PublishedAdventure::LICENCE_URL, "CC BY 4.0"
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
    assert_select ".admin-review__reason", "It copies a published book."
    delete admin_published_adventure_listing_path(publication), params: { note: "Copies a published book." }
    assert_not publication.reload.listed?
    get library_adventure_path(publication.key)
    assert_response :not_found
    sign_out

    sign_in_as @tess
    get adventure_path(@mire)
    assert_select "details#sharing .form-error", /took it out of the library: Copies a published book/
  end

  test "a declined one tells its author why, and only admins review" do
    publication = @mire.publish!(by: @tess)

    sign_in_as @pip
    get admin_published_adventures_path
    assert_response :not_found
    post admin_published_adventure_approval_path(publication)
    assert_response :not_found
    sign_out

    sign_in_as @ada
    delete admin_published_adventure_approval_path(publication), params: { note: "Add a second scene." }
    sign_out

    sign_in_as @tess
    get adventure_path(@mire)
    assert_select "details#sharing .form-error", "Not approved: Add a second scene."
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
