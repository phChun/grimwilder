# Grimwilder's own adventures become shared ones an admin owns: official (set
# only by admins, credited to Grimwilder, listed first) with a readable slug,
# their library key ("drowned_bell"), so URLs and the source_key of campaigns
# and copies already made from them keep working. bin/rails library:import
# brings in config/adventures/*.yml.
class AddOfficialToPublishedAdventures < ActiveRecord::Migration[8.2]
  def change
    add_column :published_adventures, :official, :boolean, default: false, null: false
    add_column :published_adventures, :slug, :string
    add_index :published_adventures, :slug, unique: true
  end
end
