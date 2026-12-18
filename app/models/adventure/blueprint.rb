# An adventure written out as data: the shape of config/adventures/*.yml, and
# of a shared adventure's frozen snapshot (PublishedAdventure). The library
# reads, copies and runs both through this; nothing's in the database until
# someone copies one to their adventures (copy!) or runs it (run!), which
# build real records from it, credited and remembering its key (source_key),
# so the library can count how often each is used (Adventure::Library.usage).
#
#   title, summary, pitch, setting, party_is, … (Adventure::Copying::COPIED)
#   flow: linear or open      (Adventure#flow; linear when missing)
#   groups: [{ title, notes, scenes: [scene…] }]   (chapters;
#                             older data calls them sessions:)
#   scenes: [scene…]          (under no heading, first)
#   challenges: [challenge…]  (for the whole adventure)
#   pregens: [character attributes, optionally with items: and arcana:]
#
# A scene is { title, opening, notes, story_question, spotlight, crucible_keys,
# gm_moves: [{ move, note }], challenges }; a challenge { name, kind, size or phases ("4d Shell + 4d
# Tolling"), hidden, tick, traits, moves, fail_state }. A pre-gen with a level
# keeps its sheet as built (a shared adventure's); without one, it's made as a
# new character under the adventure's rules (the official YAML's).
class Adventure::Blueprint
  SETTINGS = Adventure::Copying::COPIED
  SCENE = %w[ title opening notes story_question spotlight crucible_keys gm_moves ].freeze
  CHALLENGE = %w[ name kind size phases hidden tick traits moves fail_state monster_key role_key ].freeze
  ITEM = %w[ name description counted quantity ].freeze
  ARCANUM_SKIPPED = %w[ id character_id created_at updated_at used_at rolled_touchstones lock_ready ].freeze

  Group = Data.define(:title, :notes, :scenes)
  Scene = Data.define(:title, :opening, :notes, :story_question, :spotlight, :crucible_keys, :gm_moves, :challenges) do
    def spotlight_rule = Grimwild.spotlight(spotlight)
  end

  # key: the library's (and copies' source_key). author: who wrote it, for
  # "“Title” by author". licence: shown and credited when there is one.
  attr_reader :key, :data, :author, :licence, :published

  def initialize(data, key:, author:, licence: nil, published: nil)
    @data, @key, @author, @licence, @published = data.to_h.freeze, key, author, licence, published
  end

  # A shared one's version (each send to the library is the next), or nil: the
  # official ones aren't numbered. Snapshots from before numbering are 1.
  def self.version_of(data) = (data["version"] || 1 if data)
  def version = (self.class.version_of(data) if shared?)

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

  def flow = data["flow"].presence_in(Adventure::FLOWS.keys) || "linear"
  def linear? = flow == "linear"
  def group_word = "chapter"

  def groups
    Array(data["groups"] || data["sessions"]).map do |group|
      Group.new(title: group["title"], notes: group["notes"], scenes: Array(group["scenes"]).map { scene_from(_1) })
    end
  end

  def unsorted_scenes = Array(data["scenes"]).map { scene_from(_1) }
  def scenes = unsorted_scenes + groups.flat_map(&:scenes)

  # "9 scenes in 2 chapters", "12 scenes".
  def scenes_label
    [ "#{scenes.size} #{"scene".pluralize(scenes.size)}", ("in #{groups.size} #{group_word.pluralize(groups.size)}" if groups.any?) ].compact.join(" ")
  end

  # Which tab of its page (the library's, admin's preview) the params ask for:
  # :overview (the default), :characters, or [:chapter, index] (nil: the
  # scenes in no chapter). chapter counts from 1.
  def part_for(tab: nil, chapter: nil)
    if tab == "characters" && pregens.any? then :characters
    elsif chapter == "none" || (chapter.present? && groups.empty?) then [ :chapter, nil ]
    elsif (index = chapter.to_i).positive? then [ :chapter, groups[index - 1] ? index - 1 : 0 ]
    else :overview
    end
  end

  # Challenges for the whole adventure, in no scene.
  def challenges = Array(data["challenges"])
  def all_challenges = challenges + scenes.flat_map(&:challenges)

  # Each a hash of Character attributes.
  def pregens = Array(data["pregens"])

  # A new standalone adventure of to's, built from the data: headings, scenes,
  # challenges and pre-gens. Raises (and builds nothing) if any of it won't save.
  def copy!(to:)
    ActiveRecord::Base.transaction do
      adventure = to.adventures.create!(data.slice(*SETTINGS).merge("flow" => flow, credit: credit, source_key: key))
      unsorted_scenes.each { build_scene(adventure, _1, nil) }
      groups.each do |group|
        collection = adventure.scene_collections.create!(title: group.title, notes: group.notes)
        group.scenes.each { build_scene(adventure, _1, collection) }
      end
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
        spotlight: scene["spotlight"], crucible_keys: Array(scene["crucible_keys"]), gm_moves: Array(scene["gm_moves"]), challenges: Array(scene["challenges"]))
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
