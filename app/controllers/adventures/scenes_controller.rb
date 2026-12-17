# An adventure's scenes (ScenePlan): each a title, and optionally an opening
# to read aloud, notes, a story roll question and crucibles, in a session or
# unsorted. New is the form that takes a card's Add a scene button's place
# in the editor (its new_scene_plan frame); session= picks the session.
class Adventures::ScenesController < ApplicationController
  include AdventureScoped

  before_action :set_scene, only: %i[ edit update destroy ]

  def new
    @scene = @adventure.scene_plans.new(scene_collection: @adventure.scene_collections.find_by(id: params[:session]))
  end

  def create
    @scene = @adventure.scene_plans.new(scene_params)
    if @scene.save
      redirect_to adventure_path(@adventure, anchor: helpers.dom_id(@scene)), notice: "#{@scene.title} is ready to play."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @scene.update(scene_params)
      redirect_to adventure_path(@adventure, anchor: helpers.dom_id(@scene)), notice: "Saved."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @scene.destroy
    redirect_to adventure_path(@adventure), notice: "#{@scene.title} removed."
  end

  private
    def set_scene
      @scene = @adventure.scene_plans.find(params[:id])
    end

    # A scene can move to another session on its own (the Move menu), so
    # each field is only set when it's sent.
    def scene_params
      params.expect(scene_plan: [ :title, :opening, :notes, :story_question, :spotlight, :scene_collection_id, crucible_keys: [] ]).tap do |permitted|
        permitted[:scene_collection] = @adventure.scene_collections.find_by(id: permitted.delete(:scene_collection_id)) if permitted.key?(:scene_collection_id)
      end
    end
end
