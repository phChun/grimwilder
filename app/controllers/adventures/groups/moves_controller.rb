# A group, and so its tab, one place earlier or later (SceneCollection#move!),
# from the editor's Chapters tab.
class Adventures::Groups::MovesController < ApplicationController
  include AdventureScoped

  def create
    group = @adventure.scene_collections.find(params[:group_id])
    group.move!(params[:direction])
    redirect_to adventure_path(@adventure, tab: "groups", anchor: helpers.dom_id(group, :arrange))
  end
end
