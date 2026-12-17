# An adventure shared in the library by its author: a frozen snapshot (data,
# an Adventure::Blueprint's shape), so later edits change nothing until the
# author sends them and an admin approves (pending_data, then approve!). The
# author agrees to CC BY 4.0 each time they send one; the library credits them
# by display name. One per adventure. An admin can take a listed one down
# (hide!), as after a report (LibraryReport); the author can unpublish (destroy).
class PublishedAdventure < ApplicationRecord
  LICENCE = "CC BY 4.0".freeze
  LICENCE_URL = "https://creativecommons.org/licenses/by/4.0/".freeze
  KEY_PREFIX = "shared-".freeze

  belongs_to :identity
  belongs_to :adventure, optional: true
  has_many :reports, class_name: "LibraryReport", dependent: :delete_all

  scope :listed, -> { where.not(data: nil).where(hidden_at: nil) }
  scope :waiting, -> { where.not(pending_data: nil) }
  scope :newest_first, -> { order(approved_at: :desc, id: :desc) }

  def self.find_listed_by_key(key)
    listed.find_by(id: key.to_s.delete_prefix(KEY_PREFIX)) if key.to_s.match?(/\A#{KEY_PREFIX}\d+\z/o)
  end

  def key = "#{KEY_PREFIX}#{id}"

  def listed? = data.present? && hidden_at.nil?
  def hidden? = hidden_at.present?
  def waiting? = pending_data.present?

  # What the library shows and copies, and what's waiting for review.
  def blueprint = (Adventure::Blueprint.new(data, key: key, author: author_name, licence: licence, published: self) if data)
  def pending_blueprint = (Adventure::Blueprint.new(pending_data, key: key, author: author_name, licence: licence, published: self) if pending_data)

  def author_name = identity.display_name
  def title = (pending_data || data).to_h["title"]

  # Send the adventure as it is now for review. The listed one, if any, stays
  # until it's approved.
  def submit!(snapshot)
    update!(pending_data: snapshot, submitted_at: Time.current, review_note: nil, licence: LICENCE)
  end

  # An admin lists what's waiting: it replaces the listed one, and a taken-down one comes back.
  def approve!
    raise ArgumentError, "Nothing is waiting for review." unless waiting?

    transaction do
      update!(data: pending_data, pending_data: nil, approved_at: Time.current, hidden_at: nil, review_note: nil)
      reports.open.update_all(resolved_at: Time.current)
    end
  end

  # An admin turns down what's waiting, with a note for the author.
  def decline!(note)
    update!(pending_data: nil, review_note: note.to_s.squish.first(300).presence)
  end

  # An admin takes a listed one down, closing its reports.
  def hide!(note = nil)
    transaction do
      update!(hidden_at: Time.current, review_note: note.to_s.squish.first(300).presence)
      reports.open.update_all(resolved_at: Time.current)
    end
  end
end
