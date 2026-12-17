# Loads the adventure named in the URL through what the signed-in identity may
# edit (Adventure.editable_by): their own, or a campaign's copy where they're
# a GM. Anyone else, players of that campaign included, gets a 404. For a
# campaign's copy, Current.campaign and Current.membership are set too, so
# the header shows the campaign's tabs, and an archived campaign's plan is
# read-only like the rest of it.
module AdventureScoped
  extend ActiveSupport::Concern

  included do
    require_authentication
    before_action :set_adventure
    before_action :refuse_when_campaign_archived, unless: -> { request.get? || request.head? }
  end

  private
    def set_adventure
      @adventure = Adventure.editable_by(Current.identity).find(adventure_id_param)
      if (campaign = @adventure.campaign)
        Current.membership = Current.identity.membership_in(campaign)
        Current.campaign = campaign
      end
    end

    def adventure_id_param
      params[:adventure_id]
    end

    def refuse_when_campaign_archived
      if @adventure.campaign&.archived?
        redirect_back_or_to adventure_path(@adventure), status: :see_other, alert: "#{@adventure.campaign.name} is archived. The GM can unarchive it to plan."
      end
    end
end
