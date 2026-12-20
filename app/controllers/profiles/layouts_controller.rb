# The profile's Layout setting: classic or compact on laptop-sized and wider
# screens. Saved alone, so it never needs the name form to be valid.
class Profiles::LayoutsController < ApplicationController
  require_authentication

  def update
    Current.identity.update!(params.expect(identity: [ :layout ]))
    redirect_to profile_path, notice: "Layout saved."
  end
end
