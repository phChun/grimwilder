require "test_helper"

class ProfileLayoutTest < ActionDispatch::IntegrationTest
  test "the profile offers the layout setting, and saving it marks every page" do
    gwen = identities(:gwen)
    sign_in_as gwen

    get profile_path
    assert_select "body[data-layout=classic]"
    assert_select "form[action=?] input[type=radio][name='identity[layout]']", profile_layout_path, count: 2
    assert_select "input[type=radio][value=classic][checked]"

    patch profile_layout_path, params: { identity: { layout: "compact" } }
    assert_redirected_to profile_path
    assert gwen.reload.layout_compact?

    get campaigns_path
    assert_select "body[data-layout=compact]"
  end

  test "an unknown layout isn't saved" do
    gwen = identities(:gwen)
    sign_in_as gwen

    patch profile_layout_path, params: { identity: { layout: "sideways" } }
    assert gwen.reload.layout_classic?
  end

  test "the layout setting saves without a name" do
    newcomer = Identity.create!(email_address: "newcomer@example.com")
    sign_in_as newcomer

    patch profile_layout_path, params: { identity: { layout: "compact" } }
    assert newcomer.reload.layout_compact?
  end

  test "signed out, the setting needs a sign-in" do
    patch profile_layout_path, params: { identity: { layout: "compact" } }
    assert_redirected_to new_session_path
  end
end
