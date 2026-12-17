# What the last review decided (PublishedAdventure#review!): "approved" or
# "declined", or "hidden" for one taken down; review_note is the reviewer's
# comment, which a decline must have.
class AddReviewDecisionToPublishedAdventures < ActiveRecord::Migration[8.2]
  def change
    add_column :published_adventures, :review_decision, :string
  end
end
