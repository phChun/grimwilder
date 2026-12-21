require "test_helper"

class JournalTest < ActiveSupport::TestCase
  setup do
    @pip = memberships(:pip_player)
    @gm = memberships(:gwen_gm)
    @tibbs = characters(:tibbs)
    @journal = @tibbs.journal
  end

  test "pages are written when the player likes, starred first, then newest, with an optional title" do
    @journal.write!(@pip, title: "  The bridge ", body: "  We crossed it.  ")
    travel 1.minute
    untitled = @journal.write!(@pip, title: " ", body: "Then the river.")

    assert_equal [ "Then the river.", "We crossed it." ], @journal.pages_for(@pip).map(&:body)
    assert_equal "The bridge", @journal.pages.find_by(body: "We crossed it.").heading
    assert_equal [ @tibbs ], @journal.pages.map(&:character).uniq, "each page is the character's"
    assert_nil untitled.title
    assert_equal untitled.created_at.strftime("%B %-d, %Y"), untitled.heading, "an untitled page goes by its day"
    assert_raises(ActiveRecord::RecordInvalid) { @journal.write!(@pip, title: "", body: " ") }
    assert @journal.write!(@pip, title: "Later", body: "").persisted?, "a title is enough"

    @journal.pages.find_by(body: "We crossed it.").update!(favorite: true)
    assert_equal [ "We crossed it.", "", "Then the river." ], @journal.pages_for(@pip).map(&:body)
    assert_equal [ "We crossed it.", "Then the river.", "" ], @journal.pages_for(@pip, sort: "chronologically").map(&:body)
    travel 1.minute
    @journal.pages.find_by(body: "Then the river.").update!(body: "Then the river, twice.")
    assert_equal "Then the river, twice.", @journal.pages_for(@pip, sort: "last_updated").first.body
    assert_equal @journal.pages_for(@pip).to_a, @journal.pages_for(@pip, sort: "drop table").to_a, "an unknown sort is favorites first"
  end

  test "each character seated starts with Character Secrets, starred, for the GM and the player both" do
    player = campaigns(:bramblewood).memberships.create!(identity: identities(:stranger), role: :player)
    assert_empty player.journal_pages, "no journal until there's a character"

    wren = characters(:loner)
    wren.update!(campaign: campaigns(:bramblewood))
    secrets = wren.journal.pages.sole
    assert_equal [ "Character Secrets", "", true ], [ secrets.title, secrets.body, secrets.favorite ]
    assert secrets.shared?
    assert wren.journal.editable_by?(secrets, player)
    assert wren.journal.editable_by?(secrets, @gm)
    player.update!(journal_shared: false)
    assert_equal [ secrets ], wren.journal.pages_for(@gm).to_a

    second = player.identity.characters.create!(name: "Rue", path: "Bard", brawn: 1, agility: 2, wits: 2, presence: 3, campaign: campaigns(:bramblewood))
    assert_equal [ "Character Secrets" ], second.journal.pages.map(&:title), "a journal of its own"
    assert_not_includes second.journal.pages, secrets
  end

  test "a GM's own character keeps a journal, which they keep as its player" do
    bram = characters(:bram)
    journal = bram.journal
    assert_equal @gm, journal.membership
    assert journal.own?(@gm)
    page = journal.write!(@gm, title: "Oath", body: "Mine to keep.", favorite: true)
    assert_not page.by_gm?, "the GM writes it as Bram's player"
    assert page.favorite?
    assert_not journal.readable_by?(@pip), "the players never read it"
  end

  test "the GM reads it while it's shared, and always reads the GM's own pages" do
    mine = @journal.write!(@pip, title: nil, body: "Mine.")
    theirs = @journal.write!(@gm, title: "Who you were", body: "A thief, once.", locked: true)
    assert theirs.by_gm? && theirs.locked?
    assert_not @journal.write!(@pip, title: nil, body: "Tried.", locked: true).locked?, "only the GM locks pages"

    assert_includes @journal.pages_for(@gm), mine, "shared by default"
    @pip.update!(journal_shared: false)
    @journal = @tibbs.journal
    assert_equal [ theirs ], @journal.pages_for(@gm).to_a
    assert_includes @journal.pages_for(@pip), theirs

    other = @pip.campaign.memberships.create!(identity: identities(:stranger), role: :player)
    assert_empty @journal.pages_for(other), "other players never read it"
  end

  test "the player changes their own pages and the GM's unlocked ones; the GM only the GM's" do
    mine = @journal.write!(@pip, title: nil, body: "Mine.")
    locked = @journal.write!(@gm, title: nil, body: "A secret.", locked: true)
    open = @journal.write!(@gm, title: nil, body: "Fill this in.", locked: false)

    assert @journal.editable_by?(mine, @pip)
    assert_not @journal.editable_by?(locked, @pip)
    assert @journal.editable_by?(open, @pip)
    assert_not @journal.editable_by?(mine, @gm)
    assert @journal.editable_by?(locked, @gm)
  end

  test "it goes with the character when another player claims it" do
    bram = characters(:bram)
    bram.update!(up_for_grabs: true)
    page = bram.journal.write!(@gm, title: "Notes", body: "For whoever takes him.")
    bram.claim!(by: identities(:pip))
    assert_equal @pip, bram.reload.journal.membership
    assert_includes bram.journal.pages, page.reload
  end
end
