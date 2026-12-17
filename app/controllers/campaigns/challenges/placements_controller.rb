# Place: a challenge from the campaign's plan becomes a pool on the GM table
# (Challenge#place!), once. GM only.
class Campaigns::Challenges::PlacementsController < ApplicationController
  include CampaignScoped
  before_action :refuse_when_on_hold

  before_action :require_gm

  def create
    challenge = Current.campaign.adventure&.challenges&.find(params[:challenge_id]) or raise ActiveRecord::RecordNotFound
    pool = challenge.place!
    back_to_table(anchor: helpers.dom_id(pool), notice: "#{pool.name} is on the table.")
  rescue ArgumentError, ActiveRecord::RecordInvalid => error
    back_to_table(anchor: "pools", alert: error.message)
  end
end
