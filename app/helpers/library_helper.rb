module LibraryHelper
  # How often a library adventure has been used (Adventure::Library.usage):
  # "Run at 3 tables · copied once", or "Not run yet".
  def library_usage(usage)
    runs, copies = usage.values_at(:runs, :copies)
    return "Not run yet" if runs.zero? && copies.zero?

    [ ("Run at #{pluralize(runs, "table")}" if runs.positive?), ("copied #{copies == 1 ? "once" : "#{copies} times"}" if copies.positive?) ].compact.join(" · ").upcase_first
  end

  # The credit of an adventure that came from someone else's ("“The Drowned
  # Bell” by Grimwilder"), linked to its library page while it's still there:
  # on the campaign page and the editor. Nil when it's nobody else's.
  def adventure_credit(adventure)
    return unless (credit = adventure&.credit)

    key = adventure.source_key
    listed = key.present? && (Adventure::Official.find_by(key) || PublishedAdventure.find_listed_by_key(key))
    listed ? safe_join([ "From the library: ", link_to(credit, library_adventure_path(key)) ]) : credit
  end

  # A library adventure's tabs (adventures/_tabs), for its page and admin's
  # preview: Overview, Characters, each chapter, then the scenes in none. The
  # block makes a tab's URL from its query ({}, { tab: }, { chapter: }).
  def blueprint_tabs(blueprint, part)
    tabs = [ [ "Overview", yield({}), nil, part == :overview ] ]
    tabs << [ "Characters", yield(tab: "characters"), blueprint.pregens.size, part == :characters ] if blueprint.pregens.any?
    blueprint.groups.each_with_index { |group, index| tabs << [ group.title, yield(chapter: index + 1), group.scenes.size, part == [ :chapter, index ], :group ] }
    if blueprint.unsorted_scenes.any? || blueprint.groups.empty?
      tabs << [ (blueprint.groups.empty? ? "Scenes" : "Other scenes"), yield(chapter: "none"), blueprint.unsorted_scenes.size, part == [ :chapter, nil ], :group ]
    end
    tabs
  end
end
