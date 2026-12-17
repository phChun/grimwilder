module AdventuresHelper
  # The editor's tab where a record lives (adventures#show): a scene's group
  # (or the scenes in none), a group's own, a challenge's scene's (or the
  # Chapters tab, for the whole adventure's); :characters, the pre-gens;
  # :groups, Chapters (the order of everything, and the campaign pools); nil or
  # anything else, the overview.
  # The record's own id is the anchor.
  def plan_path(adventure, record = nil)
    case record
    when ScenePlan then adventure_path(adventure, group: record.scene_collection_id || "none", anchor: dom_id(record))
    when SceneCollection then adventure_path(adventure, group: record.id)
    when Challenge then record.scene_plan ? adventure_path(adventure, group: record.scene_plan.scene_collection_id || "none", anchor: dom_id(record)) : adventure_path(adventure, tab: "groups", anchor: dom_id(record))
    when :none then adventure_path(adventure, group: "none")
    when :characters then adventure_path(adventure, tab: "characters")
    when :groups then adventure_path(adventure, tab: "groups")
    else adventure_path(adventure)
    end
  end
end
