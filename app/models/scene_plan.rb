# A scene in an adventure's plan (Adventure), under one of its headings
# (SceneCollection) or none: a title, and optionally what to read aloud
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
  # Moved to another group: last there.
  before_update { self.position = adventure.scene_plans.where(scene_collection_id: scene_collection_id).maximum(:position).to_i + 1 if scene_collection_id_changed? }

  # Keys from config/crucibles.yml; unknown ones and repeats are dropped.
  # Its spotlight's name, pages and summary, or nil.
  def spotlight_rule
    Grimwild.spotlight(spotlight)
  end

  # Suggested GM moves (config/grimwild.yml gm_moves:): up to 3, each a move
  # and a short note on how it plays here. Rows with no move are dropped.
  GM_MOVE_LIMIT = 3
  GM_MOVE_NOTE_LIMIT = 120

  def gm_moves=(value)
    rows = value.is_a?(Hash) || value.respond_to?(:to_unsafe_h) ? value.to_h.values : Array(value)
    super(rows.filter_map { |row|
      row = row.to_h.stringify_keys
      move = row["move"].to_s
      { "move" => move, "note" => row["note"].to_s.squish.first(GM_MOVE_NOTE_LIMIT).presence }.compact if Grimwild.gm_moves.key?(move)
    }.uniq { _1["move"] }.first(GM_MOVE_LIMIT))
  end

  def crucible_keys=(value)
    keys = Array(value.is_a?(Hash) || value.is_a?(ActionController::Parameters) ? value.to_h.values : value).map(&:to_s).compact_blank.uniq
    super((keys & Crucible.all.map(&:key)).first(CRUCIBLE_LIMIT))
  end

  def crucibles
    crucible_keys.filter_map { |key| Crucible.all.find { _1.key == key } }
  end

  # One place earlier ("up") or later ("down") among the scenes in its group
  # (or in none). Moving to another group is an update, to its end.
  def move!(direction)
    plans = adventure.scene_plans.where(scene_collection_id: scene_collection_id).ordered.to_a
    at = plans.index(self)
    to = direction.to_s == "up" ? at - 1 : at + 1
    return unless to.between?(0, plans.size - 1)

    plans.insert(to, plans.delete_at(at))
    transaction do
      plans.each.with_index(1) { |plan, position| plan.update_columns(position: position) unless plan.position == position }
      adventure.touch
    end
  end

  def played?
    scene_id.present?
  end

  private
    def collection_in_adventure
      errors.add(:scene_collection, "isn't in this adventure") if scene_collection && scene_collection.adventure_id != adventure_id
    end
end
