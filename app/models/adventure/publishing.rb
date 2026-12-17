# Sharing an adventure in the library: its author sends it as it stands now
# (snapshot, an Adventure::Blueprint's shape, every note included) to be
# reviewed (PublishedAdventure#submit!), agreeing to CC BY 4.0. Later edits
# change nothing in the library until sent again and approved.
module Adventure::Publishing
  extend ActiveSupport::Concern

  included do
    # Deleting the adventure takes it out of the library too.
    has_one :publication, class_name: "PublishedAdventure", dependent: :destroy
  end

  # Why it can't be shared yet, or empty when it can.
  def unpublishable_reasons
    [
      ("It needs a summary, so people know what it's about." if summary.blank?),
      ("It needs at least one scene." if scene_plans.none?)
    ].compact
  end

  def publish!(by:)
    raise ArgumentError, "Only the adventure's owner can share it." unless standalone? && identity_id == by.id
    raise ArgumentError, unpublishable_reasons.to_sentence if unpublishable_reasons.any?

    with_lock do
      (publication || build_publication(identity: identity)).tap { _1.submit!(snapshot) }
    end
  end

  # The adventure as data: overview, sessions, scenes, challenges, and its
  # characters with their items and arcana.
  def snapshot
    plans = scene_plans.ordered.includes(:challenges).group_by(&:scene_collection_id)
    attributes.slice(*Adventure::Copying::COPIED).merge(
      "sessions" => scene_collections.ordered.map { |collection| { "title" => collection.title, "notes" => collection.notes, "scenes" => plans.fetch(collection.id, []).map { snapshot_scene(_1) } } },
      "scenes" => plans.fetch(nil, []).map { snapshot_scene(_1) },
      "challenges" => challenges.adventure_wide.ordered.map { snapshot_challenge(_1) },
      "pregens" => pregens.ordered.includes(:items, :arcana).map { snapshot_character(_1) }
    ).deep_transform_values { _1.is_a?(Time) ? _1.iso8601 : _1 }
  end

  private
    def snapshot_scene(plan)
      plan.attributes.slice(*Adventure::Blueprint::SCENE).merge("challenges" => plan.challenges.sort_by(&:position).map { snapshot_challenge(_1) })
    end

    def snapshot_challenge(challenge)
      challenge.attributes.slice(*(Adventure::Blueprint::CHALLENGE - %w[ phases ])).tap do |attributes|
        attributes["phases"] = challenge.phases_text if challenge.linked?
        attributes.delete("size") if challenge.linked?
      end
    end

    def snapshot_character(character)
      character.attributes.slice(*Character::Duplicating::COPIED).merge(
        "items" => character.items.sort_by(&:id).map { _1.attributes.slice(*Adventure::Blueprint::ITEM) },
        "arcana" => character.arcana.sort_by(&:id).map { _1.attributes.except(*Adventure::Blueprint::ARCANUM_SKIPPED) }
      )
    end
end
