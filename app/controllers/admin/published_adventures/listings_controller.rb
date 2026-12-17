# Take a listed adventure out of the library (after a report, say), in a modal
# from its library page, with a note the author sees; its open reports close.
# Sending it again and an approval bring it back.
class Admin::PublishedAdventures::ListingsController < Admin::BaseController
  before_action { @publication = PublishedAdventure.find(params[:published_adventure_id]) }

  def new
  end

  def destroy
    @publication.hide!(params[:note])
    redirect_to library_adventure_path(@publication.key), notice: "#{@publication.title} is out of the library."
  end
end
