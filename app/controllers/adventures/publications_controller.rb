# Share in the library (Adventure::Publishing): send the adventure for review,
# agreeing to CC BY 4.0; withdraw what's waiting (changes_only), or take it
# out of the library altogether. Only its owner, for a standalone adventure.
class Adventures::PublicationsController < ApplicationController
  include AdventureScoped
  rate_limit to: 10, within: 1.hour, only: :create, with: -> { redirect_to adventure_path(params[:adventure_id], anchor: "sharing"), alert: "Too many tries. Try again in an hour." }

  before_action :require_own_adventure

  def create
    unless params[:licence] == "1"
      return redirect_to adventure_path(@adventure, anchor: "sharing"), alert: "Agree to share it under CC BY 4.0 first."
    end

    @adventure.publish!(by: Current.identity)
    redirect_to adventure_path(@adventure, anchor: "sharing"), notice: "Sent. An admin will look it over before it's in the library."
  rescue ArgumentError => error
    redirect_to adventure_path(@adventure, anchor: "sharing"), alert: error.message
  end

  def destroy
    publication = @adventure.publication || raise(ActiveRecord::RecordNotFound)
    if params[:changes_only] == "1" && publication.data
      publication.update!(pending_data: nil)
      redirect_to adventure_path(@adventure, anchor: "sharing"), notice: "Withdrawn. The library keeps the version it has."
    else
      publication.destroy!
      redirect_to adventure_path(@adventure, anchor: "sharing"), notice: "#{@adventure.title} isn't in the library any more. Copies people made stay theirs."
    end
  end

  private
    def require_own_adventure
      raise ActiveRecord::RecordNotFound unless @adventure.standalone? && @adventure.identity_id == Current.identity.id
    end
end
