# A monster from the book's bestiary (Grimwild: Community Edition, Chapter 5,
# pg. 146–172; config/monsters.yml). Read-only reference data, so it isn't in
# the DB, like Crucible.
#
# A block is a role (Monster::Role, the combat kit's templates), a palette
# (three colour words, or one phrase for the Doppelganger and Mephit), details, 1–3 traits, three moves, two goals (what it
# wants and doesn't want), sensories (sights, sounds, smells), and the name of
# its d6 or word table, with the crucible that rolls it where there is one.
# The book gives no tier or pool size: the GM picks a tier (Monster::Tier).
# The Balor alone has a scene: a moment for the GM, headed by scene_title.
class Monster
  # The book's categories, in the bestiary's order, with each section's heading.
  CATEGORIES = { "Demon" => "Demons", "Devil" => "Devils", "Dire animal" => "Dire animals", "Elemental" => "Elementals",
    "Fey" => "Fey", "Giant" => "Giants", "Hag" => "Hags", "Undead" => "Undead" }.freeze
  SENSES = %w[ sights sounds smells ].freeze

  attr_reader :key, :name, :category, :page, :role_key, :palette, :details, :traits, :moves, :goals, :sensories,
    :table, :crucible_key, :scene_title, :scene

  class << self
    def all
      return load_all unless Rails.env.production?

      @all ||= load_all
    end

    def find(key)
      all.find { |monster| monster.key == key.to_s } || raise(ActiveRecord::RecordNotFound, "No monster #{key.inspect}")
    end

    def find_by(key)
      all.find { |monster| monster.key == key.to_s } if key.present?
    end

    # The bestiary's sections: the book's categories first (Demons, Devils…),
    # then every other monster under its first letter, A–Z.
    def grouped
      categorized, rest = all.sort_by(&:name).partition(&:category)
      categorized.group_by(&:category).sort_by { |category, _| CATEGORIES.keys.index(category) }.map { |category, monsters| [ CATEGORIES.fetch(category), monsters ] } +
        rest.group_by { _1.name[0] }.sort.to_a
    end

    private
      def load_all
        YAML.load_file(Rails.root.join("config/monsters.yml")).map { |attributes| new(**attributes.symbolize_keys) }
      end
  end

  def initialize(key:, name:, page:, role:, palette:, details:, traits:, moves:, goals:, sensories:, table:, category: nil, crucible: nil, scene_title: nil, scene: nil)
    @key, @name, @category, @page, @role_key = key, name, category, page, role
    @palette, @details, @traits, @moves, @goals, @sensories = palette, details, traits, moves, goals, sensories
    @table, @crucible_key, @scene_title, @scene = table, crucible, scene_title, scene
  end

  def to_param
    key
  end

  def role
    Role.find(role_key)
  end

  def crucible
    Crucible.find(crucible_key) if crucible_key
  end

  def wants
    goals.first
  end

  def doesnt_want
    goals.second
  end

  # Everything the bestiary's search looks through.
  def search_text
    [ name, category, role.name, *palette, details, *traits, *moves, *goals, *sensories.values, table ].compact.uniq.join(" ").downcase
  end
end
