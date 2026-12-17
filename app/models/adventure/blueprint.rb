# An adventure written out as data: the shape of config/adventures/*.yml, and
# of a shared adventure's frozen snapshot (PublishedAdventure). The library
# reads, copies and runs both through this; nothing's in the database until
# someone copies one to their adventures (copy!) or runs it (run!), which
# build real records from it, credited and remembering its key (source_key),
# so the library can count how often each is used (Adventure::Library.usage).
#
#   title, summary, pitch, setting, party_is, … (Adventure::Copying::COPIED)
#   sessions: [{ title, notes, scenes: [scene…] }]
#   scenes: [scene…]          (in no session)
#   challenges: [challenge…]  (for the whole adventure)
#   pregens: [character attributes, optionally with items: and arcana:]
#
# A scene is { title, opening, notes, story_question, spotlight, crucible_keys,
# challenges }; a challenge { name, kind, size or phases ("4d Shell + 4d
# Tolling"), hidden, tick, traits, moves, fail_state }. A pre-gen with a level
# keeps its sheet as built (a shared adventure's); without one, it's made as a
# new character under the adventure's rules (the official YAML's).
class Adventure::Blueprint
  SETTINGS = Adventure::Copying::COPIED
  SCENE = %w[ title opening notes story_question spotlight crucible_keys ].freeze
  CHALLENGE = %w[ name kind size phases hidden tick traits moves fail_state ].freeze
  ITEM = %w[ name description counted quantity ].freeze
  ARCANUM_SKIPPED = %w[ id character_id created_at updated_at used_at rolled_touchstones lock_ready ].freeze

  Session = Data.define(:title, :notes, :scenes)
  Scene = Data.define(:title, :opening, :notes, :story_question, :spotlight, :crucible_keys, :challenges) do
    def spotlight_rule = Grimwild.spotlight(spotlight)
  end

  # key: the library's (and copies' source_key). author: who wrote it, for
  # "“Title” by author". licence: shown and credited when there is one.
  attr_reader :key, :data, :author, :licence, :published

  def initialize(data, key:, author:, licence: nil, published: nil)
    @data, @key, @author, @licence, @published = data.to_h.freeze, key, author, licence, published
  end

  def to_param = key
  def shared? = published.present?

  SETTINGS.each { |name| define_method(name) { data[name] } }

  def party_is = Array(data["party_is"])
  def optional_rules = Array(data["optional_rules"])

  # "“The Drowned Bell” by Grimwilder", with the licence when it has one.
  def credit
    [ "“#{title}” by #{author}", ("(#{licence})" if licence) ].compact.join(" ")
  end

  def players_label
    [ players_min, players_max ].compact.uniq.join("–").then { _1.present? ? "#{_1} players" : nil }
  end

  def sessions
    Array(data["sessions"]).map do |session|
      Session.new(title: session["title"], notes: session["notes"], scenes: Array(session["scenes"]).map { scene_from(_1) })
    end
  end

  def unsorted_scenes = Array(data["scenes"]).map { scene_from(_1) }
  def scenes = sessions.flat_map(&:scenes) + unsorted_scenes

  # Challenges for the whole adventure, in no scene.
  def challenges = Array(data["challenges"])
  def all_challenges = challenges + scenes.flat_map(&:challenges)

  # Each a hash of Character attributes.
  def pregens = Array(data["pregens"])

  # A new standalone adventure of to's, built from the data: sessions, scenes,
  # challenges and pre-gens. Raises (and builds nothing) if any of it won't save.
  def copy!(to:)
    ActiveRecord::Base.transaction do
      adventure = to.adventures.create!(data.slice(*SETTINGS).merge(credit: credit, source_key: key))
      sessions.each do |session|
        collection = adventure.scene_collections.create!(title: session.title, notes: session.notes)
        session.scenes.each { build_scene(adventure, _1, collection) }
      end
      unsorted_scenes.each { build_scene(adventure, _1, nil) }
      challenges.each { adventure.challenges.create!(challenge_attributes(_1)) }
      pregens.each { build_pregen(to, adventure, _1) }
      adventure
    end
  end

  # Run it: a new campaign GMed by gm, as running one of gm's own adventures
  # would make (Adventure::Running), with no copy left in gm's adventures.
  def run!(gm:)
    ActiveRecord::Base.transaction do
      adventure = copy!(to: gm)
      campaign = adventure.run!(gm: gm)
      adventure.destroy!
      campaign
    end
  end

  private
    def scene_from(scene)
      Scene.new(title: scene["title"], opening: scene["opening"], notes: scene["notes"], story_question: scene["story_question"],
        spotlight: scene["spotlight"], crucible_keys: Array(scene["crucible_keys"]), challenges: Array(scene["challenges"]))
    end

    def build_scene(adventure, scene, collection)
      plan = adventure.scene_plans.create!(scene.to_h.slice(*SCENE.map(&:to_sym)).merge(scene_collection: collection))
      scene.challenges.each { adventure.challenges.create!(challenge_attributes(_1).merge(scene_plan: plan)) }
    end

    def challenge_attributes(challenge)
      challenge.slice(*CHALLENGE).tap { _1["phases_text"] = _1.delete("phases") if _1.key?("phases") }
    end

    def build_pregen(owner, adventure, attributes)
      character = owner.characters.new(attributes.except("items", "arcana").merge("adventure" => adventure))
      character.duplicating = attributes.key?("level")
      character.save!
      Array(attributes["items"]).each { character.items.create!(_1.slice(*ITEM)) }
      Array(attributes["arcana"]).each { character.arcana.create!(_1.except(*ARCANUM_SKIPPED)) }
    end
end
