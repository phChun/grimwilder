# What's new (WhatsNew): public, like the play tools. In the modal, the layout
# opens it once for someone signed in with updates they haven't seen (helper
# whats_new_popup?), showing just those; on its own, every update. Either way,
# seeing it marks them caught up (Identity::WhatsNew).
class WhatsNewController < ApplicationController
  def show
    @popup = turbo_frame_request? && Current.identity
    @entries = @popup ? Current.identity.unseen_whats_new.presence || [ WhatsNew.latest ] : WhatsNew.all
    Current.identity&.saw_whats_new!
  end
end
