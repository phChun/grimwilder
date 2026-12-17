require "test_helper"

# /admin: only identities with admin set get in; everyone else gets a 404.
class AdminTest < ActionDispatch::IntegrationTest
  test "signing in comes first" do
    get admin_root_path
    assert_redirected_to new_session_path
  end

  test "anyone else gets a 404, and no Admin tab" do
    sign_in_as identities(:gwen)

    get campaigns_path
    assert_select ".tabs a", text: "Admin", count: 0

    [ admin_root_path, admin_identities_path, admin_campaigns_path ].each do |path|
      get path
      assert_response :not_found
    end

    assert_no_difference -> { Identity.count } do
      post admin_identities_path, params: { identity: { email_address: "new@example.com" } }
    end
    assert_response :not_found

    patch admin_identity_path(identities(:gwen)), params: { identity: { plan: "tester" } }
    assert_response :not_found
    assert_equal "free", identities(:gwen).reload.plan
  end

  test "an admin chooses each account's plan" do
    sign_in_as identities(:ada)

    patch admin_identity_path(identities(:gwen)), params: { identity: { plan: "tester" } }
    assert_redirected_to admin_identities_path
    assert_equal "Gwen is on the Tester plan.", flash[:notice]
    assert_equal "tester", identities(:gwen).reload.plan

    patch admin_identity_path(identities(:gwen)), params: { identity: { plan: "gold" } }
    assert_equal "tester", identities(:gwen).reload.plan

    Campaign.create_with_gm!(name: "Elsewhere", gm: identities(:gwen))
    patch admin_identity_path(identities(:gwen)), params: { identity: { plan: "free" } }
    assert_equal 2, identities(:gwen).memberships.count
    get admin_identities_path
    assert_select "tr", text: /gwen@example.com/ do
      assert_select "select option[selected]", "Free"
      assert_select ".admin-plan__over", "1 on hold"
    end

    post admin_identities_path, params: { identity: { email_address: "tester@example.com", plan: "tester" } }
    assert_equal "tester", Identity.find_by(email_address: "tester@example.com").plan

    get admin_root_path
    assert_select ".admin-stats__label", text: "On Tester"
  end

  test "an admin sees the stats, accounts and campaigns" do
    sign_in_as identities(:ada)

    get admin_root_path
    assert_response :success
    assert_select ".tabs a[aria-current=page]", text: "Admin"
    assert_select ".admin-stats__label", text: "Accounts"

    get admin_identities_path
    assert_response :success
    assert_select "td", text: identities(:pip).email_address

    get admin_campaigns_path
    assert_response :success
    assert_select "td.admin-table__title", text: campaigns(:bramblewood).name
    assert_select "td[data-label=GM]", text: identities(:gwen).display_name
  end

  test "the Interested link counts those still waiting for an account" do
    Interest.record!(email_address: "wren@example.com")
    Interest.record!(email_address: identities(:pip).email_address)
    sign_in_as identities(:ada)

    get admin_root_path
    assert_select ".admin-nav a[href=?] .admin-nav__count", admin_interests_path, "1 waiting"

    Interest.find_by!(email_address: "wren@example.com").destroy!
    get admin_root_path
    assert_select ".admin-nav .admin-nav__count", 0
  end

  test "there's no feedback any more" do
    sign_in_as identities(:ada)
    get admin_root_path
    assert_select ".admin-nav a", text: "Feedback", count: 0
    assert_select ".app-header .reset-notice", 0
    assert_not Rails.application.routes.url_helpers.respond_to?(:new_feedback_path)
  end

  test "the stats say which release is running" do
    sign_in_as identities(:ada)
    get admin_root_path
    assert_select ".admin-version", "Running a development build"

    Rails.configuration.x.version, Rails.configuration.x.revision = "v1.4.0", "a1b2c3d"
    get admin_root_path
    assert_select ".admin-version strong", "v1.4.0"
    assert_select ".admin-version code", "a1b2c3d"
  ensure
    Rails.configuration.x.version = Rails.configuration.x.revision = nil
  end

  test "last sign-in outlasts signing out" do
    sign_in_as identities(:pip)
    signed_in_at = identities(:pip).reload.last_signed_in_at
    assert signed_in_at
    sign_out

    sign_in_as identities(:ada)
    get admin_identities_path
    assert_select "tr", text: /#{identities(:pip).email_address}/ do
      assert_select "td", text: "Never", count: 0
    end

    get admin_root_path
    assert_select ".list__item strong", text: "Pip"
  end

  test "an admin makes an account, which can then sign in with sign-ups closed" do
    was_open = Rails.configuration.x.signups_open
    Rails.configuration.x.signups_open = false
    sign_in_as identities(:ada)

    assert_difference -> { Identity.count }, 1 do
      post admin_identities_path, params: { identity: { email_address: " New@Example.com ", name: "Newt" } }
    end
    assert_redirected_to admin_identities_path
    assert_equal "Newt", Identity.find_by(email_address: "new@example.com").name
    assert Identity.may_sign_in?("new@example.com")

    assert_no_difference -> { Identity.count } do
      post admin_identities_path, params: { identity: { email_address: "new@example.com" } }
    end
    assert_equal "new@example.com already has an account.", flash[:notice]

    assert_no_difference -> { Identity.count } do
      post admin_identities_path, params: { identity: { email_address: "not an email" } }
    end
    assert_response :unprocessable_entity
  ensure
    Rails.configuration.x.signups_open = was_open
  end

  test "an admin removes an account, but not their own or a campaign's only GM" do
    campaigns(:bramblewood).memberships.create!(identity: identities(:stranger), role: :player)
    sign_in_as identities(:ada)

    get admin_identities_path
    assert_select "tr", text: /pip@example.com/ do
      assert_select "button", "Remove"
    end
    assert_select "tr", text: /ada@example.com/ do
      assert_select "button", text: "Remove", count: 0
    end

    assert_difference -> { Identity.count }, -1 do
      delete admin_identity_path(identities(:pip))
    end
    assert_redirected_to admin_identities_path
    assert_equal "pip@example.com removed.", flash[:notice]

    assert_no_difference -> { Identity.count } do
      delete admin_identity_path(identities(:gwen))
      delete admin_identity_path(identities(:ada))
    end
    assert_equal "You can't remove your own account.", flash[:alert]

    delete admin_identity_path(identities(:gwen))
    assert_match "only GM of The Bramblewood Accord", flash[:alert]
  end

  test "only admins remove accounts" do
    sign_in_as identities(:gwen)
    assert_no_difference -> { Identity.count } do
      delete admin_identity_path(identities(:pip))
    end
    assert_response :not_found
  end

  test "an admin deletes a campaign for everyone; its characters stay, unseated" do
    campaign = campaigns(:bramblewood)
    sign_in_as identities(:ada)

    get admin_campaigns_path
    assert_select "tr", text: /#{campaign.name}/ do
      assert_select "form[action=?] button[aria-label=?]", admin_campaign_path(campaign), "Delete #{campaign.name}"
    end

    assert_difference -> { Campaign.count }, -1 do
      delete admin_campaign_path(campaign), params: { q: "Bramble" }
    end
    assert_redirected_to admin_campaigns_path(q: "Bramble")
    assert_equal "#{campaign.name} deleted.", flash[:notice]
    assert_nil characters(:tibbs).reload.campaign_id
  end

  test "only admins delete campaigns from admin" do
    sign_in_as identities(:pip)
    assert_no_difference -> { Campaign.count } do
      delete admin_campaign_path(campaigns(:bramblewood))
    end
    assert_response :not_found
  end
end
