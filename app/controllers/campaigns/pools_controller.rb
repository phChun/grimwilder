# A campaign's pools. They're run from the campaign page (the GM table), so
# the old pools page sends people there. Every member sees and rolls the
# visible ones; the GM creates, renames, hides and deletes them, and writes
# up their challenge details.
class Campaigns::PoolsController < ApplicationController
  include CampaignScoped
  before_action :refuse_when_on_hold

  before_action :require_gm, except: :index
  before_action :set_pool, only: %i[ update destroy ]

  # A pool's challenge details (ChallengeDetails).
  CHALLENGE = [ :fail_state, traits: [], moves: [] ].freeze

  def index
    back_to_table(anchor: "pools")
  end

  # In the modal, for the kind picked from the GM table's New pool menu.
  def new
    @pool = Current.campaign.pools.new(kind: Pool::KINDS.key?(params[:kind]) ? params[:kind] : "task", starting_size: 4)
  end

  def create
    @pool = Current.campaign.pools.new(pool_params)

    if @pool.save
      back_to_table(anchor: helpers.dom_id(@pool))
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    @pool.update!(params.expect(pool: [ :name, :hidden, *CHALLENGE ]))
    back_to_table(anchor: helpers.dom_id(@pool))
  end

  def destroy
    @pool.destroy
    back_to_table(anchor: "pools", notice: "#{@pool.name} removed.")
  end

  private
    def set_pool
      @pool = Current.campaign.pools.find(params[:id])
    end

    def pool_params
      params.expect(pool: [ :name, :kind, :starting_size, :phases_text, :hidden, :tick, :monster_key, :role_key, *CHALLENGE ])
    end
end
