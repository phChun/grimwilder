# Make a shared adventure one of Grimwilder's own, in a modal from its library
# page: listed first, keyed by the slug given (PublishedAdventure#make_official!),
# credited to Grimwilder if an admin owns it, else still to its author (CC BY
# 4.0). The slug is for good, since links and the copies made from it keep it.
class Admin::PublishedAdventures::OfficialsController < Admin::BaseController
  before_action { @publication = PublishedAdventure.find(params[:published_adventure_id]) }

  def new
  end

  def create
    @publication.make_official!(params[:slug].to_s.strip)
    redirect_to library_adventure_path(@publication.key), notice: "#{@publication.title} is one of Grimwilder's own."
  rescue ActiveRecord::RecordInvalid => error
    flash.now[:alert] = error.record.errors.full_messages.to_sentence
    render :new, status: :unprocessable_entity
  end
end
