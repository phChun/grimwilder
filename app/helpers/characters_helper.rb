module CharactersHelper
  # The path as the player calls it; a renamed one ("Woodmen") names the
  # book's path (Ranger) on hover. No Current: broadcast partials use it.
  def path_label(character)
    return character.path unless character.path_renamed?

    tag.span(character.path_title, class: "path-title", title: character.path, "aria-label": "#{character.path_title} (#{character.path})")
  end

  # Archiving (Character::Archive) takes a character still playing out of their table.
  def archive_character_confirmation(character)
    leaves = " #{character.short_name} leaves #{character.campaign.name}, so the party loses them." if character.active? && character.campaign
    "Archive #{character.name}?#{leaves} You can unarchive them later."
  end

  DAMAGE_SOURCES = { "marked" => "the mark", "bloodied" => "Bloodied", "rattled" => "Rattled", "desperate" => "Desperate", "flesh wound" => "a Flesh Wound" }.freeze

  # A character's owner and their campaign's GM can tick talent uses, and mark
  # harm, marks and conditions.
  def can_spend_talent_uses?(character)
    character.tended_by?(Current.identity)
  end
  alias_method :can_change_damage?, :can_spend_talent_uses?

  # Weapon styles are an optional rule (Campaign::OptionalRules): the form asks
  # for them when the character's table uses it (a new one: any of the owner's
  # tables), or when they're already filled in.
  def weapon_styles_offered?(character)
    return true if character.weapon_styles.any?
    return character.campaign.optional_rule?(:weapon_styles) if character.campaign

    !character.persisted? && Current.identity.campaigns.active.any? { _1.optional_rule?(:weapon_styles) }
  end

  # A talent pick as the sheet shows it: "Wild Fire · Evocation" for a theorem.
  def talent_pick_label(choice, pick)
    name, school = choice.schooled? ? Talent::Choice.split_school(pick) : [ pick, nil ]
    [ title_case(name), school&.capitalize ].compact.join(" · ")
  end

  # "1 thorn from the mark, already added"
  def damage_thorns_note(character, stat)
    reasons = character.damage_reasons(stat)
    "#{pluralize(reasons.size, "thorn")} from #{reasons.map { DAMAGE_SOURCES.fetch(_1) }.to_sentence}, already added" if reasons.any?
  end

  # A named box's title: "Burn Fire", "Charged: spend Fire", "Mark Harm".
  def use_word_title(use, name, spent)
    case use.verb
    when "charge" then spent ? "Charged: spend #{name}'s charge" : "Charge #{name}"
    when "mark" then spent ? "Marked: clear #{name}" : "Mark #{name}"
    else spent ? "Burned: restore #{name}" : "Burn #{name}"
    end
  end

  # "2 left", "1 charged", "1 marked".
  def use_words_left(use, total, spent)
    case use.verb
    when "charge" then "#{spent} charged"
    when "mark" then spent.zero? ? "unhurt" : "#{spent} marked"
    else "#{total - spent} left"
    end
  end

  # A talent's tick in the roll setup: "Using a chosen skill (Duel, Stealth)".
  def talent_bonus_label(character, talent, bonus)
    picks = (choice = talent.choice(bonus.choice)) ? character.picks_for(choice).map { talent_pick_label(choice, _1) } : []
    [ bonus.label, ("(#{picks.join(", ")})" if picks.any?) ].compact.join(" ")
  end

  # What ticking it does: "+1d", "+2d · defense only", "1 of 3 left".
  def talent_bonus_effect(character, bonus, stat)
    dice = character.bonus_dice(bonus, stat)
    use = character.bonus_use(bonus)
    thorns = character.bonus_thorns(bonus)
    [ ("+#{dice}d" if dice.positive?), ("+#{thorns}t" if thorns.positive?), ("defense only" if bonus.defense_only?),
      ("#{character.uses_left(use)} of #{character.use_count(use)} left" if use) ].compact.join(" · ")
  end

  # "Roll 3d + 1t"; stat_roll_controller.js keeps it current as the steppers change.
  def stat_roll_label(dice, thorns)
    "Roll #{dice}d#{" + #{thorns}t" if thorns.positive?}"
  end

  # "GM cleared Bloodied · 3 minutes ago", for a change the owner didn't make.
  def harm_change_line(character)
    who = character.harm_changed_by
    name = character.campaign&.gms&.include?(who) ? "GM" : who&.display_name || "Someone"
    "#{name} #{character.harm_change} · #{time_ago_in_words(character.harm_changed_at)} ago"
  end
end
