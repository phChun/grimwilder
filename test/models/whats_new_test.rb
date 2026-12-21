require "test_helper"

class WhatsNewTest < ActiveSupport::TestCase
  test "every entry: a lasting unique key, newest first, highlights with titles and text, links on the site" do
    entries = WhatsNew.all
    assert entries.any?
    assert_equal entries.map(&:key).uniq, entries.map(&:key)
    assert_equal entries.map(&:date).sort.reverse, entries.map(&:date), "newest first"
    entries.each do |entry|
      assert_predicate entry.title, :present?
      assert entry.highlights.any?, entry.key
      entry.highlights.each do |highlight|
        assert_predicate highlight.title, :present?
        assert_predicate highlight.text, :present?
        assert_match %r{\A/(?!/)}, highlight.link_path, "#{entry.key}: links stay on the site" if highlight.link_path
      end
    end
  end

  test "since: nothing for the latest, the latest few for nil or a key no longer listed" do
    assert_empty WhatsNew.since(WhatsNew.latest.key)
    assert_equal WhatsNew.all.first(WhatsNew::FIRST_LOOK), WhatsNew.since(nil)
    assert_equal WhatsNew.all.first(WhatsNew::FIRST_LOOK), WhatsNew.since("gone")
  end

  test "a new account starts caught up; an old one sees the latest until it's seen them" do
    assert_empty Identity.create!(email_address: "new@example.com").unseen_whats_new

    pip = identities(:pip)
    pip.update_column(:whats_new_seen, nil)
    assert_includes pip.unseen_whats_new, WhatsNew.latest
    pip.saw_whats_new!
    assert_equal WhatsNew.latest.key, pip.reload.whats_new_seen
    assert_empty pip.unseen_whats_new
  end
end
