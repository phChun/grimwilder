# How an adventure's scenes go (Adventure#flow): "linear", in a loose order,
# or "open", scenes that could happen in any order. Groups of scenes
# (SceneCollection) are no longer sessions: a part, or a heading like a place.
class AddFlowToAdventures < ActiveRecord::Migration[8.2]
  def change
    add_column :adventures, :flow, :string, default: "linear", null: false
  end
end
