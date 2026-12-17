# Sharing an adventure in the library: a frozen snapshot of it (data, in the
# shape of config/adventures/*.yml) listed once an admin approves it, with the
# next one waiting for review (pending_data). Reports on listed ones go to admin.
class CreatePublishedAdventures < ActiveRecord::Migration[8.2]
  def change
    create_table :published_adventures do |t|
      t.references :identity, null: false, foreign_key: { on_delete: :cascade }
      t.references :adventure, foreign_key: { on_delete: :nullify }, index: { unique: true }
      t.json :data
      t.json :pending_data
      t.string :licence, null: false, default: "CC BY 4.0"
      t.datetime :submitted_at
      t.datetime :approved_at
      t.datetime :hidden_at
      t.string :review_note
      t.timestamps
    end

    create_table :library_reports do |t|
      t.references :published_adventure, null: false, foreign_key: { on_delete: :cascade }
      t.references :identity, foreign_key: { on_delete: :nullify }
      t.string :reason, null: false
      t.datetime :resolved_at
      t.timestamps
      t.index :resolved_at
    end
  end
end
