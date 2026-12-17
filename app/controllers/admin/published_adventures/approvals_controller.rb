# Approve what's waiting (it's listed, replacing the last version), or
# decline it with a note the author sees.
class Admin::PublishedAdventures::ApprovalsController < Admin::BaseController
  before_action { @publication = PublishedAdventure.find(params[:published_adventure_id]) }

  def create
    @publication.approve!
    redirect_to admin_published_adventures_path, notice: "#{@publication.title} is in the library."
  rescue ArgumentError => error
    redirect_to admin_published_adventures_path, alert: error.message
  end

  def destroy
    @publication.decline!(params[:note])
    redirect_to admin_published_adventures_path, notice: "Declined. #{@publication.identity.display_name} sees your note on the adventure."
  end
end
