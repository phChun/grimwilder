# The quick outline: the whole plan as lines of text, for GMs who prep
# elsewhere and only want the shape at the table. A line starting "# " is a
# session; any other line is a scene, in the session above it (or unsorted,
# before any). List markers ("- ", "* ", "1. ") are dropped. Saving adds the
# sessions and scenes not already there, matched by title, and never deletes
# or moves anything.
module Adventure::Outline
  extend ActiveSupport::Concern

  OUTLINE_LINE_LIMIT = 300
  SESSION_MARK = /\A#+\s*/
  LIST_MARK = /\A(?:[-*•]|\d+[.)])\s+/

  # The plan as an outline: unsorted scenes first, then each session and
  # the scenes still to play in it.
  def outline
    lines = unsorted_scenes.map(&:title)
    scene_collections.ordered.includes(:scene_plans).each do |collection|
      lines << "" if lines.any?
      lines << "# #{collection.title}"
      lines.concat(collection.scenes_to_play.map(&:title))
    end
    lines.join("\n")
  end

  # Adds what's new in the text. Returns [sessions added, scenes added].
  def apply_outline!(text)
    added = [ 0, 0 ]
    transaction do
      sessions = scene_collections.to_a
      titles = scene_plans.pluck(:title).map(&:downcase).to_set
      session = nil
      text.to_s.lines.first(OUTLINE_LINE_LIMIT).each do |line|
        line = line.strip
        next if line.empty?

        if line.match?(SESSION_MARK)
          title = line.sub(SESSION_MARK, "").squish.first(Adventure::TITLE_LIMIT)
          next session = nil if title.empty?

          session = sessions.find { _1.title.casecmp?(title) } || scene_collections.create!(title: title).tap { sessions << _1; added[0] += 1 }
        else
          title = line.sub(LIST_MARK, "").squish.first(Adventure::TITLE_LIMIT)
          next if title.empty? || titles.include?(title.downcase)

          scene_plans.create!(title: title, scene_collection: session)
          titles << title.downcase
          added[1] += 1
        end
      end
    end
    added
  end
end
