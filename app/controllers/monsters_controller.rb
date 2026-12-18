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
  end

  def roles
    @tiers = Monster::Tier.all
    @roles = Monster::Role.all
  end
end
