# Admin › Library: shared adventures waiting for review (oldest first), open
# reports on listed ones, and everything listed; a waiting one's page previews
# it as the library would show it, to approve or decline.
class Admin::PublishedAdventuresController < Admin::BaseController
  def index
    @waiting = PublishedAdventure.waiting.includes(:identity).order(:submitted_at)
    @reports = LibraryReport.open.includes(:identity, published_adventure: :identity).order(:created_at)
    @listed = PublishedAdventure.listed.includes(:identity).newest_first
  end

  def show
    @publication = PublishedAdventure.find(params[:id])
    @blueprint = @publication.pending_blueprint || @publication.blueprint || raise(ActiveRecord::RecordNotFound)
  end
end
