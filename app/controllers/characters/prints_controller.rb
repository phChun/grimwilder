# The character on paper: a landscape letter page laid out like the book's path
# sheets, filled in as the character stands now (spark, marks, harm, XP, talent
# uses), in its own plain layout. Anyone who can read the sheet can print it.
class Characters::PrintsController < ApplicationController
  require_authentication

  def show
    @character = Character.visible_to(Current.identity).find(params[:character_id])
    render layout: "print"
  end
end
