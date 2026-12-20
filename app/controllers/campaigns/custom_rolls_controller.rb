# A custom roll (Roll.custom!): the chat bar's dice, for anyone at the table.
# Any 1–6d against up to 4t, read like a story roll and logged as one, kept
# to the roller and the GM if asked. It lands in the log and as the roller's
# roll toast.
class Campaigns::CustomRollsController < ApplicationController
  include CampaignScoped
  before_action :refuse_when_on_hold

  def new
  end

  def create
    Roll.custom!(campaign: Current.campaign, by: Current.identity, dice: params[:dice].to_i, thorns: params[:thorns].to_i,
      question: params[:question], gm_only: params[:gm_only] == "1")
    back_to_table(anchor: "roll-log")
  rescue ArgumentError, ActiveRecord::RecordInvalid => error
    flash.now[:alert] = error.message
    render :new, status: :unprocessable_entity
  end
end
