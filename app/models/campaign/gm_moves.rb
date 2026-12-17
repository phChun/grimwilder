# The GM making one of the book's eight moves (pg. 99–102, config/grimwild.yml
# gm_moves:) at the table, logged for everyone (the book makes them in the
# open), or for the GM alone. Some change things on the spot:
#
#   Build Up   each character here takes spark (up to 2), and the GM suspense
#   Clue In    the GM takes suspense
#   Resolve    the GM takes suspense
#
# The rest only go in the log: damage from Hit Hard is dealt on the sheets as
# ever. A move that gives players spark is always in the open.
module Campaign::GmMoves
  extend ActiveSupport::Concern

  SPARK_MOVES = %w[ build_up ].freeze
  SUSPENSE_MOVES = %w[ build_up clue_in resolve ].freeze

  class_methods do
    # What a move does here, for the form: "Each character here takes spark; you take suspense."
    def gm_move_effect(key)
      if SPARK_MOVES.include?(key) then "Everyone here takes spark (up to 2), and you take 1 suspense."
      elsif SUSPENSE_MOVES.include?(key) then "You take 1 suspense."
      end
    end
  end

  def make_gm_move!(key, by:, note: nil, gm_only: false)
    move = Grimwild.gm_move(key) || raise(ArgumentError, "Pick a move.")
    gm_only = false if SPARK_MOVES.include?(key)

    transaction do
      sparked = SPARK_MOVES.include?(key) ? resting_characters.select { |character| character.settle_spark(take: true).tap { character.save! if _1 } } : []
      increment!(:suspense) if SUSPENSE_MOVES.include?(key)
      rolls.create!(kind: "move", identity: by, name: move["name"], stat: key, question: note.to_s.squish.first(200).presence, gm_only: gm_only,
        sides: sparked.map { { "character_id" => _1.id, "name" => _1.name } }, spark_gained: sparked.any?).tap do
        sparked.each(&:broadcast_refresh_later)
        broadcast_table_refresh
      end
    end
  end
end
