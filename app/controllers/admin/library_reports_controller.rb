# Dismiss a report: the adventure stays listed.
class Admin::LibraryReportsController < Admin::BaseController
  def destroy
    LibraryReport.find(params[:id]).dismiss!
    redirect_to admin_published_adventures_path, notice: "Report dismissed."
  end
end
