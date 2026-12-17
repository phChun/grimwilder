# Take a listed adventure out of the library (after a report, say), with a
# note the author sees; its open reports close. Sending it again and an
# approval bring it back.
class Admin::PublishedAdventures::ListingsController < Admin::BaseController
  def destroy
    publication = PublishedAdventure.find(params[:published_adventure_id])
    publication.hide!(params[:note])
    redirect_to admin_published_adventures_path, notice: "#{publication.title} is out of the library."
  end
end
