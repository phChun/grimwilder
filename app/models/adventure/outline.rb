# The quick outline: the whole plan as lines of text, for GMs who prep
# elsewhere and only want the shape at the table. A line starting "# " is a
# heading (a chapter, or a group: SceneCollection); any other line is a scene,
# under the heading above it (or none, before any). List markers ("- ", "* ",
# "1. ") are dropped. Saving adds the headings and scenes not already there,
# matched by title, and never deletes or moves anything.
module Adventure::Outline
  extend ActiveSupport::Concern

  OUTLINE_LINE_LIMIT = 300
  HEADING_MARK = /\A#+\s*/
  LIST_MARK = /\A(?:[-*•]|\d+[.)])\s+/

  # The plan as an outline: the scenes under no heading first, then each
  # heading and the scenes still to play under it.
  def outline
    lines = unsorted_scenes.map(&:title)
    scene_collections.ordered.includes(:scene_plans).each do |collection|
      lines << "" if lines.any?
      lines << "# #{collection.title}"
      lines.concat(collection.scenes_to_play.map(&:title))
    end
    lines.join("\n")
  end

  # Adds what's new in the text. Returns [headings added, scenes added].
  def apply_outline!(text)
    added = [ 0, 0 ]
    transaction do
      groups = scene_collections.to_a
      titles = scene_plans.pluck(:title).map(&:downcase).to_set
      group = nil
      text.to_s.lines.first(OUTLINE_LINE_LIMIT).each do |line|
        line = line.strip
        next if line.empty?

        if line.match?(HEADING_MARK)
          title = line.sub(HEADING_MARK, "").squish.first(Adventure::TITLE_LIMIT)
          next group = nil if title.empty?

          group = groups.find { _1.title.casecmp?(title) } || scene_collections.create!(title: title).tap { groups << _1; added[0] += 1 }
        else
          title = line.sub(LIST_MARK, "").squish.first(Adventure::TITLE_LIMIT)
          next if title.empty? || titles.include?(title.downcase)

          scene_plans.create!(title: title, scene_collection: group)
          titles << title.downcase
          added[1] += 1
        end
      end
    end
    added
  end
end
