# Naming a talent's pools (Character::PoolNames): a cleric's rites. The owner
# and the campaign's GM can, like re-skins.
class Characters::TalentPoolNamesController < ApplicationController
  require_authentication

  before_action :set_character

  # The form, in the modal from the talent card's ⋯.
  def edit
    @talent = @character.talent_entry(params[:talent_id])
    @uses = @talent.uses.select(&:nameable?)
    raise ActiveRecord::RecordNotFound, "#{@talent.name} has no pools to name" if @uses.empty?
  end

  def update
    keys = @character.talent_entry(params[:talent_id]).uses.select(&:nameable?).map(&:key)
    @character.name_talent_pools!(params[:talent_id], params.fetch(:names, {}).permit(*keys).to_h)
    @character.broadcast_refresh_later
    @character.campaign&.broadcast_table_refresh
    redirect_to character_path(@character, anchor: "talent-#{params[:talent_id]}")
  end

  private
    def set_character
      @character = Character.visible_to(Current.identity).find(params[:character_id])
      head :forbidden unless @character.tended_by?(Current.identity)
    end
end
