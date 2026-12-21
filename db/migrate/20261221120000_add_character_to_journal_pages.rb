# Journals become one per character at a table (Journal), instead of one per
# player's seat. Each page gets its character: the player's character at that
# campaign, the first one in play if they have several. Pages of a seat with
# no character yet keep none, and go to the first character seated there
# (Character::Journaling#start_journal!).
class AddCharacterToJournalPages < ActiveRecord::Migration[8.2]
  def up
    add_reference :journal_pages, :character, foreign_key: { on_delete: :cascade }

    execute <<~SQL
      UPDATE journal_pages
      SET character_id = (
        SELECT characters.id FROM characters
        JOIN memberships ON memberships.id = journal_pages.membership_id
        WHERE characters.campaign_id = memberships.campaign_id
          AND characters.identity_id = memberships.identity_id
        ORDER BY (characters.archived_at IS NOT NULL), (characters.status != 'active'), characters.id
        LIMIT 1
      )
    SQL
  end

  def down
    remove_reference :journal_pages, :character, foreign_key: true
  end
end
