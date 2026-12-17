require "test_helper"

# A form that submits within the modal (data-modal-submit) follows its redirect
# with Turbo-Frame: modal still sent, and frame_modal_controller.js shows that
# response as the page: it must come with the whole layout, stylesheets and all.
class ModalLayoutTest < ActionDispatch::IntegrationTest
  test "a page asked for by the modal frame has the whole layout; other frames get the bare one" do
    sign_in_as identities(:gwen)
    campaign = campaigns(:bramblewood)

    get campaign_table_path(campaign), headers: { "Turbo-Frame" => "modal" }
    assert_select "head link[rel=stylesheet][href*=components]"

    get campaign_table_path(campaign), headers: { "Turbo-Frame" => "crucible" }
    assert_select "head link[rel=stylesheet]", 0
  end
end
