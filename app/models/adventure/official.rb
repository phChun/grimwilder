# Where Grimwilder's own adventures start: config/adventures/<key>.yml, each
# brought into an admin's adventures and shared in the library as an official
# version 1 (import!, from bin/rails library:import). From then on they live in
# the database like any shared adventure (PublishedAdventure#official?): the
# admin edits them in the editor and sends new versions. The YAML is only the
# first version, and test data (test/models/adventure_official_test.rb).
module Adventure::Official
  SOURCE = "config/adventures".freeze

  class << self
    # Each file as an Adventure::Blueprint keyed by its name.
    def seeds
      Dir[Rails.root.join(SOURCE, "*.yml")].sort.map do |path|
        Adventure::Blueprint.new(YAML.load_file(path), key: File.basename(path, ".yml"), author: PublishedAdventure::OFFICIAL_AUTHOR)
      end
    end

    def seed(key) = seeds.find { _1.key == key.to_s } || raise(ActiveRecord::RecordNotFound, "No #{SOURCE}/#{key}.yml")

    # Bring in each one not in the library yet (by slug), as an adventure of
    # admin's (their own, uncredited) listed as official version 1. Returns
    # the publications made.
    def import!(by:)
      raise ArgumentError, "#{by.email_address} isn't an admin." unless by.admin?

      seeds.reject { PublishedAdventure.exists?(slug: _1.key) }.map do |seed|
        ActiveRecord::Base.transaction do
          adventure = seed.copy!(to: by)
          adventure.update!(credit: nil, source_key: nil)
          adventure.publish!(by: by).tap do |publication|
            publication.make_official!(seed.key)
            publication.approve!
          end
        end
      end
    end
  end
end
