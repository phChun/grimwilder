# A pool written up as a challenge (pg. 101–102): up to 2 traits, 3 moves and
# a fail state, for the GM's eyes.

class AddChallengeDetailsToPools < ActiveRecord::Migration[8.2]
  def change
    add_column :pools, :traits, :json, default: [], null: false
    add_column :pools, :moves, :json, default: [], null: false
    add_column :pools, :fail_state, :string
  end
end
