# What only the player who takes a ready-made character learns: written on a
# pre-gen or an up-for-grabs character, and moved into the claiming player's
# Character Secrets journal page when they pick it (Character::Claiming).
class AddSecretToCharacters < ActiveRecord::Migration[8.2]
  def change
    add_column :characters, :secret, :text
  end
end
