# What's new (WhatsNew, config/whats_new.yml): the key of the newest entry each
# person has seen, so the popup shows each update once. Nil: never seen one,
# so they get the latest few.
class AddWhatsNewSeenToIdentities < ActiveRecord::Migration[8.2]
  def change
    add_column :identities, :whats_new_seen, :string
  end
end
