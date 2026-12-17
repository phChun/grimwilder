# Grimwilder's own adventures (config/adventures/<key>.yml), read-only, as
# Crucible reads crucibles: the library's (Adventures::LibraryController).
# Nothing's in the database until someone copies one to their adventures
# (copy!) or runs it (run!), which builds real records from the YAML, credited
# "“The Drowned Bell” by Grimwilder" and remembering its key (source_key).
class Adventure::Official
  CREDIT_BY = "Grimwilder".freeze
  SETTINGS = %w[ title summary pitch setting party_is party_never group_arc players_min players_max starting_level optional_rules allowed_paths pregens_only ].freeze
  SCENE = %w[ title opening notes story_question spotlight crucible_keys ].freeze
  CHALLENGE = %w[ name kind size phases_text hidden tick traits moves fail_state ].freeze

  # A session and its scenes, a scene and its challenges: read straight from the YAML.
  Session = Data.define(:title, :notes, :scenes)
  Scene = Data.define(:title, :opening, :notes, :story_question, :spotlight, :crucible_keys, :challenges) do
    def spotlight_rule = Grimwild.spotlight(spotlight)
  end

  attr_reader :key, :data

  class << self
    def all
      return load_all unless Rails.env.production?

      @all ||= load_all
    end

    def find(key)
      all.find { |adventure| adventure.key == key.to_s } || raise(ActiveRecord::RecordNotFound, "No adventure #{key.inspect}")
    end

    private
      def load_all
        Dir[Rails.root.join("config/adventures/*.yml")].sort.map { |path| new(File.basename(path, ".yml"), YAML.load_file(path)) }
      end
  end

  def initialize(key, data)
    @key, @data = key, data.freeze
  end

  def to_param = key

  SETTINGS.each { |name| define_method(name) { data[name] } }

  def party_is = Array(data["party_is"])
  def optional_rules = Array(data["optional_rules"])
  def credit = "“#{title}” by #{CREDIT_BY}"

  def players_label
    [ players_min, players_max ].compact.uniq.join("–").then { _1.present? ? "#{_1} players" : nil }
  end

  def sessions
    Array(data["sessions"]).map do |session|
      Session.new(title: session["title"], notes: session["notes"], scenes: Array(session["scenes"]).map { scene_from(_1) })
    end
  end

  def scenes = sessions.flat_map(&:scenes)

  # Challenges for the whole adventure, in no scene.
  def challenges = Array(data["challenges"])

  def all_challenges = challenges + scenes.flat_map(&:challenges)

  # Each a hash of Character attributes.
  def pregens = Array(data["pregens"])

  # A new standalone adventure of to's, built from the YAML: sessions, scenes,
  # challenges and pre-gens. Raises (and builds nothing) if any of it won't save.
  def copy!(to:)
    ActiveRecord::Base.transaction do
      adventure = to.adventures.create!(data.slice(*SETTINGS).merge(credit: credit, source_key: key))
      sessions.each do |session|
        collection = adventure.scene_collections.create!(title: session.title, notes: session.notes)
        session.scenes.each do |scene|
          plan = adventure.scene_plans.create!(scene.to_h.slice(*SCENE.map(&:to_sym)).merge(scene_collection: collection))
          scene.challenges.each { adventure.challenges.create!(challenge_attributes(_1).merge(scene_plan: plan)) }
        end
      end
      challenges.each { adventure.challenges.create!(challenge_attributes(_1)) }
      pregens.each { to.characters.create!(_1.merge("adventure" => adventure)) }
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

    def challenge_attributes(challenge)
      challenge = challenge.dup
      challenge["phases_text"] = challenge.delete("phases") if challenge.key?("phases")
      challenge.slice(*CHALLENGE)
    end
end
