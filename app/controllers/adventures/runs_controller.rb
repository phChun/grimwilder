# Run it: a new campaign with this adventure as its prep (Adventure::Running).
# Over the plan's limit on campaigns run, nothing is made and the editor says why.
class Adventures::RunsController < ApplicationController
  include AdventureScoped

  def create
    campaign = @adventure.run!(gm: Current.identity)
    redirect_to campaign_path(campaign), notice: "#{@adventure.title} is ready. Share the join link with your players."
  rescue ActiveRecord::RecordInvalid, ArgumentError => error
    redirect_to adventure_path(@adventure), alert: error.message.delete_prefix("Validation failed: ")
  end
end
