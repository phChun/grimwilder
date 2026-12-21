# GIFs in the table chat (Giphy, Message::Gif): a line may carry one GIF, its
# GIPHY id and the URLs and size GIPHY gave when it was sent, alongside or
# instead of words. The GM can turn GIFs off for a table (campaigns.gifs).
class AddGifsToMessages < ActiveRecord::Migration[8.2]
  def change
    change_table :messages do |t|
      t.string :gif_id
      t.string :gif_title
      t.string :gif_url
      t.string :gif_still_url
      t.integer :gif_width
      t.integer :gif_height
    end
    add_column :campaigns, :gifs, :boolean, default: true, null: false
  end
end
