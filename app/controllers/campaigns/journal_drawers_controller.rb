# The Compact layout's journal drawer, from the chat bar's Journal or
# Journals: on a sheet (character_id), that character's journal only, for
# its player or the GM, a GM playing their own included; elsewhere the GM's
# every journal and a player's own. Each has its pages folded to read and a
# way into the whole journal. Loaded into its frame each time the drawer opens.
class Campaigns::JournalDrawersController < ApplicationController
  include CampaignScoped

  def show
    characters = Current.campaign.characters.played.includes(:identity).ordered
    @journals =
      if params[:character_id].present?
        [ characters.find(params[:character_id]).journal ]
      elsif gm?
        characters.filter_map(&:journal)
      else
        characters.where(identity: Current.identity).filter_map(&:journal)
      end
    @journals = @journals.compact.select { _1.readable_by?(Current.membership) }
  end
end
