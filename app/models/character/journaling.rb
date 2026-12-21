# A character's journal at its table (Journal). Seated, or changing hands
# there, it's started: pages already written for it move under its player's
# seat (claimed from the GM, given back), the seat's pages from before
# journals were by character join the first character seated, and Character
# Secrets is there from the start.
module Character::Journaling
  extend ActiveSupport::Concern

  included do
    after_save :start_journal!, if: -> { saved_change_to_campaign_id? || saved_change_to_identity_id? }
  end

  # Its journal at its campaign, or nil at none.
  def journal
    Journal.for(self)
  end

  def start_journal!
    return unless (journal = self.journal)

    seat = journal.membership
    JournalPage.where(character_id: id, membership_id: journal.campaign.memberships.where.not(id: seat.id).select(:id)).update_all(membership_id: seat.id)
    seat.journal_pages.where(character_id: nil).update_all(character_id: id)
    journal.secrets_page
  end
end
