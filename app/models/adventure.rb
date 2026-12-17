# An adventure: the plan for a game, apart from any table. Scenes (ScenePlan),
# optionally under headings (chapters: SceneCollection; in an open one, headings like a place or faction),
# written in the Adventures section. Its flow says how they go: linear, in a
# loose order (numbered, the next suggested), or open, scenes that could
# happen in any order. Sessions are the table's (PlaySession), never the plan's. A campaign is the table that runs one: running an
# adventure copies it into the campaign (Adventure::Running), and that copy,
# the campaign's own (campaign_id set), is the campaign's prep, edited in the
# same editor by its GMs. Edits to the original never reach a game in play.
#
# A plan can be as thin as a list of scene titles (Adventure::Outline):
# everything but titles is optional.
class Adventure < ApplicationRecord
  include Copying, Running, Outline, Publishing

  TITLE_LIMIT = 120
  SUMMARY_LIMIT = 2000
  PLAYERS = 1..8
  FLOWS = {
    "linear" => "Scenes in a loose order, numbered, one after another",
    "open" => "Scenes that could happen, in any order, as the players choose"
  }.freeze

  belongs_to :identity, optional: true # nil only for a campaign's copy whose owner's account was removed
  belongs_to :campaign, optional: true
  belongs_to :source_adventure, class_name: "Adventure", optional: true
  # Characters written for it, at no table (Character::Pregens).
  has_many :pregens, class_name: "Character", inverse_of: :adventure, dependent: :destroy
  # Challenges, then plans, then sessions: each points at the next.
  has_many :challenges, dependent: :delete_all
  has_many :scene_plans, dependent: :delete_all
  has_many :scene_collections, dependent: :delete_all

  normalizes :title, :setting, :party_never, :group_arc, :credit, with: ->(value) { value.squish.presence }
  normalizes :summary, :pitch, with: ->(value) { value.strip.presence }

  validates :identity, presence: true, unless: :campaign_id?
  validates :flow, inclusion: { in: FLOWS.keys }
  validates :title, presence: true, length: { maximum: TITLE_LIMIT }
  validates :summary, length: { maximum: SUMMARY_LIMIT }
  validates :pitch, length: { maximum: 200 }
  validates :setting, :party_never, :group_arc, length: { maximum: 80 }
  validates :credit, length: { maximum: 200 }
  validates :players_min, :players_max, numericality: { only_integer: true, in: PLAYERS }, allow_nil: true
  validates :starting_level, numericality: { only_integer: true, in: 0..Grimwild::MAX_LEVEL }, allow_nil: true
  # Starting at level 0 is the Level 0 rule (pg. 177): picking one turns on the other.
  before_validation { self.optional_rules = optional_rules | [ "level_zero" ] if starting_level&.zero? }
  validate :players_in_order, :starting_level_zero_needs_its_rule

  # The adventures written apart from any table: the Adventures page's.
  scope :standalone, -> { where(campaign_id: nil) }
  scope :ordered, -> { order(updated_at: :desc, id: :desc) }

  # Who may open an adventure in the editor: its owner, for one of their own,
  # and any GM of the campaign, for a campaign's copy. Players never see a
  # campaign's copy.
  scope :editable_by, ->(identity) {
    standalone.where(identity: identity).or(where(campaign_id: identity.memberships.gm.select(:campaign_id)))
  }

  def editable_by?(identity)
    return false unless identity

    campaign ? identity.membership_in(campaign)&.gm? || false : identity_id == identity.id
  end

  def standalone?
    campaign_id.nil?
  end

  # The party is (pg. 45): two concepts, as on campaigns.
  def party_is=(value)
    list = value.is_a?(Hash) || value.is_a?(ActionController::Parameters) ? value.to_h.values : Array(value)
    super(list.map { _1.to_s.squish.first(40) }.compact_blank.first(2))
  end

  def optional_rules=(value)
    super(Array(value).map(&:to_s) & Campaign::OptionalRules::RULES.keys)
  end

  def optional_rule?(rule)
    optional_rules.include?(rule.to_s)
  end

  # Empty: every path, as on campaigns (Campaign::CharacterSettings).
  def allowed_paths=(value)
    paths = Array(value).map(&:to_s) & Grimwild.paths.keys
    super(paths.sort == Grimwild.paths.keys.sort ? [] : paths)
  end

  # Like a campaign's, for its pre-gens' rules (Character::TableSettings).
  def name
    title
  end

  def path_allowed?(path)
    allowed_paths.empty? || allowed_paths.include?(path.to_s)
  end

  # "3–5 players", "4 players", "Up to 5 players", or nil.
  def players_label
    return if players_min.nil? && players_max.nil?

    if players_min && players_max then players_min == players_max ? "#{players_min} players" : "#{players_min}–#{players_max} players"
    elsif players_min then "#{players_min}+ players"
    else "Up to #{players_max} players"
    end
  end

  def linear?
    flow == "linear"
  end

  # What its groups of scenes (SceneCollection) are called, in either flow:
  # "Chapter 1: The Earthquake" in a linear one, "The Village" in an open one.
  def group_word
    "chapter"
  end

  # The outline, in order: the scenes under no heading, then each heading's
  # (SceneCollection), as [collection or nil, scenes] pairs. played: false
  # leaves out the scenes already played at a table.
  def outline_sections(played: true)
    plans = scene_plans.ordered.includes(:scene, :challenges).to_a
    plans = plans.reject(&:played?) unless played
    by_collection = plans.group_by(&:scene_collection_id)
    [ [ nil, by_collection.fetch(nil, []) ], *scene_collections.ordered.map { [ _1, by_collection.fetch(_1.id, []) ] } ]
  end

  # Scenes under no heading (still to play), first in the outline.
  def unsorted_scenes
    scene_plans.unplayed.loose.ordered
  end

  private
    def players_in_order
      errors.add(:players_max, "can't be fewer than the least") if players_min && players_max && players_max < players_min
    end

    def starting_level_zero_needs_its_rule
      errors.add(:starting_level, "can be 0 only with the Level 0 rule on") if starting_level&.zero? && !optional_rule?(:level_zero)
    end
end
