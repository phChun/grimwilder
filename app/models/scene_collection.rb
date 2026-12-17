# A heading in an adventure's outline (Adventure): a chapter of a linear one
# ("Chapter 2: The Bell Below"), or a group of an open one's scenes, like a place
# or a faction ("The Village"). Its scenes (ScenePlan) are in order under it.
# The class keeps its first name; it's never a session (sessions are the
# table's, PlaySession). Its title and notes show on the GM table while one of
# its scenes is on. Removing one keeps its scenes, under no heading.
class SceneCollection < ApplicationRecord
  belongs_to :adventure, touch: true
  has_many :scene_plans, dependent: :nullify

  normalizes :title, with: ->(value) { value.squish.presence }
  normalizes :notes, with: ->(value) { value.strip.presence }

  validates :title, presence: true, length: { maximum: 120 }
  validates :notes, length: { maximum: 2000 }

  scope :ordered, -> { order(:position, :created_at) }

  # Last, unless given a place (a copy keeps the original's order).
  before_create { self.position = adventure.scene_collections.maximum(:position).to_i + 1 if position.to_i.zero? }

  # ↑ or ↓ among the adventure's headings.
  def move!(direction)
    list = adventure.scene_collections.ordered.to_a
    at = list.index(self)
    to = direction.to_s == "up" ? at - 1 : at + 1
    return unless to.between?(0, list.size - 1)

    list.insert(to, list.delete_at(at))
    transaction do
      list.each.with_index(1) { |collection, position| collection.update_columns(position: position) unless collection.position == position }
      adventure.touch
    end
  end

  def scenes_to_play
    scene_plans.unplayed.ordered
  end
end
