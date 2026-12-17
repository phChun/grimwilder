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
      redirect_to @adventure, notice: "#{@adventure.title} is ready to plan. Add scenes, or paste an outline."
    else
      load_index
      render :index, status: :unprocessable_entity
    end
  end

  # Tabs: the overview (the default, with sharing), tab=characters (the
  # pre-gens; not a campaign's copy), group=<id> for each group's scenes (or
  # group=none for those in none), and tab=groups, Chapters: the order of
  # the groups and their scenes, and the whole adventure's challenges.
  def show
    @sections = @adventure.outline_sections
    @groups = @sections.filter_map(&:first)
    @loose = @sections.first.last
    @numbers = @adventure.linear? ? @sections.flat_map(&:last).each.with_index(1).to_h : {}
    @challenges = @adventure.challenges.ordered.group_by(&:scene_plan_id)
    @pregens = @adventure.pregens.ordered.to_a
    @tab, @group = show_tab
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

    def show_tab
      return [ "overview", nil ] if @adventure.errors.any?
      return [ "characters", nil ] if params[:tab] == "characters" && @adventure.standalone?
      return [ "groups", nil ] if params[:tab] == "groups"
      return [ "scenes", nil ] if params[:group] == "none" || (params[:group].present? && @groups.empty?)
      return [ "scenes", @groups.find { _1.id.to_s == params[:group] } || @groups.first ] if params[:group].present?

      [ "overview", nil ]
    end

    def load_index
      @adventures = Current.identity.adventures.standalone.ordered.includes(:scene_collections, :scene_plans, :challenges, :pregens, :publication)
    end

    # A campaign's copy takes its title, summary and flow here; the rest of its
    # overview lives in the campaign's settings.
    def adventure_params
      fields = [ :title, :summary, :flow ]
      fields += [ :pitch, :setting, :party_never, :group_arc, :players_min, :players_max, :starting_level, :pregens_only,
        party_is: [], optional_rules: [], allowed_paths: [] ] if @adventure.standalone?
      params.expect(adventure: fields)
    end
end
