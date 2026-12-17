# The GM makes a move (Campaign::GmMoves), from the scene bar's GM move or a
# suggested move in the scene notes (new with move= and note=): logged, and
# Build Up, Clue In and Resolve change spark and suspense. GM only.
class Campaigns::GmMovesController < ApplicationController
  include CampaignScoped
  before_action :refuse_when_on_hold

  before_action :require_gm

  def new
  end

  def create
    roll = Current.campaign.make_gm_move!(params[:move].to_s, by: Current.identity, note: params[:note], gm_only: params[:gm_only] == "1")
    back_to_table(anchor: "roll-log", notice: "#{roll.name}.")
  rescue ArgumentError, ActiveRecord::RecordInvalid => error
    flash.now[:alert] = error.message
    render :new, status: :unprocessable_entity
  end
end
