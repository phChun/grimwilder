# Grimwilder's own adventures (config/adventures/<key>.yml), read-only, as
# Crucible reads crucibles: each an Adventure::Blueprint, keyed by its file's
# name and credited "“The Drowned Bell” by Grimwilder".
module Adventure::Official
  AUTHOR = "Grimwilder".freeze

  class << self
    def all
      return load_all unless Rails.env.production?

      @all ||= load_all
    end

    def find(key)
      find_by(key) || raise(ActiveRecord::RecordNotFound, "No adventure #{key.inspect}")
    end

    def find_by(key)
      all.find { |adventure| adventure.key == key.to_s }
    end

    private
      def load_all
        Dir[Rails.root.join("config/adventures/*.yml")].sort.map do |path|
          Adventure::Blueprint.new(YAML.load_file(path), key: File.basename(path, ".yml"), author: AUTHOR).freeze
        end
      end
  end
end
