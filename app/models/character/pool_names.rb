# The character's own names for a talent's pools, where the talent says
# they're meant to be named (`nameable: true` in talents.yml): Channel
# Divinity's rites are touchstones for spells (pg. 61), so a cleric's major
# rite might be Dawnfire. The owner or the campaign's GM names them on the
# talent's card; the pools carry the name ("Odo: Dawnfire (major rite)").
#
# pool_names: { "channel-divinity/major-rite" => "Dawnfire" }, keyed by the use's id.
module Character::PoolNames
  NAME_LIMIT = 40

  # A pool's name at the table: the character's, then the name they gave it.
  def talent_pool_name(use)
    "#{name}: #{pool_label(use)}"
  end

  # "Dawnfire (major rite)", or the book's label while it has no name.
  def pool_label(use)
    custom = pool_names[use.id]
    custom.present? ? "#{custom} (#{use.label.downcase})" : use.label
  end

  # Saves names for the talent's nameable pools (blank clears one) and renames
  # its pools at the table now, rather than at the next refill.
  def name_talent_pools!(key, names)
    talent = talent_entry(key)
    uses = talent.uses.select(&:nameable?)
    raise ActiveRecord::RecordNotFound, "#{talent.name} has no pools to name" if uses.empty?

    given = names.to_h.stringify_keys
    updated = uses.each_with_object(pool_names.except(*uses.map(&:id))) do |use, all|
      value = given[use.key].to_s.squish.truncate(NAME_LIMIT, omission: "")
      all[use.id] = value if value.present?
    end

    transaction do
      update!(pool_names: updated)
      uses.each { |use| talent_pools.where(use_key: use.id).update_all(name: talent_pool_name(use)) }
    end
  end
end
