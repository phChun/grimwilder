# One of the combat kit's ten enemy roles (pg. 110–112; config/monster_roles.yml):
# two strengths, a weakness, an offensive, a defensive and a utility move, and a
# d6 table of what it does with suspense when the worst happens. Tier + role is
# all a foe needs (pg. 110); a monster block names its usual role.
class Monster::Role
  Suspense = Data.define(:when, :rows)

  attr_reader :key, :name, :blurb, :strengths, :weakness, :moves, :suspense

  class << self
    def all
      return load_all unless Rails.env.production?

      @all ||= load_all
    end

    def find(key)
      all.find { |role| role.key == key.to_s } || raise(ActiveRecord::RecordNotFound, "No role #{key.inspect}")
    end

    def find_by(key)
      all.find { |role| role.key == key.to_s } if key.present?
    end

    private
      def load_all
        YAML.load_file(Rails.root.join("config/monster_roles.yml")).fetch("roles").map { |attributes| new(**attributes.symbolize_keys) }
      end
  end

  def initialize(key:, name:, blurb:, strengths:, weakness:, moves:, suspense:)
    @key, @name, @blurb, @strengths, @weakness, @moves = key, name, blurb, strengths, weakness, moves
    @suspense = Suspense.new(when: suspense.fetch("when"), rows: suspense.fetch("rows"))
  end

  def to_param
    key
  end
end
