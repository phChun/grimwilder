# How many times the author has sent their adventure for review: each send is
# the next version (PublishedAdventure#submit!), its number kept in the
# snapshot ("version"), so the library and the review show which one it is.
# One already sent counts as version 1 (Adventure::Blueprint.version_of).
class AddVersionsCountToPublishedAdventures < ActiveRecord::Migration[8.2]
  def change
    add_column :published_adventures, :versions_count, :integer, default: 0, null: false
    up_only { execute "UPDATE published_adventures SET versions_count = 1" }
  end
end
