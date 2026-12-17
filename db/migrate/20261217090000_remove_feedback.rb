# Feedback is gone: the feedbacks table and the switch that showed an account
# the header's Feedback button. The column is dropped with SQLite's own
# ALTER TABLE ... DROP COLUMN: Rails' remove_column would rebuild identities,
# and dropping the old table would fire every ON DELETE that points at it.
class RemoveFeedback < ActiveRecord::Migration[8.2]
  def up
    drop_table :feedbacks
    execute "ALTER TABLE identities DROP COLUMN feedback_enabled"
  end

  def down
    add_column :identities, :feedback_enabled, :boolean, default: false, null: false
    create_table :feedbacks do |t|
      t.references :identity, null: false, foreign_key: { on_delete: :cascade }
      t.text :body, null: false
      t.string :path, null: false
      t.string :route
      t.string :user_agent
      t.timestamps
      t.index :created_at
    end
  end
end
