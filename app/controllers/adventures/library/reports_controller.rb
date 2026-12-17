# Report a shared library adventure to the admins (LibraryReport). Only
# shared ones, by anyone signed in but their author; a few an hour.
class Adventures::Library::ReportsController < ApplicationController
  require_authentication
  rate_limit to: 5, within: 1.hour, only: :create, with: -> { redirect_to library_adventure_path(params[:library_adventure_key]), alert: "Too many reports. Try again in an hour." }

  def create
    publication = PublishedAdventure.find_listed_by_key(params[:library_adventure_key]) || raise(ActiveRecord::RecordNotFound)
    raise ActiveRecord::RecordNotFound if publication.identity_id == Current.identity.id

    publication.reports.create!(identity: Current.identity, reason: params[:reason])
    redirect_to library_adventure_path(publication.key), notice: "Thanks. An admin will look at it."
  end
end
