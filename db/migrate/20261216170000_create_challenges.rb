# Challenges planned in an adventure (pg. 101–102): a pool to place on the
# table when its scene comes up, with its traits, moves and fail state.

class CreateChallenges < ActiveRecord::Migration[8.2]
  def change
    create_table :challenges do |t|
      t.references :adventure, null: false, foreign_key: true
      t.references :scene_plan, foreign_key: true # nil: for the whole adventure
      t.references :pool, foreign_key: { on_delete: :nullify } # on a campaign's copy, once placed on the table
      t.string :name, null: false
      t.string :kind, default: "task", null: false
      t.integer :size, default: 4, null: false
      t.json :phases, default: [], null: false
      t.boolean :hidden, default: false, null: false
      t.boolean :tick, default: false, null: false
      t.json :traits, default: [], null: false
      t.json :moves, default: [], null: false
      t.string :fail_state
      t.integer :position, default: 0, null: false
      t.timestamps
    end
  end
end
