require "test_helper"

class PublishedAdventureTest < ActiveSupport::TestCase
  setup do
    @tess, @pip = identities(:tess), identities(:pip)
    @mire = @tess.adventures.create!(title: "Mirefall", summary: "A bridge, a toll, a flood.", starting_level: 2, players_min: 2, players_max: 4)
    session = @mire.scene_collections.create!(title: "The Toll", notes: "Keep it moving.")
    bridge = @mire.scene_plans.create!(title: "The bridge", spotlight: "pools", opening: "The planks give way.", scene_collection: session, crucible_keys: [ "dangers" ])
    @mire.scene_plans.create!(title: "A loose end")
    @mire.challenges.create!(name: "Cross it", size: 4, scene_plan: bridge, traits: [ "slick planks" ])
    @mire.challenges.create!(name: "The Flood", phases_text: "4d Rising + 2d Over")
    @maud = @tess.characters.create!(name: "Maud", path: "Fighter", adventure: @mire, brawn: 2, agility: 2, wits: 2, presence: 2, talent_keys: [ "bulwark", "control" ])
    @maud.items.create!(name: "Toll-key", description: "Opens the gate.")
    @maud.arcana.create!(name: "Lantern", function: "reveal")
  end

  test "an adventure is shared as a snapshot, listed only once approved, and copies whole" do
    publication = @mire.publish!(by: @tess)
    assert publication.waiting?
    assert_not publication.listed?
    assert_nil PublishedAdventure.find_listed_by_key(publication.key)

    publication.approve!
    assert publication.listed?
    blueprint = Adventure::Library.find(publication.key)
    assert_equal [ "Mirefall", "“Mirefall” by Tess (CC BY 4.0)", true ], [ blueprint.title, blueprint.credit, blueprint.shared? ]

    copy = blueprint.copy!(to: @pip)
    assert_equal [ "The Toll" ], copy.scene_collections.map(&:title)
    assert_equal [ "A loose end", "The bridge" ], copy.scene_plans.ordered.map(&:title), "the outline's order: scenes under no heading first"
    assert_equal [ "The bridge" ], copy.scene_plans.where.not(scene_collection_id: nil).map(&:title)
    assert_equal [ "pools", [ "dangers" ], "The planks give way." ], copy.scene_plans.find_by!(title: "The bridge").then { [ _1.spotlight, _1.crucible_keys, _1.opening ] }
    assert_equal "4d Rising + 2d Over", copy.challenges.find_by!(name: "The Flood").dice_label
    assert_equal [ "slick planks" ], copy.challenges.find_by!(name: "Cross it").traits
    maud = copy.pregens.sole
    assert_equal [ 2, [ "bulwark", "control" ], @pip, [ "Toll-key" ], [ "Lantern" ] ], [ maud.level, maud.talent_keys, maud.identity, maud.items.map(&:name), maud.arcana.map(&:name) ]
    assert_equal [ "“Mirefall” by Tess (CC BY 4.0)", publication.key ], [ copy.credit, copy.source_key ]
  end

  test "edits wait for review; the listed one stays until they're approved" do
    publication = @mire.publish!(by: @tess).tap(&:approve!)
    @mire.update!(title: "Mirefall, Revised")
    @mire.publish!(by: @tess)

    assert_equal "Mirefall", Adventure::Library.find(publication.key).title
    publication.reload.approve!
    assert_equal "Mirefall, Revised", Adventure::Library.find(publication.key).title
  end

  test "a review approves, with an optional comment, or declines, which needs one, and the author sees why" do
    publication = @mire.publish!(by: @tess)
    assert_raises(ArgumentError) { publication.review!("decline", note: " ") }
    assert_raises(ArgumentError) { publication.review!("shrug") }
    assert publication.reload.waiting?

    publication.review!("decline", note: "It needs more than one scene.")
    assert_equal [ false, false, true, "It needs more than one scene." ], [ publication.waiting?, publication.listed?, publication.declined?, publication.review_note ]

    assert_equal [ nil, 1 ], [ publication.pending_version, publication.versions_count ]
    @mire.publish!(by: @tess)
    assert_equal [ nil, nil ], publication.reload.then { [ _1.review_note, _1.review_decision ] }, "sending it again clears the last review"
    assert_equal 2, publication.pending_version, "each send is the next version, declined ones included"
    publication.review!("approve", note: "Lovely.")
    assert_equal [ true, false, "Lovely.", "approved" ], [ publication.listed?, publication.declined?, publication.review_note, publication.review_decision ]

    # Declining an update keeps the listed version, and tells the author it's declined, not approved.
    @mire.publish!(by: @tess)
    assert_equal [ 2, 3 ], publication.reload.then { [ _1.listed_version, _1.pending_version ] }
    assert_equal 2, Adventure::Library.find(publication.key).version
    assert_equal 1, Adventure::Library.find("drowned_bell").version, "official ones are numbered too"
    publication.reload.review!("decline", note: "Keep the old ending.")
    assert_equal [ true, true ], [ publication.listed?, publication.declined? ]
  end

  test "only its owner shares a standalone adventure with a summary and a scene" do
    assert_raises(ArgumentError) { @mire.publish!(by: @pip) }
    assert_raises(ArgumentError) { campaigns(:bramblewood).adventure!.publish!(by: identities(:gwen)) }
    bare = @tess.adventures.create!(title: "Bare")
    assert_equal [ "It needs a summary, so people know what it's about.", "It needs at least one scene." ], bare.unpublishable_reasons
    assert_raises(ArgumentError) { bare.publish!(by: @tess) }
  end

  test "a report can take it down, closing its reports; approving again brings it back" do
    publication = @mire.publish!(by: @tess).tap(&:approve!)
    report = publication.reports.create!(identity: @pip, reason: "It copies a book.")

    publication.hide!("Copies a published book.")
    assert_not publication.listed?
    assert_raises(ActiveRecord::RecordNotFound) { Adventure::Library.find(publication.key) }
    assert report.reload.resolved_at

    @mire.publish!(by: @tess).approve!
    assert publication.reload.listed?
  end

  test "the library counts how often each was run and copied, copies of copies included" do
    publication = @mire.publish!(by: @tess).tap(&:approve!)
    blueprint = Adventure::Library.find(publication.key)

    copy = blueprint.copy!(to: @pip)
    blueprint.run!(gm: @tess)
    copy.copy!(to: identities(:gwen)) # a copy of the copy still counts
    Adventure::Library.find("drowned_bell").run!(gm: @tess)

    usage = Adventure::Library.usage([ publication.key, "drowned_bell" ])
    assert_equal({ runs: 1, copies: 2 }, usage[publication.key])
    assert_equal({ runs: 1, copies: 0 }, usage["drowned_bell"])
  end

  test "deleting the adventure, or the author's account, takes it out of the library" do
    publication = @mire.publish!(by: @tess).tap(&:approve!)
    @mire.destroy!
    assert_not PublishedAdventure.exists?(publication.id)

    other = @pip.adventures.create!(title: "Pip's", summary: "Short.").tap { _1.scene_plans.create!(title: "One") }
    shared = other.publish!(by: @pip).tap(&:approve!)
    shared.reports.create!(identity: @tess, reason: "Hm.")
    @pip.memberships.destroy_all
    @pip.destroy!
    assert_not PublishedAdventure.exists?(shared.id)
  end
end
