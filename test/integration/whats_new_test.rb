require "test_helper"

class WhatsNewPopupTest < ActionDispatch::IntegrationTest
  setup { identities(:pip).update_column(:whats_new_seen, nil) }

  test "an update opens in the modal once, on a whole page, then is found under What's new" do
    sign_in_as identities(:pip)
    get campaigns_path
    assert_select "[data-controller=modal-opener][data-modal-opener-url-value=?]", whats_new_path
    assert_select ".site-footer a[href=?]", whats_new_path, "What's new"

    get whats_new_path, headers: { "Turbo-Frame" => "modal" }
    assert_select "turbo-frame#modal" do
      assert_select "h1", "Since you were last here"
      assert_select ".whats-new__title", WhatsNew.latest.title
      assert_select "button[data-action='frame-modal#close']", "Got it"
    end
    assert_equal WhatsNew.latest.key, identities(:pip).reload.whats_new_seen

    get campaigns_path
    assert_select "[data-controller=modal-opener]", 0, "once"
  end

  test "not once caught up" do
    sign_in_as identities(:pip)
    identities(:pip).update_column(:whats_new_seen, WhatsNew.latest.key)
    get campaigns_path
    assert_select "[data-controller=modal-opener]", 0
  end

  test "the page is public and lists every update, with no Got it" do
    get whats_new_path
    assert_response :success
    assert_select "h1", "What's new in Grimwilder"
    assert_select ".whats-new__entry", WhatsNew.all.size
    assert_select "button", text: "Got it", count: 0
  end
end
