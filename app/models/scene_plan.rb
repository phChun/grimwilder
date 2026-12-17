# A scene in an adventure's plan (Adventure), in one of its sessions
# (SceneCollection) or unsorted: a title, and optionally what to read aloud
# as it opens (scenes open mid-action), notes for the GM, the question for a
# story roll as it opens, and up to 3 crucibles to roll on. Starting a scene
# can pick one, straight away or filling in the form
# (Campaigns::ScenesController#new); once started from, it belongs to that
# scene and leaves the list of ones to play.
class ScenePlan < ApplicationRecord
  CRUCIBLE_LIMIT = 3
  OPENING_LIMIT = 1000

  belongs_to :adventure, touch: true
  belongs_to :scene, optional: true
  belongs_to :scene_collection, optional: true
  has_many :challenges, dependent: :destroy # placed ones' pools stay on the table

  normalizes :title, :story_question, :spotlight, with: ->(value) { value.squish.presence }
  normalizes :notes, :opening, with: ->(value) { value.strip.presence }

  validates :title, presence: true, length: { maximum: 120 }
  validates :story_question, length: { maximum: 200 }
  # The rule this scene teaches (config/grimwild.yml spotlights:), shown at the table while it's on.
  validates :spotlight, inclusion: { in: ->(_) { Grimwild.spotlights.keys } }, allow_nil: true
  validates :notes, length: { maximum: 2000 }
  validates :opening, length: { maximum: OPENING_LIMIT }
  validate :collection_in_adventure

  scope :ordered, -> { order(:position, :created_at) }
  scope :unplayed, -> { where(scene_id: nil) }
  scope :played, -> { where.not(scene_id: nil) }
  scope :loose, -> { where(scene_collection_id: nil) }

  # Last, unless given a place (a copy keeps the original's order).
  before_create { self.position = adventure.scene_plans.maximum(:position).to_i + 1 if position.to_i.zero? }

  # Keys from config/crucibles.yml; unknown ones and repeats are dropped.
  # Its spotlight's name, pages and summary, or nil.
  def spotlight_rule
    Grimwild.spotlight(spotlight)
  end

  def crucible_keys=(value)
    keys = Array(value.is_a?(Hash) || value.is_a?(ActionController::Parameters) ? value.to_h.values : value).map(&:to_s).compact_blank.uniq
    super((keys & Crucible.all.map(&:key)).first(CRUCIBLE_LIMIT))
  end

  def crucibles
    crucible_keys.filter_map { |key| Crucible.all.find { _1.key == key } }
  end

  def played?
    scene_id.present?
  end

  private
    def collection_in_adventure
      errors.add(:scene_collection, "isn't in this adventure") if scene_collection && scene_collection.adventure_id != adventure_id
    end
end
