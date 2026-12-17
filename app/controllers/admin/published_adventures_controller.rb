# Admin › Library: the shared adventures that need a look, a version waiting
# for review or open reports, oldest first. Each is looked at on its library
# page, which gives admins Review, Take down and a Reports tab.
class Admin::PublishedAdventuresController < Admin::BaseController
  def index
    @publications = PublishedAdventure.needing_a_look.includes(:identity, :reports).order(Arel.sql("COALESCE(submitted_at, published_adventures.created_at)"))
  end
end
