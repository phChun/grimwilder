# The bestiary: Grimwild's monsters (Monster) and the combat kit's roles and
# tiers (Monster::Role, Monster::Tier). Public, like the crucibles: no account
# needed to read them.
class MonstersController < ApplicationController
  def index
    @groups = Monster.grouped
    @roles = Monster::Role.all
  end

  def show
    @monster = Monster.find(params[:id])
    @role = @monster.role

    respond_to do |format|
      format.html
      # For the challenge and pool forms' From the bestiary (bestiary_picker_controller.js).
      format.json { render json: { key: @monster.key, name: @monster.name, role: @monster.role_key, traits: @monster.traits, moves: @monster.moves } }
    end
  end

  def roles
    @tiers = Monster::Tier.all
    @roles = Monster::Role.all
  end
end
