class AddCustomToRolls < ActiveRecord::Migration[8.2]
  def change
    add_column :rolls, :custom, :boolean, default: false, null: false
  end
end
