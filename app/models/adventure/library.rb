# The library: Grimwilder's own adventures (official shared ones), then those
# GMs shared, newest first, all approved (PublishedAdventure.listed), each an
# Adventure::Blueprint keyed for its URL ("drowned_bell", "shared-12").
module Adventure::Library
  module_function

  def all
    official + shared
  end

  def official
    PublishedAdventure.listed.official.order(:id).includes(:identity).map(&:blueprint)
  end

  def shared
    PublishedAdventure.listed.by_gms.newest_first.includes(:identity).map(&:blueprint)
  end

  def find(key)
    PublishedAdventure.find_listed_by_key(key)&.blueprint || raise(ActiveRecord::RecordNotFound, "No adventure #{key.inspect} in the library")
  end

  # How often each was used: { key => { runs:, copies: } }, counted from the
  # campaigns and adventures that came from it (source_key), copies of copies
  # included. Deleted ones no longer count.
  def usage(keys)
    counts = Adventure.where(source_key: keys).group(:source_key, Arel.sql("campaign_id IS NOT NULL")).count
    keys.index_with { |key| { runs: counts.fetch([ key, 1 ], 0) + counts.fetch([ key, true ], 0), copies: counts.fetch([ key, 0 ], 0) + counts.fetch([ key, false ], 0) } }
  end
end
