# Suggested GM moves for a planned scene (ScenePlan#gm_moves): up to 3, each
# one of the book's eight (config/grimwild.yml gm_moves:) with a short note.
class AddGmMovesToScenePlans < ActiveRecord::Migration[8.2]
  def change
    add_column :scene_plans, :gm_moves, :json, default: [], null: false
  end
end
