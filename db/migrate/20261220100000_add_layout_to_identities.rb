# Each person picks how pages are laid out on laptop-sized and wider screens:
# classic (the chat in its own column) or compact (the chat folded into a bar
# along the bottom). Phones always get the stacked layout.
class AddLayoutToIdentities < ActiveRecord::Migration[8.2]
  def change
    add_column :identities, :layout, :string, default: "classic", null: false
  end
end
