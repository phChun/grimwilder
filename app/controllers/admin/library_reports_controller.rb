# Dismiss a report, from the library page's Reports tab: the adventure stays listed.
class Admin::LibraryReportsController < Admin::BaseController
  def destroy
    report = LibraryReport.find(params[:id])
    report.dismiss!
    redirect_to library_adventure_path(report.published_adventure.key, tab: "reports"), notice: "Report dismissed."
  end
end
