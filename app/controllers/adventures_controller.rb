# The Adventures section: your adventures (index, with New adventure), and the
# editor (show), which is also where a campaign's GMs plan its own copy. The
# overview saves from its fold in the editor (update). Deleting is only for
# your own adventures; a campaign's copy goes with its campaign.
class AdventuresController < ApplicationController
  include AdventureScoped
  skip_before_action :set_adventure, :refuse_when_campaign_archived, only: %i[ index create ]

  def index
    @adventure = Adventure.new
    load_index
  end

  def create
    @adventure = Current.identity.adventures.new(title: params.expect(adventure: [ :title ])[:title])
    if @adventure.save
      redirect_to @adventure, notice: "#{@adventure.title} is ready to plan. Add sessions and scenes, or paste an outline."
    else
      load_index
      render :index, status: :unprocessable_entity
    end
  end

  def show
    @sessions = @adventure.scene_collections.ordered.includes(:scene_plans).to_a
    @unsorted = @adventure.unsorted_scenes.to_a
    @challenges = @adventure.challenges.ordered.group_by(&:scene_plan_id)
    @pregens = @adventure.pregens.ordered.to_a
    if (campaign = @adventure.campaign)
      @last_session = campaign.last_scene_collection
      @sessions = campaign.scene_collections_last_played_first.then { |order| @sessions.sort_by { order.index(_1) || 0 } }
      @played = @adventure.scene_plans.played.includes(scene: :play_session).order(updated_at: :desc).limit(10)
    end
  end

  def update
    if @adventure.update(adventure_params)
      redirect_to adventure_path(@adventure, anchor: "overview"), notice: "Saved."
    else
      show
      render :show, status: :unprocessable_entity
    end
  end

  def destroy
    raise ActiveRecord::RecordNotFound unless @adventure.standalone?

    @adventure.destroy!
    redirect_to adventures_path, notice: "#{@adventure.title} deleted."
  end

  private
    def adventure_id_param
      params[:id]
    end

    def load_index
      @adventures = Current.identity.adventures.standalone.ordered.includes(:scene_collections, :scene_plans, :challenges, :pregens, :publication)
    end

    # A campaign's copy takes its title and summary here; the rest of its
    # overview lives in the campaign's settings.
    def adventure_params
      fields = [ :title, :summary ]
      fields += [ :pitch, :setting, :party_never, :group_arc, :players_min, :players_max, :starting_level, :pregens_only,
        party_is: [], optional_rules: [], allowed_paths: [] ] if @adventure.standalone?
      params.expect(adventure: fields)
    end
end
