require "test_helper"

# A secret for whoever takes a ready-made character (Character::Secret).
class CharacterSecretTest < ActiveSupport::TestCase
  setup do
    @tess, @gwen, @pip = identities(:tess), identities(:gwen), identities(:pip)
    @campaign = campaigns(:bramblewood)
  end

  test "only a pre-gen or an up-for-grabs character keeps one" do
    bell = @tess.adventures.create!(title: "The Drowned Bell")
    pregen = @tess.characters.create!(name: "Maud", path: "Fighter", adventure: bell, brawn: 3, agility: 2, wits: 2, presence: 1, secret: "  She rang the bell.  ")
    assert_equal "She rang the bell.", pregen.secret

    played = @tess.characters.create!(name: "Nell", path: "Fighter", brawn: 3, agility: 2, wits: 2, presence: 1, secret: "Dropped")
    assert_nil played.secret, "a played sheet, which the table reads, never carries one"
  end

  test "running an adventure carries the secret to the campaign's character, and picking it delivers it to the player's journal" do
    bell = @tess.adventures.create!(title: "The Drowned Bell")
    @tess.characters.create!(name: "Maud", path: "Fighter", adventure: bell, brawn: 3, agility: 2, wits: 2, presence: 1, secret: "She rang the bell.")
    campaign = bell.run!(gm: @tess)
    maud = campaign.characters.up_for_grabs.sole
    assert_equal "She rang the bell.", maud.secret
    membership = campaign.memberships.create!(identity: @pip, role: "player")
    page = membership.journal_pages.find_by!(title: JournalPage::SECRETS)
    page.update!(body: "Pip's own note.")

    maud.claim!(by: @pip)

    assert_equal "Pip's own note.\n\nShe rang the bell.", page.reload.body
    assert_nil maud.reload.secret, "off the sheet once delivered"
    assert page.by_gm? && !page.locked?, "the GM sees it too"
  end

  test "sharing an adventure carries its characters' secrets, and copying it keeps them" do
    bell = @tess.adventures.create!(title: "The Drowned Bell", summary: "A bell under the sea.")
    bell.scene_plans.create!(title: "Low Tide")
    @tess.characters.create!(name: "Maud", path: "Fighter", adventure: bell, brawn: 3, agility: 2, wits: 2, presence: 1, secret: "She rang the bell.")
    publication = bell.publish!(by: @tess).tap(&:approve!)

    assert_equal "She rang the bell.", publication.blueprint.pregens.sole["secret"]
    copy = publication.blueprint.copy!(to: @gwen)
    assert_equal "She rang the bell.", copy.pregens.sole.secret
  end

  test "a character picked with no secret leaves the journal alone, and a missing Character Secrets page is made" do
    @tibbs = characters(:tibbs)
    @tibbs.release!(by: @gwen)
    membership = memberships(:pip_player)
    assert_no_difference -> { membership.journal_pages.count } do
      @tibbs.claim!(by: @pip)
    end

    @tibbs.release!(by: @gwen)
    @tibbs.update!(secret: "Owes the miller.")
    membership.journal_pages.delete_all
    @tibbs.claim!(by: @pip)
    assert_equal [ [ JournalPage::SECRETS, "Owes the miller." ] ], membership.journal_pages.reload.pluck(:title, :body)
  end
end
