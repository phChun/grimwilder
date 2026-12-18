# A deep copy of an adventure (headings, scenes, challenges and pre-gens) for someone else to edit: from the library, a friend's, or the
# campaign's own copy when one is run (Adventure::Running). The copy remembers
# where it came from and credits it; nothing played is copied, so every scene
# is ready to play again.
module Adventure::Copying
  extend ActiveSupport::Concern

  # What a copy takes from the original besides its headings and scenes.
  # A challenge's own columns; its scene is the copy's, and it's not placed.
  CHALLENGE_COPIED = %w[ name kind size phases hidden tick traits moves fail_state monster_key role_key position ].freeze
  COPIED = %w[ title summary flow pitch setting party_is party_never group_arc players_min players_max starting_level optional_rules allowed_paths pregens_only ].freeze

  # to: who owns the copy. campaign: makes it that campaign's own.
  def copy!(to:, campaign: nil)
    transaction do
      copy = Adventure.create!(attributes.slice(*COPIED).merge(identity: to, campaign: campaign, source_adventure: self, source_key: source_key, credit: credit_for_copy))
      sessions = scene_collections.ordered.to_h do |collection|
        [ collection.id, copy.scene_collections.create!(collection.attributes.slice(*%w[ title notes position ])) ]
      end
      scenes = scene_plans.ordered.to_h do |plan|
        [ plan.id, copy.scene_plans.create!(plan.attributes.slice(*%w[ title notes story_question opening spotlight crucible_keys gm_moves position ])
          .merge(scene_collection: sessions[plan.scene_collection_id])) ]
      end
      challenges.ordered.each do |challenge|
        copy.challenges.create!(challenge.attributes.slice(*CHALLENGE_COPIED).merge(scene_plan: scenes[challenge.scene_plan_id]))
      end
      # A campaign's copy has none: running put them at its table instead.
      pregens.ordered.each { _1.duplicate(identity: to, adventure: copy) } unless campaign
      copy
    end
  end

  # "Based on “The Drowned Bell” by Gwen", or the original's own credit if
  # it's a copy too, so a copy of a copy still names who wrote it.
  def credit_for_copy
    credit || "Based on “#{title}” by #{identity&.display_name || "a removed account"}"
  end
end
