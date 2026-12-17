# A session of an adventure's plan (Adventure): "Session 2: The Bell Below",
# its scenes (ScenePlan) in order. The class keeps its first name, from when
# collections grouped scenes by where the players might go; the editor and
# the table call it a session. Its title and notes show on the GM table while
# one of its scenes is on, and starting a scene offers every session's
# scenes. Removing one keeps its scenes, as unsorted ones.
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

  def scenes_to_play
    scene_plans.unplayed.ordered
  end
end
