# Copy: a new adventure of your own from one you can edit, to change apart
# from the original (Adventure::Copying).
class Adventures::CopiesController < ApplicationController
  include AdventureScoped

  def create
    copy = @adventure.copy!(to: Current.identity)
    copy.update!(title: "#{copy.title.first(Adventure::TITLE_LIMIT - 7)} (copy)") if @adventure.identity_id == Current.identity.id && @adventure.standalone?
    redirect_to copy, notice: "Copied. This one's yours to change; the original stays as it was."
  end
end
