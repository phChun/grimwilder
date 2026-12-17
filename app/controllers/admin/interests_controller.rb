# Everyone who asked to try Grimwilder (/interest), newest first, searchable
# by email or note and filtered by how they'd play (?role=: gm, player, both,
# or none for those who didn't say), split into those waiting for an account
# and those who have one, 50 a page each. An admin
# makes an account from a row (Admin::Interests::AccountsController) or
# removes it.
class Admin::InterestsController < Admin::BaseController
  # Two lists, each paged on its own (?page= and ?converted_page=): those
  # still waiting for an account, then those who have one.
  def index
    interests = filter_by_role(search(Interest.order(created_at: :desc), "email_address", "note"))
    @waiting_pagy, waiting = pagy(:offset, interests.waiting, limit: PER_PAGE)
    @converted_pagy, converted = pagy(:offset, interests.converted, limit: PER_PAGE, page_key: "converted_page")
    @waiting, @converted = waiting.to_a, converted.to_a
    @accounts = Identity.where(email_address: (@waiting + @converted).map(&:email_address)).index_by(&:email_address)
  end

  def destroy
    interest = Interest.find(params[:id])
    interest.destroy!
    redirect_to admin_interests_path, notice: "#{interest.email_address} removed from the list."
  end

  private
    def filter_by_role(scope)
      case params[:role]
      when *Interest::ROLES.keys then scope.where(role: params[:role])
      when "none" then scope.where(role: nil)
      else scope
      end
    end
end
