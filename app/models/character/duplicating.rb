# A copy of a character: the same sheet, ready to play from the start. For an
# adventure's pre-gens, run at a table or copied, and for a GM's "Make a copy".
#
# Every column on characters is either COPIED or RESET (a test holds a new
# column to that), and a copy takes nothing from play: no rolls, log, journal,
# sessions, talent uses or pools. Items and arcana come along as fresh rows.
#
# A copy keeps the sheet as built, so the rules for a new character (stats
# that add up to a starting total, a table's starting level) don't apply to
# it; a table's other settings (paths open, who makes characters) still do.
module Character::Duplicating
  extend ActiveSupport::Concern

  COPIED = %w[
    name path path_title level level_zero brawn agility wits presence
    backgrounds traits not_trait desires not_desire features weapons weapon_styles arcs bonds talents notes
    talent_keys talent_skins pool_names talent_choices eldritch_talent_keys stat_progression legacy_core
    oathbroken_at oath_redeemed_at armor secret
  ].freeze

  # Given (identity, campaign, adventure, up_for_grabs), made fresh by the database
  # (id, timestamps) or left at their defaults: fresh play state.
  RESET = %w[
    id identity_id campaign_id adventure_id up_for_grabs created_at updated_at
    xp spark thread marked_brawn marked_agility marked_wits marked_presence bloodied rattled desperate conditions
    vex vex_subject harm_change harm_changed_at harm_changed_by_id talent_uses talent_state
    status status_changed_at farewell archived_at prep_note prep_thread
  ].freeze

  # campaign: seats the copy there (one of identity's campaigns). up_for_grabs:
  # held by identity, a GM there, for a player to pick. adventure: a pre-gen
  # for that adventure of identity's (Character::Pregens).
  def duplicate(identity:, campaign: nil, adventure: nil, up_for_grabs: false)
    copy = Character.new(attributes.slice(*COPIED).merge(identity: identity, campaign: campaign, adventure: adventure, up_for_grabs: up_for_grabs))
    copy.bonds = bonds.map { _1.except("character_id") }
    copy.duplicating = true

    transaction do
      copy.thread = copy.session_thread
      copy.save!
      items.ordered.each { copy.items.create!(_1.attributes.slice(*%w[ name description counted quantity ])) }
      arcana.ordered.each do |arcanum|
        copy.arcana.create!(arcanum.attributes.except(*%w[ id character_id created_at updated_at used_at rolled_touchstones lock_ready ]))
      end
      if copy.campaign
        copy.refresh_talent_pools!(per: :session)
        copy.refresh_rule_pools!
      end
    end
    copy
  end

  # Set on a copy being made, which keeps its source's level and stats.
  attr_accessor :duplicating
end
