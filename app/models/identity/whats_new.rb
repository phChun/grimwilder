# What's new (WhatsNew): each person sees an update once. New accounts start
# caught up, since there's nothing to announce to someone who's just arrived.
module Identity::WhatsNew
  extend ActiveSupport::Concern

  included do
    before_create { self.whats_new_seen ||= ::WhatsNew.latest&.key }
  end

  # The updates since the last one they saw, newest first; empty when caught up.
  def unseen_whats_new
    whats_new_seen == ::WhatsNew.latest&.key ? [] : ::WhatsNew.since(whats_new_seen)
  end

  def saw_whats_new!
    update_column(:whats_new_seen, ::WhatsNew.latest&.key) if unseen_whats_new.any?
  end
end
