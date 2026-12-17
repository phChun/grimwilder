# The library (/adventures/library): Grimwilder's own adventures
# (Adventure::Official), public, signed out too. An adventure's page shows all
# of it, GM notes included; signed in, it can be run or copied.
class Adventures::LibraryController < ApplicationController
  def index
    @adventures = Adventure::Official.all
  end

  def show
    @adventure = Adventure::Official.find(params[:key])
  end
end
