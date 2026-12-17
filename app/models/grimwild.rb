# Reference lists from the book (config/grimwild.yml): paths, backgrounds,
# traits, desires, schools of magic, arcana functions, weapon styles, bonds and arcs.
module Grimwild
  # The edition of the book the rules, talents and crucibles follow.
  EDITION = "Community Edition"

  STATS = %w[ brawn agility wits presence ].freeze
  PHYSICAL_STATS = %w[ brawn agility ].freeze
  MENTAL_STATS = %w[ wits presence ].freeze
  MAX_LEVEL = 7
  MAX_SPARK = 2

  class << self
    def data
      return load_data unless Rails.env.production?

      @data ||= load_data
    end

    %w[ stats paths backgrounds traits desires magic_schools arcana_functions weapon_styles bond_intensities bond_natures arcs martial_concepts martial_moves martial_weapons thieves_guild inspiration_methods frenzy_sources scars creeds afflictions song_composition spotlights gm_moves ].each do |key|
      define_method(key) { data.fetch(key) }
    end

    # A spotlight's name, pages and summary (config/grimwild.yml spotlights:), or nil.
    def spotlight(key)
      spotlights[key.to_s] if key.present?
    end

    # A GM move's name, kind (suspense or impact), page and summary, or nil.
    def gm_move(key)
      gm_moves[key.to_s] if key.present?
    end

    def core_talent(path)
      paths[path]
    end

    private
      def load_data
        YAML.load_file(Rails.root.join("config/grimwild.yml")).freeze
      end
  end
end
