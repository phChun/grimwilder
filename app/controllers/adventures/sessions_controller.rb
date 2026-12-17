# An adventure's sessions (SceneCollection): "Session 1: Salt and Fog". New
# is the form that takes the "Create new session" card's place in the editor
# (its new_scene_collection frame). Removing a session keeps its scenes, as
# unsorted ones.
class Adventures::SessionsController < ApplicationController
  include AdventureScoped

  before_action :set_session, only: %i[ edit update destroy ]

  def new
    @session = @adventure.scene_collections.new
  end

  def create
    @session = @adventure.scene_collections.new(session_params)
    if @session.save
      redirect_to adventure_path(@adventure, anchor: helpers.dom_id(@session)), notice: "#{@session.title} is ready for scenes."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @session.update(session_params)
      redirect_to adventure_path(@adventure, anchor: helpers.dom_id(@session)), notice: "Saved."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @session.destroy
    redirect_to adventure_path(@adventure), notice: "#{@session.title} removed. Its scenes are still in the plan, as unsorted scenes."
  end

  private
    def set_session
      @session = @adventure.scene_collections.find(params[:id])
    end

    def session_params
      params.expect(scene_collection: [ :title, :notes ])
    end
end
