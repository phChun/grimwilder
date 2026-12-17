# Someone flagging a shared adventure in the library (it copies a published
# book, it's hateful, …) for an admin, who dismisses it or takes the adventure
# down (PublishedAdventure#hide!). The reporter is kept for the admin, nulled
# if their account is removed.
class LibraryReport < ApplicationRecord
  REASON_LIMIT = 500

  belongs_to :published_adventure
  belongs_to :identity, optional: true

  normalizes :reason, with: ->(value) { value.to_s.strip }
  validates :reason, presence: true, length: { maximum: REASON_LIMIT }

  scope :open, -> { where(resolved_at: nil) }

  def dismiss! = update!(resolved_at: Time.current)
end
