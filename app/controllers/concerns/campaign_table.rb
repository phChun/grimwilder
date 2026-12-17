# Everything the GM table (campaigns#show) shows: who's at the table, pools,
# the table feed (log and chat), and the crucibles. Pool actions that fail validation
# show the table again, so they load it too.
module CampaignTable
  private
    def load_table
      @memberships = Current.campaign.memberships.includes(:identity).order(:role, :created_at)
      @characters = Current.campaign.characters.played.active.includes(:identity).ordered
      @up_for_grabs = Current.campaign.characters.up_for_grabs.ordered
      @my_characters = @characters.select { _1.owned_by?(Current.identity) }
      @pools = Current.campaign.pools.shared.visible_to(Current.membership).includes(:last_rolled_by).ordered
      @talent_pools = Current.campaign.pools.talent.includes(:last_rolled_by).ordered.group_by(&:character_id)
      @goal_pools = Current.campaign.expanded_downtime? ? Current.campaign.pools.where(goal: true).ordered.group_by(&:character_id) : {}
      @pool ||= Current.campaign.pools.new(starting_size: 4)
      @feed = TableFeed.new(Current.campaign, Current.membership)
      @crucible_groups = Crucible.grouped
      @session = Current.campaign.current_session
      @questions = Current.campaign.table_questions.recent.limit(TableQuestion::RECENT).includes(:identity, answers: { membership: :identity })
      @players = Current.campaign.memberships.player.includes(:identity).order(:created_at)
      # The plan's challenges for the whole adventure, for the GM to place.
      @ready_challenges = Current.membership&.gm? && Current.campaign.adventure ? Current.campaign.adventure.challenges.adventure_wide.unplaced.ordered.to_a : []
    end
end
