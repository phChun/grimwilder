# A scene, one place earlier or later in its group (ScenePlan#move!), from
# its group's tab (return_to=group) or the Chapters tab.
class Adventures::Scenes::MovesController < ApplicationController
  include AdventureScoped

  def create
    scene = @adventure.scene_plans.find(params[:scene_id])
    scene.move!(params[:direction])
    redirect_to (params[:return_to] == "group" ? helpers.plan_path(@adventure, scene) : adventure_path(@adventure, tab: "groups", anchor: helpers.dom_id(scene, :arrange)))
  end
end
