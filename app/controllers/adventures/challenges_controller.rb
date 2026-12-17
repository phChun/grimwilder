# An adventure's challenges (Challenge): a scene's (scene=), placed on the
# table when that scene is on, or the whole adventure's. Each is a pool's
# name, kind and dice (or linked phases), and its write-up: traits, moves and
# a fail state (pg. 101–102).
class Adventures::ChallengesController < ApplicationController
  include AdventureScoped

  before_action :set_challenge, only: %i[ edit update destroy ]

  def new
    @challenge = @adventure.challenges.new(scene_plan: @adventure.scene_plans.find_by(id: params[:scene]))
  end

  def create
    @challenge = @adventure.challenges.new(challenge_params)
    if @challenge.save
      redirect_to adventure_path(@adventure, anchor: helpers.dom_id(@challenge)), notice: "#{@challenge.name} is ready."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @challenge.update(challenge_params)
      redirect_to adventure_path(@adventure, anchor: helpers.dom_id(@challenge)), notice: "Saved."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @challenge.destroy
    redirect_to adventure_path(@adventure, anchor: (helpers.dom_id(@challenge.scene_plan) if @challenge.scene_plan)), notice: "#{@challenge.name} removed."
  end

  private
    def set_challenge
      @challenge = @adventure.challenges.find(params[:id])
    end

    def challenge_params
      params.expect(challenge: [ :name, :kind, :size, :phases_text, :hidden, :tick, :fail_state, :scene_plan_id, traits: [], moves: [] ]).tap do |permitted|
        permitted[:scene_plan] = @adventure.scene_plans.find_by(id: permitted.delete(:scene_plan_id)) if permitted.key?(:scene_plan_id)
      end
    end
end
