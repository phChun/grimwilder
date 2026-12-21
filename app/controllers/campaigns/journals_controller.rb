# Characters' journals (Journal), one per character at the table, by
# character id. The GM's list of them (index; a player goes to their own),
# one to read and add to (show: its player's, or a GM's, who sees their own
# pages and the player's while it's shared; anyone else gets a 404), and the
# player's switch for letting the GM read their journals here (update).
class Campaigns::JournalsController < ApplicationController
  include CampaignScoped

  before_action :set_journal, only: %i[ show update ]

  def index
    if gm?
      @journals = Current.campaign.characters.played.includes(:identity).ordered.filter_map(&:journal)
    elsif (character = own_characters.first)
      redirect_to campaign_journal_path(Current.campaign, character)
    else
      redirect_to campaign_path(Current.campaign), notice: "Your journal starts with your character."
    end
  end

  # sort=: one of Journal::SORTS.
  def show
    @sort = params[:sort].presence_in(Journal::SORTS.keys) || Journal::SORTS.keys.first
    @pages = @journal.pages_for(Current.membership, sort: @sort)
  end

  def update
    return head(:forbidden) unless @journal.own?(Current.membership)

    shared = params.expect(membership: [ :journal_shared ])[:journal_shared] == "1"
    Current.membership.update!(journal_shared: shared)
    redirect_to campaign_journal_path(Current.campaign, @journal.character),
      notice: shared ? "The GM can read your journals here." : "Your journals here are just for you now."
  end

  private
    def set_journal
      @journal = Current.campaign.characters.find(params[:id]).journal
      raise ActiveRecord::RecordNotFound unless @journal&.readable_by?(Current.membership)
    end

    def own_characters
      Current.campaign.characters.played.where(identity: Current.identity).ordered
    end
end
