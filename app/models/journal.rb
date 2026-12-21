# A character's journal at their campaign: its JournalPages, the starred
# first, then newest, written when the player likes. Kept under the seat of
# whoever has the character (membership), so it goes when they leave. The
# player writes it; the campaign's GMs may read it while it's shared
# (memberships.journal_shared, on by default, the player's choice for all
# their journals there), and may add pages of their own, which they always see
# and may lock so the player can only read them. A GM's own character has a
# journal too, which they keep as its player.
class Journal
  # The journal page's sort select: scope => label. The first is the default,
  # and the only order the sheet's Journal card uses.
  SORTS = { "favorites_first" => "Favorites first", "chronologically" => "Chronologically", "last_updated" => "Last updated" }.freeze

  attr_reader :character, :membership

  # The character's journal at its campaign, or nil when it's at none (or its
  # owner has no seat there).
  def self.for(character)
    membership = character.campaign&.memberships&.find_by(identity_id: character.identity_id)
    new(membership, character) if membership
  end

  def initialize(membership, character)
    @membership = membership
    @character = character
  end

  def campaign
    membership.campaign
  end

  def pages
    JournalPage.where(membership: membership, character: character)
  end

  # Whether this person may open it: the character's player, or the
  # campaign's GMs (who see their own pages, and the player's while it's shared).
  def readable_by?(viewer)
    own?(viewer) || gm?(viewer)
  end

  # The pages this person may read, in a SORTS order (favorites first unless
  # another is named).
  def pages_for(viewer, sort: nil)
    return JournalPage.none unless readable_by?(viewer)

    sorted = pages.public_send(SORTS.key?(sort.to_s) ? sort.to_s : SORTS.keys.first)
    own?(viewer) || membership.journal_shared? ? sorted : sorted.by_gm
  end

  # Whether this person may add a page: the player, or a GM.
  def writable_by?(viewer)
    readable_by?(viewer)
  end

  # The player's own pages and the GM's unlocked ones are theirs to change;
  # a GM's are the GMs'.
  def editable_by?(page, viewer)
    return false unless page.membership_id == membership.id && page.character_id == character.id && readable_by?(viewer)

    page.by_gm? ? gm?(viewer) || (own?(viewer) && !page.locked?) : own?(viewer)
  end

  # Only the player stars their pages.
  def favoritable_by?(viewer)
    own?(viewer)
  end

  # Its player's: the character's own player, a GM of their own character.
  def own?(viewer)
    viewer == membership
  end

  # A new page by this person: a GM's on someone else's may be locked, the player's starred.
  def write!(viewer, title:, body:, locked: false, favorite: false)
    by_gm = gm?(viewer) && !own?(viewer)
    pages.create!(title: title, body: body, by_gm: by_gm, locked: by_gm && locked, favorite: favoritable_by?(viewer) && favorite)
  end

  # Character Secrets: the GM's page every journal starts with, open to both.
  def secrets_page
    pages.by_gm.find_by(title: JournalPage::SECRETS) || pages.create!(title: JournalPage::SECRETS, by_gm: true, favorite: true)
  end

  private
    def gm?(viewer)
      viewer&.gm? && viewer.campaign_id == membership.campaign_id
    end
end
