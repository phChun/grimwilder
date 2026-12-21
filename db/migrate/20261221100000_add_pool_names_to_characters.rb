class AddPoolNamesToCharacters < ActiveRecord::Migration[8.2]
  def change
    add_column :characters, :pool_names, :json, default: {}, null: false
  end
end
