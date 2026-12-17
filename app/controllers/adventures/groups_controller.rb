# An adventure's headings (SceneCollection): a chapter of a linear adventure
# ("Chapter 1: Salt and Fog"), or a group of an open one's scenes ("The Village").
# New is a page, from the editor's Chapters tab. Removing one keeps its scenes, under no heading.
class Adventures::GroupsController < ApplicationController
  include AdventureScoped

  before_action :set_group, only: %i[ edit update destroy ]

  def new
    @group = @adventure.scene_collections.new
  end

  def create
    @group = @adventure.scene_collections.new(group_params)
    if @group.save
      redirect_to helpers.plan_path(@adventure, @group), notice: "#{@group.title} is ready for scenes."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @group.update(group_params)
      redirect_to helpers.plan_path(@adventure, @group), notice: "Saved."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @group.destroy
    redirect_to helpers.plan_path(@adventure, :groups), notice: "#{@group.title} removed. Its scenes are still in the plan, in no #{@adventure.group_word}."
  end

  private
    def set_group
      @group = @adventure.scene_collections.find(params[:id])
    end

    def group_params
      params.expect(scene_collection: [ :title, :notes ])
    end
end
