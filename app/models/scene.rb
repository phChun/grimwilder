# One stretch of action within a session (pg. 96). It opens in the middle of
# things, with a story roll if the setup is unclear (its story_question, which
# the GM rolls from the story roll modal that opens with it; the first story
# roll on it becomes its opening_roll), and closes with a montage once it has
# served its purpose. Ending it can clear "clears after scene"
# conditions (pg. 30) from the characters there.
class Scene < ApplicationRecord
  belongs_to :play_session
  belongs_to :campaign
  belongs_to :opening_roll, class_name: "Roll", optional: true
  belongs_to :closing_roll, class_name: "Roll", optional: true
  has_many :rolls, dependent: :nullify
  has_one :scene_plan # the prepared scene it was started from, if any

  normalizes :title, with: ->(value) { value.squish }
  normalizes :story_question, with: ->(value) { value.squish.presence }

  validates :title, presence: true, length: { maximum: 120 }
  validates :story_question, length: { maximum: 200 }
  validates :number, numericality: { only_integer: true, greater_than: 0 }, uniqueness: { scope: :play_session_id }
  validate :one_open_per_session, on: :create

  scope :ordered, -> { order(:number) }
  scope :open, -> { where(ended_at: nil) }

  # story_question: what to ask in a story roll as it opens, if anything.
  # plan: the ScenePlan it was started from, which then belongs to it.
  def self.start!(session, title:, by:, notes: nil, story_question: nil, plan: nil)
    session.campaign.refuse_play!
    raise ArgumentError, "#{session.title} has ended." unless session.open?
    raise ArgumentError, "#{session.current_scene.heading} is still going." if session.current_scene

    transaction do
      scene = session.scenes.create!(campaign: session.campaign, number: session.scenes.maximum(:number).to_i + 1,
        title: title, notes: notes.to_s.strip.presence, story_question: story_question, started_at: Time.current)
      plan&.update!(scene: scene)
      session.post_marker!(scene.heading, by: by, scene: scene)
      scene
    end
  end

  # Started by mistake: while nothing has happened in it yet (no roll, note or
  # move but the line that started it, no roll call waiting), it can be taken
  # back, as if it had never started, and its plan picked again.
  def undoable?
    open? && rolls.count <= 1 && !campaign.roll_calls.open.exists?
  end

  def undo!
    raise ArgumentError, "Something's happened in Scene #{number}: end it instead." unless undoable?

    transaction do
      rolls.destroy_all # the line that started it, out of everyone's log
      scene_plan&.update!(scene: nil)
      destroy!
    end
    campaign.broadcast_table_refresh
  end

  def heading
    "#{play_session.title} · Scene #{number}: #{title}"
  end

  def open?
    ended_at.nil?
  end

  # A story roll made while it's on: the first asking its story question is
  # what it opened with.
  def opened_with!(roll)
    return unless open? && opening_roll_id.nil? && story_question && roll.story? && roll.scene_id == id

    update!(opening_roll: roll) if roll.question&.casecmp?(story_question)
  end

  # Each present character's "clears after scene" conditions, as [character, index, condition].
  def lingering_conditions
    play_session.characters.ordered.flat_map do |character|
      character.scene_conditions.map { |index, condition| [ character, index, condition ] }
    end
  end

  # clear: "character_id:index" for each scene condition to clear (the end form
  # ticks them all by default).
  def end!(by:, clear: [], notes: nil, closing_roll: nil)
    raise ArgumentError, "Scene #{number} has already ended." unless open?
    raise ArgumentError, "That closing roll isn't a montage from this scene." if closing_roll && !(closing_roll.montage? && closing_roll.scene_id == id)

    transaction do
      cleared = clear_conditions(clear, by: by)
      play_session.characters.each(&:end_scene!)
      update!(ended_at: Time.current, notes: notes.to_s.strip.presence, closing_roll: closing_roll)
      play_session.post_marker!("Scene #{number} ends", by: by, scene: self,
        text: [ notes.to_s.strip.presence, *cleared.map { |name, condition| "#{name}: #{condition} cleared." } ].compact.join("\n"))
    end
  end

  private
    def clear_conditions(picks, by:)
      chosen = Array(picks).map { _1.to_s.split(":", 2) }.group_by(&:first).transform_values { |pairs| pairs.map { _2.to_i } }

      play_session.characters.flat_map do |character|
        indexes = chosen.fetch(character.id.to_s, []) & character.scene_conditions.map(&:first)
        names = indexes.map { character.conditions[_1]["name"] }
        character.changed_by = by
        character.clear_conditions!(indexes) if indexes.any?
        names.map { [ character.name, _1 ] }
      end
    end

    def one_open_per_session
      errors.add(:base, "#{play_session.title} already has a scene going") if open? && play_session&.scenes&.open&.exists?
    end
end
