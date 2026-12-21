module WhatsNewHelper
  # Whether this page opens What's new in the modal (the layout): for someone
  # signed in, with a finished profile and updates they haven't seen, on a
  # whole page (not a frame), when no other modal is opening there.
  def whats_new_popup?
    authenticated? && request.get? && !turbo_frame_request? && flash[:open_modal].blank? && controller_name != "whats_new" &&
      Current.identity.profile_complete? && Current.identity.unseen_whats_new.any?
  end
end
