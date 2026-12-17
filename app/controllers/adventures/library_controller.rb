# The library (/adventures/library): Grimwilder's own adventures, then those
# GMs shared (Adventure::Library), public, signed out too, with how often each
# has been run and copied. An adventure's page shows all of it in tabs, GM
# notes included; signed in, it can be run or copied, and a shared one reported.
#
# Admins see more on a shared one's page: the version waiting for review (or
# the listed one, version=listed) with Review, Take down, and a Reports tab;
# and they can open one that isn't listed (waiting, or taken down).
class Adventures::LibraryController < ApplicationController
  def index
    @official, @shared = Adventure::Library.official, Adventure::Library.shared
    @usage = Adventure::Library.usage((@official + @shared).map(&:key))
  end

  # In tabs, as the editor: the overview (the default), tab=characters, and
  # chapter=<n> (1 for the first) or chapter=none for the scenes in none; for
  # admins, tab=reports.
  def show
    @publication = PublishedAdventure.find_by_key(params[:key]) if Current.identity&.admin?
    @adventure = admin_view || Adventure::Library.find(params[:key])
    @usage = Adventure::Library.usage([ @adventure.key ]).fetch(@adventure.key)
    @reports = @publication ? @publication.reports.open.includes(:identity).order(:created_at).to_a : []
    @part = params[:tab] == "reports" && @publication ? :reports : @adventure.part_for(tab: params[:tab], chapter: params[:chapter])
  end

  private
    # The version waiting, unless version=listed asks for the listed one; or
    # the last listed version of one taken down.
    def admin_view
      return unless @publication

      @reviewing = @publication.waiting? && (params[:version] != "listed" || !@publication.listed?)
      @reviewing ? @publication.pending_blueprint : @publication.blueprint
    end
end
