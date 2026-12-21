# What's new, from config/whats_new.yml: the updates people see once in a
# popup (Identity::WhatsNew) and always at /whats_new, newest first. Read like
# Crucible: a plain class over YAML, reloaded each request outside production.
class WhatsNew
  # Someone who's never seen one gets at most this many.
  FIRST_LOOK = 2

  Highlight = Data.define(:title, :text, :link_text, :link_path)
  Entry = Data.define(:key, :date, :title, :highlights)

  class << self
    def all
      @all = nil unless Rails.env.production?
      @all ||= load
    end

    def latest
      all.first
    end

    # The entries newer than key, newest first: the latest few for nil, none
    # for the latest, and the latest few for a key no longer listed.
    def since(key)
      newer = key && all.index { it.key == key }
      newer ? all.first(newer) : all.first(FIRST_LOOK)
    end

    private
      def load
        YAML.load_file(Rails.root.join("config/whats_new.yml"), permitted_classes: [ Date ]).map do |entry|
          highlights = entry.fetch("highlights").map do |highlight|
            link = highlight["link"] || {}
            Highlight.new(title: highlight.fetch("title"), text: highlight.fetch("text"), link_text: link["text"], link_path: link["path"])
          end
          Entry.new(key: entry.fetch("key"), date: entry.fetch("date"), title: entry.fetch("title"), highlights:)
        end.freeze
      end
  end
end
