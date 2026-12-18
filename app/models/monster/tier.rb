# One of the combat kit's four enemy tiers (pg. 110; config/monster_roles.yml):
# mook, tough, elite and boss, each with the book's examples of how big a pool
# that foe makes ("4d goblins (a bunch)"), and the dice the bestiary picker
# starts one at. Examples, not rules.
class Monster::Tier
  attr_reader :key, :name, :blurb, :examples, :dice

  class << self
    def all
      return load_all unless Rails.env.production?

      @all ||= load_all
    end

    def find(key)
      all.find { |tier| tier.key == key.to_s } || raise(ActiveRecord::RecordNotFound, "No tier #{key.inspect}")
    end

    private
      def load_all
        YAML.load_file(Rails.root.join("config/monster_roles.yml")).fetch("tiers").map { |attributes| new(**attributes.symbolize_keys) }
      end
  end

  def initialize(key:, name:, blurb:, examples:, dice:)
    @key, @name, @blurb, @examples, @dice = key, name, blurb, examples, dice
  end
end
