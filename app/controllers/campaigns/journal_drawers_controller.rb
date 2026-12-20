# The Compact layout's journal drawer, from the chat bar's Journal (a player)
# or Journals (the GM): the journals this member may read, their pages folded
# to read, each with a way into the whole journal. Loaded into its frame when
# the drawer first opens. A GM of a campaign has no journal of their own.
class Campaigns::JournalDrawersController < ApplicationController
  include CampaignScoped

  def show
    @journals =
      if gm?
        Current.campaign.memberships.player.includes(:identity).order(:created_at).map(&:journal)
      else
        [ Current.membership.journal ]
      end
  end
end
