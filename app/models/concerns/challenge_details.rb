# A challenge's write-up (pg. 105): up to 2 traits (what makes it hard to
# deal with), 3 moves (what it does when the GM makes a move) and a fail state
# (what happens if the pool runs out against the party). All optional, set by
# the GM, and shown only to GMs for now; the book says players should usually
# know the fail state, so a "show it" box may follow. On a Pool at the table,
# and on a Challenge planned in an adventure, which becomes one. Either can
# come from a bestiary monster (monster_key) or a combat-kit role (role_key),
# through the forms' From the bestiary.
module ChallengeDetails
  extend ActiveSupport::Concern

  TRAIT_COUNT = 2
  MOVE_COUNT = 3
  # Each trait and move is cut to this; the fail state to FAIL_STATE_LIMIT.
  LINE_LIMIT = 120
  FAIL_STATE_LIMIT = 200

  included do
    normalizes :fail_state, with: ->(value) { value.to_s.squish.first(FAIL_STATE_LIMIT).presence }
    normalizes :monster_key, :role_key, with: ->(value) { value.to_s.strip.presence }
  end

  # The bestiary monster it was made from (monster_key), or nil, also for a key
  # monsters.yml no longer has. Only a link: its traits and moves are its own.
  def monster
    Monster.find_by(monster_key)
  end

  # Its combat-kit role (role_key, for a foe built from a tier and a role, like
  # goblins), else its monster's usual one; nil if neither is known.
  def role
    Monster::Role.find_by(role_key) || monster&.role
  end

  def traits=(value)
    super(challenge_lines(value).first(TRAIT_COUNT))
  end

  def moves=(value)
    super(challenge_lines(value).first(MOVE_COUNT))
  end

  def challenge?
    traits.any? || moves.any? || fail_state.present?
  end

  private
    # A form sends a list, or Rails' {"0"=>…} hash.
    def challenge_lines(value)
      value = value.to_h.sort_by { |key, _| key.to_i }.map(&:last) if value.respond_to?(:to_h) && !value.is_a?(Array)
      Array(value).map { _1.to_s.squish.first(LINE_LIMIT) }.compact_blank
    end
end
