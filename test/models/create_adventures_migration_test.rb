require "test_helper"
require Rails.root.join("db/migrate/20261216160000_create_adventures")

# The migration that moved scene prep from campaigns into adventures: each
# campaign with prep gets its own adventure, and every collection and plan
# (loose, in a collection, played) moves into it. Run down and up again inside
# the test's transaction, so nothing outlives the test.
class CreateAdventuresMigrationTest < ActiveSupport::TestCase
  MODELS = [ Adventure, SceneCollection, ScenePlan ].freeze

  teardown { MODELS.each(&:reset_column_information) }

  test "each campaign's prep moves into its own adventure, owned by its GM" do
    campaign, quiet = campaigns(:bramblewood), Campaign.create_with_gm!(name: "No prep", gm: identities(:tess))
    session = PlaySession.start!(campaign, characters: [], by: identities(:gwen))
    scene = session.scenes.create!(campaign: campaign, number: 1, title: "Played", started_at: Time.current)
    migration = CreateAdventures.new

    ActiveRecord::Migration.suppress_messages { migration.migrate(:down) }
    MODELS.each(&:reset_column_information)
    connection = ActiveRecord::Base.connection
    now = connection.quote(Time.current)
    castle = connection.insert("INSERT INTO scene_collections (campaign_id, title, position, created_at, updated_at) VALUES (#{campaign.id}, 'The castle', 1, #{now}, #{now})")
    connection.execute("INSERT INTO scene_plans (campaign_id, title, position, scene_collection_id, created_at, updated_at) VALUES (#{campaign.id}, 'Gatehouse', 1, #{castle}, #{now}, #{now})")
    connection.execute("INSERT INTO scene_plans (campaign_id, title, position, created_at, updated_at) VALUES (#{campaign.id}, 'A storm', 2, #{now}, #{now})")
    connection.execute("INSERT INTO scene_plans (campaign_id, title, position, scene_id, created_at, updated_at) VALUES (#{campaign.id}, 'Played', 3, #{scene.id}, #{now}, #{now})")

    ActiveRecord::Migration.suppress_messages { migration.migrate(:up) }
    MODELS.each(&:reset_column_information)

    adventure = campaign.reload.adventure
    assert_equal [ campaign.name, identities(:gwen) ], [ adventure.title, adventure.identity ]
    assert_equal [ "The castle" ], campaign.scene_collections.map(&:title)
    assert_equal [ [ "Gatehouse", "The castle", nil ], [ "A storm", nil, nil ], [ "Played", nil, scene ] ],
      campaign.scene_plans.ordered.map { [ _1.title, _1.scene_collection&.title, _1.scene ] }
    assert_nil quiet.reload.adventure, "a campaign with no prep gets its plan when it's first opened"
    assert_equal 1, Adventure.count
  end
end
