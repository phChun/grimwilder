# An adventure shared in the library by its author: a frozen snapshot (data,
# an Adventure::Blueprint's shape), so later edits change nothing until the
# author sends them and an admin approves (pending_data, then approve!). The
# author agrees to CC BY 4.0 each time they send one; the library credits them
# by display name. One per adventure. An admin can take a listed one down
# (hide!), as after a report (LibraryReport); the author can unpublish (destroy).
#
# Grimwilder's own adventures are shared ones an admin marked official
# (make_official!): listed first, and keyed by a readable slug ("drowned_bell")
# rather than "shared-12". One an admin owns is credited to Grimwilder; a GM's
# keeps its author's credit and licence, as CC BY 4.0 asks. They're sent,
# versioned and reviewed like any other.
class PublishedAdventure < ApplicationRecord
  LICENCE = "CC BY 4.0".freeze
  LICENCE_URL = "https://creativecommons.org/licenses/by/4.0/".freeze
  KEY_PREFIX = "shared-".freeze
  NOTE_LIMIT = 300
  OFFICIAL_AUTHOR = "Grimwilder".freeze
  SLUG = /\A[a-z][a-z0-9_]*\z/
  DECISIONS = %w[ approve decline ].freeze

  belongs_to :identity
  belongs_to :adventure, optional: true
  has_many :reports, class_name: "LibraryReport", dependent: :delete_all

  validates :slug, format: { with: SLUG, message: "is lowercase letters, digits and underscores" }, uniqueness: true, allow_nil: true

  scope :listed, -> { where.not(data: nil).where(hidden_at: nil) }
  scope :waiting, -> { where.not(pending_data: nil) }
  scope :newest_first, -> { order(approved_at: :desc, id: :desc) }
  scope :official, -> { where(official: true) }
  scope :by_gms, -> { where(official: false) }

  def self.find_listed_by_key(key)
    listed.find_by_key(key)
  end

  # By library key, whatever its state: an admin's view of one waiting or
  # taken down.
  def self.find_by_key(key)
    if key.to_s.match?(/\A#{KEY_PREFIX}\d+\z/o)
      find_by(id: key.to_s.delete_prefix(KEY_PREFIX), slug: nil)
    elsif key.to_s.match?(SLUG)
      find_by(slug: key.to_s)
    end
  end

  # What admins have to look at (Admin › Library): a version waiting, or open reports.
  scope :needing_a_look, -> { waiting.or(where(id: LibraryReport.open.select(:published_adventure_id))) }

  def key = slug || "#{KEY_PREFIX}#{id}"

  # Make it one of Grimwilder's own, keyed by slug (an admin, from its library
  # page or bin/rails library:import).
  def make_official!(slug)
    update!(official: true, slug: slug)
  end

  def listed? = data.present? && hidden_at.nil?
  def hidden? = hidden_at.present?
  def waiting? = pending_data.present?

  # What the library shows and copies, and what's waiting for review.
  # Official ones an admin owns are credited to Grimwilder, with no licence shown.
  def blueprint = (Adventure::Blueprint.new(data, key: key, author: author_name, licence: shown_licence, published: self) if data)
  def pending_blueprint = (Adventure::Blueprint.new(pending_data, key: key, author: author_name, licence: shown_licence, published: self) if pending_data)

  def by_grimwilder? = official? && identity.admin?
  def author_name = by_grimwilder? ? OFFICIAL_AUTHOR : identity.display_name
  def shown_licence = (licence unless by_grimwilder?)
  def title = (pending_data || data).to_h["title"]

  # Send the adventure as it is now for review. The listed one, if any, stays
  # until it's approved.
  # Each send is the next version, its number kept in the snapshot.
  def submit!(snapshot)
    version = versions_count + 1
    update!(pending_data: snapshot.merge("version" => version), versions_count: version, submitted_at: Time.current, review_note: nil, review_decision: nil, licence: LICENCE)
  end

  # The listed version's number, and the waiting one's (nil when there's none).
  def listed_version = data && Adventure::Blueprint.version_of(data)
  def pending_version = pending_data && Adventure::Blueprint.version_of(pending_data)

  # An admin's review of what's waiting (the review modal): "approve", with an
  # optional comment for the author, or "decline", which needs one.
  def review!(decision, note: nil)
    case decision.to_s
    when "approve" then approve!(note)
    when "decline" then decline!(note)
    else raise ArgumentError, "Approve or decline it."
    end
  end

  # Lists what's waiting: it replaces the listed one, and a taken-down one comes back.
  def approve!(note = nil)
    raise ArgumentError, "Nothing is waiting for review." unless waiting?

    transaction do
      update!(data: pending_data, pending_data: nil, approved_at: Time.current, hidden_at: nil, review_note: tidy_note(note), review_decision: "approved")
      reports.open.update_all(resolved_at: Time.current)
    end
  end

  # Turns down what's waiting, saying why for the author.
  def decline!(note)
    raise ArgumentError, "Nothing is waiting for review." unless waiting?
    raise ArgumentError, "Say why, for the author: a decline needs a comment." if tidy_note(note).nil?

    update!(pending_data: nil, review_note: tidy_note(note), review_decision: "declined")
  end

  def declined? = review_decision == "declined"

  # An admin takes a listed one down, closing its reports.
  def hide!(note = nil)
    transaction do
      update!(hidden_at: Time.current, review_note: tidy_note(note), review_decision: "hidden")
      reports.open.update_all(resolved_at: Time.current)
    end
  end

  private
    def tidy_note(note) = note.to_s.squish.first(NOTE_LIMIT).presence
end
