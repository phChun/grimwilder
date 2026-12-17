# Adventures: the plan (sessions of scenes) apart from the table that runs it.
# A campaign runs its own copy, so every campaign's scene prep moves into an
# adventure of its own (owned by its first GM, titled like the campaign), and
# scene collections and plans belong to adventures, not campaigns.

class CreateAdventures < ActiveRecord::Migration[8.2]
  def up
    keeping_scene_sessions { move_prep_into_adventures }
  end

  def down
    keeping_scene_sessions { move_prep_back_to_campaigns }
  end

  private
    def move_prep_into_adventures
      create_table :adventures do |t|
        t.references :identity, foreign_key: true # the owner; nil for a campaign's copy once its owner's account is removed
        t.references :campaign, foreign_key: true, index: { unique: true } # set: this is the campaign's own copy
        t.references :source_adventure, foreign_key: { to_table: :adventures, on_delete: :nullify }
        t.string :source_key # an official adventure's key in config/adventures
        t.string :credit
        t.string :title, null: false
        t.text :summary
        t.string :pitch
        t.string :setting
        t.json :party_is, default: [], null: false
        t.string :party_never
        t.string :group_arc
        t.integer :players_min
        t.integer :players_max
        t.integer :starting_level
        t.json :optional_rules, default: [], null: false
        t.json :allowed_paths, default: [], null: false
        t.boolean :pregens_only, default: false, null: false
        t.timestamps
      end

      add_reference :scene_collections, :adventure, foreign_key: true
      add_reference :scene_plans, :adventure, foreign_key: true
      add_column :scene_plans, :opening, :text
      add_column :scene_plans, :spotlight, :string
      add_column :scene_plans, :crucible_keys, :json, default: [], null: false

      backfill_campaign_adventures

      remove_reference :scene_plans, :campaign, foreign_key: true, index: true
      remove_reference :scene_collections, :campaign, foreign_key: true, index: true
      change_column_null :scene_plans, :adventure_id, false
      change_column_null :scene_collections, :adventure_id, false
    end

    def move_prep_back_to_campaigns
      add_reference :scene_collections, :campaign, foreign_key: true
      add_reference :scene_plans, :campaign, foreign_key: true
      execute "UPDATE scene_collections SET campaign_id = (SELECT campaign_id FROM adventures WHERE adventures.id = scene_collections.adventure_id)"
      execute "UPDATE scene_plans SET campaign_id = (SELECT campaign_id FROM adventures WHERE adventures.id = scene_plans.adventure_id)"
      execute "DELETE FROM scene_plans WHERE campaign_id IS NULL"
      execute "DELETE FROM scene_collections WHERE campaign_id IS NULL"
      change_column_null :scene_plans, :campaign_id, false
      change_column_null :scene_collections, :campaign_id, false

      remove_column :scene_plans, :crucible_keys
      remove_column :scene_plans, :spotlight
      remove_column :scene_plans, :opening
      remove_reference :scene_plans, :adventure, foreign_key: true
      remove_reference :scene_collections, :adventure, foreign_key: true
      drop_table :adventures
    end

    # SQLite changes a table's columns and foreign keys by rebuilding it, and
    # dropping the old scene_collections fires scene_plans' ON DELETE SET
    # NULL: foreign keys can't be turned off inside the migration's
    # transaction. So which session each scene is in is kept aside and put back.
    def keeping_scene_sessions
      links = select_rows("SELECT id, scene_collection_id FROM scene_plans WHERE scene_collection_id IS NOT NULL")
      yield
      links.each do |plan_id, collection_id|
        execute "UPDATE scene_plans SET scene_collection_id = #{Integer(collection_id)} WHERE id = #{Integer(plan_id)} AND EXISTS (SELECT 1 FROM scene_collections WHERE id = #{Integer(collection_id)})"
      end
    end

    # Each campaign with any prep gets its adventure: owned by its first GM
    # (or, with none left, its first member), titled with its name.
    def backfill_campaign_adventures
      campaign_ids = select_values("SELECT campaign_id FROM scene_collections UNION SELECT campaign_id FROM scene_plans")
      campaign_ids.each do |campaign_id|
        campaign = select_one("SELECT id, name FROM campaigns WHERE id = #{Integer(campaign_id)}")
        owner = select_value(<<~SQL)
          SELECT identity_id FROM memberships WHERE campaign_id = #{campaign["id"]}
          ORDER BY CASE role WHEN 'gm' THEN 0 ELSE 1 END, created_at, id LIMIT 1
        SQL
        now = connection.quote(Time.current)
        adventure_id = insert(<<~SQL)
          INSERT INTO adventures (identity_id, campaign_id, title, created_at, updated_at)
          VALUES (#{owner ? Integer(owner) : "NULL"}, #{campaign["id"]}, #{connection.quote(campaign["name"])}, #{now}, #{now})
        SQL
        %w[ scene_collections scene_plans ].each do |table|
          execute "UPDATE #{table} SET adventure_id = #{Integer(adventure_id)} WHERE campaign_id = #{campaign["id"]}"
        end
      end
    end
end
