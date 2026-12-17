# Pre-gens: characters written for an adventure (Character::Pregens), owned
# by its owner, at no table until the adventure is run.

class AddAdventureToCharacters < ActiveRecord::Migration[8.2]
  def change
    add_reference :characters, :adventure, foreign_key: true
  end
end
