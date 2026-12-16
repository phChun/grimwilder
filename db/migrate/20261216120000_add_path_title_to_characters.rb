# A player may call their path something of their own ("Woodmen" for a
# Ranger): Character#path_name shows it, with the book's path on hover.

class AddPathTitleToCharacters < ActiveRecord::Migration[8.2]
  def change
    add_column :characters, :path_title, :string
  end
end
