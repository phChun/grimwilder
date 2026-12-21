# A secret for whoever takes a ready-made character: written on a pre-gen
# (Character::Pregens) or a character up for grabs (Character::Claiming), seen
# only by its owner (the author, or the GM holding it), and moved into the
# character's Character Secrets journal page when a player picks it
# (deliver_secret_to!), which goes with it to their seat
# (Character::Journaling). It's dropped from any other character, so a
# played sheet, which the whole table reads, never carries one.
module Character::Secret
  extend ActiveSupport::Concern

  SECRET_LIMIT = 2_000

  included do
    normalizes :secret, with: ->(value) { value.strip.first(SECRET_LIMIT).presence }
    validates :secret, length: { maximum: SECRET_LIMIT }
    before_validation { self.secret = nil unless keeps_secret? }
  end

  # Ready-made, for someone else to take.
  def keeps_secret? = pregen? || up_for_grabs?

  # Into the character's Character Secrets page (after what's already
  # there), for the player picking it. Nothing when there's no secret.
  def deliver_secret_to!(identity)
    return if secret.blank? || !identity.membership_in(campaign) || !(journal = self.journal)

    page = journal.secrets_page
    page.update!(body: [ page.body.presence, secret ].compact.join("\n\n").first(JournalPage::BODY_LIMIT))
  end
end
