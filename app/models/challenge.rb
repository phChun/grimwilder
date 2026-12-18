# A challenge planned in an adventure (pg. 105): a pool the party will
# face, with its write-up (ChallengeDetails: traits, moves, fail state). It
# belongs to a scene, to place when that scene is on, or to the whole
# adventure. On a campaign's copy, placing it makes the pool on the GM table
# (#place!) and remembers it; deleting that pool frees it to place again.
#
# Running an adventure places its adventure-wide campaign challenges at once,
# hidden: they're long clocks, rolled in downtime (Adventure::Running).
class Challenge < ApplicationRecord
  include ChallengeDetails

  NAME_LIMIT = 60

  belongs_to :adventure, touch: true
  belongs_to :scene_plan, optional: true
  belongs_to :pool, optional: true

  enum :kind, Pool::KINDS.keys.index_by(&:itself), default: "task", validate: true

  normalizes :name, with: ->(value) { value.squish }

  validates :name, presence: true, length: { maximum: NAME_LIMIT }
  validates :size, numericality: { only_integer: true, in: 1..Pool::MAX_SIZE }, unless: :linked?
  validate :phases_are_well_formed, if: :linked?
  validate :scene_in_adventure

  scope :ordered, -> { order(:position, :created_at) }
  scope :adventure_wide, -> { where(scene_plan_id: nil) }
  scope :unplaced, -> { where(pool_id: nil) }

  # Last, unless given a place (a copy keeps the original's order).
  before_create { self.position = adventure.challenges.maximum(:position).to_i + 1 if position.to_i.zero? }
  # A linked challenge's size is its first phase's.
  before_validation { self.size = phases.first["size"] if linked? && phases.first["size"].to_i.positive? }

  def linked?
    phases.any?
  end

  # What the GM typed, so a form shown again with an error keeps it as written.
  def phases_text
    @phases_text || Pool::Phases.format(phases)
  end

  def phases_text=(text)
    @phases_text = text
    self.phases = Pool::Phases.parse(text)
  end

  # "4d" or "4d Barnacled Shell + 4d The Tolling".
  def dice_label
    linked? ? Pool::Phases.format(phases) : "#{size}d"
  end

  def placed?
    pool_id.present?
  end

  def to_pool_attributes
    { name: name, kind: kind, starting_size: size, hidden: hidden, tick: tick, phases: phases, traits: traits, moves: moves, fail_state: fail_state, monster_key: monster_key, role_key: role_key }
  end

  # Makes the pool on the campaign's table, once. hidden: true hides it
  # whatever the plan says.
  def place!(hidden: self.hidden)
    campaign = adventure.campaign or raise ArgumentError, "Run #{adventure.title} to place its challenges on a table."

    with_lock do
      raise ArgumentError, "#{name} is already on the table." if placed?

      update!(pool: campaign.pools.create!(to_pool_attributes.merge(hidden: hidden)))
    end
    pool
  end

  private
    def phases_are_well_formed
      errors.add(:phases, Pool::Phases.malformed_message) unless Pool::Phases.well_formed?(phases)
    end

    def scene_in_adventure
      errors.add(:scene_plan, "isn't in this adventure") if scene_plan && scene_plan.adventure_id != adventure_id
    end
end
