# Story rolls (pg. 17): luck, or how true a doubtful detail is, read from good
# (perfect) to bad (disaster). Usually 2d; 1d for bad odds, 3d for good, and
# thorns are rare but allowed. Made for a character, it can take spark like any
# roll, and a disaster gives spark (pg. 13). For no one in particular, the GM
# can keep it secret (gm_only): it's in the GM's log alone, as hidden pools are.
# One asking its scene's story question is what the scene opened with.
#
# A custom roll (custom) is a story roll anyone at the table makes for
# themselves, from the chat bar's dice: any 1–6d against up to 4t, read the
# same way, with no character, so no spark and no talents after it. Like a
# roll from a sheet, it can be kept to the roller and the GM (gm_only).
module Roll::Story
  extend ActiveSupport::Concern

  ODDS = { 1 => "bad odds", 2 => "even odds", 3 => "good odds" }.freeze
  CUSTOM_DICE = 1..6

  included do
    after_create { scene.opened_with!(self) if story? && !custom? && scene }
  end

  class_methods do
    # rolled: { dice:, thorns: } the player already rolled at a roll call, with
    # their spark already spent and any talent dice in (RollCall); otherwise
    # the server rolls here. talent_bonuses: what those talents added.
    # assists: [{ "character_id", "name", "die" }] rolled at the roll call.
    def custom!(campaign:, by:, dice: 2, thorns: 0, question: nil, gm_only: false, random: Random)
      raise ArgumentError, "Roll 1 to #{CUSTOM_DICE.max} dice." unless dice.in?(CUSTOM_DICE)
      raise ArgumentError, "Thorns go from 0 to #{Character::Rolling::MAX_EXTRA}." unless thorns.in?(0..Character::Rolling::MAX_EXTRA)

      result = Grimwild::Dice.roll(dice, thorns, random: random)
      create!(
        campaign: campaign, identity: by, kind: "story", custom: true, name: by.display_name,
        question: question.to_s.squish.first(200).presence, dice: result.dice, thorns: result.thorns,
        outcome: result.result, critical: result.critical, stat_dice: dice, gm_only: gm_only
      )
    end

    def story!(campaign:, by:, question: nil, odds: 2, thorns: 0, character: nil, spend_spark: 0, talent_bonuses: [], assists: [], rolled: nil, gm_only: false, random: Random)
      raise ArgumentError, "Pick 1d, 2d or 3d for the odds." unless ODDS.key?(odds)
      raise ArgumentError, "Thorns go from 0 to #{Character::Rolling::MAX_EXTRA}." unless thorns.in?(0..Character::Rolling::MAX_EXTRA)
      raise ArgumentError, "Only a character can spend spark." if character.nil? && spend_spark != 0
      raise ArgumentError, "Only a roll for no one in particular can be kept from the table." if gm_only && character
      character&.check_spark_spend!(spend_spark) unless rolled

      result = rolled ? Grimwild::Dice.interpret(rolled[:dice] + assists.pluck("die"), rolled[:thorns]) : Grimwild::Dice.roll(odds + spend_spark, thorns, random: random)

      transaction do
        gained = character&.settle_spark(spent: rolled ? 0 : spend_spark, take: result.result == "disaster") || false
        character&.save!

        create!(
          campaign: campaign, identity: by, character: character, kind: "story",
          name: character&.name || by.display_name, question: question.to_s.squish.first(200).presence,
          dice: rolled ? rolled[:dice] : result.dice, thorns: result.thorns, outcome: result.result, critical: result.critical,
          stat_dice: odds, spark_spent: spend_spark, spark_gained: gained, talent_bonuses: talent_bonuses, assists: assists,
          gm_only: gm_only
        )
      end
    end
  end

  def odds
    ODDS[stat_dice]
  end
end
