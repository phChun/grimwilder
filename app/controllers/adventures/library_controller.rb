# The library (/adventures/library): Grimwilder's own adventures, then those
# GMs shared (Adventure::Library), public, signed out too, with how often each
# has been run and copied. An adventure's page shows all of it, GM notes
# included; signed in, it can be run or copied, and a shared one reported.
class Adventures::LibraryController < ApplicationController
  def index
    @official, @shared = Adventure::Official.all, Adventure::Library.shared
    @usage = Adventure::Library.usage((@official + @shared).map(&:key))
  end

  def show
    @adventure = Adventure::Library.find(params[:key])
    @usage = Adventure::Library.usage([ @adventure.key ]).fetch(@adventure.key)
  end
end
