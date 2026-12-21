# The chat's GIF picker asks here (gif_picker_controller.js): KLIPY's trending
# GIFs, or a search, as JSON, through Klipy with our server key. For anyone at
# the table while GIFs are on there; picking one sends its slug with the
# message (Message::Gif).
class Campaigns::GifsController < ApplicationController
  include CampaignScoped

  rate_limit to: 40, within: 1.minute, by: -> { Current.identity.id }, with: -> { render json: { gifs: [], error: "Slow down a moment." }, status: :too_many_requests }

  def index
    return head :not_found unless Klipy.enabled? && Current.campaign.gifs?

    render json: { gifs: Klipy.search(params[:q], Current.identity).map(&:to_preview) }
  end
end
