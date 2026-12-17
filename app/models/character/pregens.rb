# Pre-gens: characters written for an adventure (adventure_id), owned by its
# owner and at no table. They're left out of their owner's own lists (the
# Characters page, seating: `own`), take the adventure's rules as a table's
# (Character::TableSettings#table_rules), and can't play. Copying the
# adventure copies them; running it puts copies at the new table, up for
# grabs (Adventure::Running), for players to pick.
module Character::Pregens
  extend ActiveSupport::Concern

  included do
    belongs_to :adventure, optional: true, inverse_of: :pregens

    scope :own, -> { where(adventure_id: nil) }

    validate :pregen_of_own_adventure, if: :adventure
  end

  def pregen?
    adventure_id.present?
  end

  private
    def pregen_of_own_adventure
      if !adventure.standalone? || adventure.identity_id != identity_id
        errors.add(:adventure, "must be one of your own adventures")
      elsif campaign || up_for_grabs?
        errors.add(:adventure, "characters made for it wait for the adventure to be run, at no table")
      end
    end
end
