# The GM table's Plan: the campaign's own adventure in the editor, made the
# first time it's opened (Campaign#adventure!). GM only.
class Campaigns::PlansController < ApplicationController
  include CampaignScoped

  before_action :require_gm

  def show
    redirect_to adventure_path(Current.campaign.adventure!)
  end
end
