# Copy to my adventures: a library adventure becomes one of yours to edit
# (Adventure::Blueprint#copy!).
class Adventures::Library::CopiesController < ApplicationController
  require_authentication

  def create
    adventure = Adventure::Library.find(params[:library_adventure_key]).copy!(to: Current.identity)
    redirect_to adventure, notice: "#{adventure.title} is in your adventures. Change anything; the library's stays as it is."
  end
end
