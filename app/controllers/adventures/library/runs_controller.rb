# Run it: a new campaign from a library adventure (Adventure::Official#run!).
# Over the plan's limit on campaigns run, nothing is made and the page says why.
class Adventures::Library::RunsController < ApplicationController
  require_authentication

  def create
    adventure = Adventure::Official.find(params[:library_adventure_key])
    campaign = adventure.run!(gm: Current.identity)
    redirect_to campaign_path(campaign), notice: "#{adventure.title} is ready. Share the join link with your players."
  rescue ActiveRecord::RecordInvalid, ArgumentError => error
    redirect_to library_adventure_path(adventure), alert: error.message.delete_prefix("Validation failed: ")
  end
end
