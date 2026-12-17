# Reviewing what's waiting, in a modal from its library page: approve (it's listed,
# replacing the last version), with an optional comment for the author, or
# decline, which needs a comment (PublishedAdventure#review!).
class Admin::PublishedAdventures::ReviewsController < Admin::BaseController
  before_action { @publication = PublishedAdventure.find(params[:published_adventure_id]) }

  def new
  end

  def create
    @publication.review!(params[:decision], note: params[:note])
    notice = @publication.declined? ? "Declined. #{@publication.identity.display_name} sees your comment on the adventure." : "#{@publication.title} is in the library."
    redirect_to (@publication.listed? ? library_adventure_path(@publication.key) : admin_published_adventures_path), notice: notice
  rescue ArgumentError => error
    flash.now[:alert] = error.message
    render :new, status: :unprocessable_entity
  end
end
