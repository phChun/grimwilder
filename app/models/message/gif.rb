# A GIF on a chat line (Giphy), in any kind but a handout, alongside words or
# instead of them. Setting `gif` to a GIPHY id looks it up and copies in what
# GIPHY says (title, URLs, size), so the line still shows it however the
# search changes. Refused when GIPHY doesn't have it (or rates it above PG),
# or when the GM has turned GIFs off at this table (campaigns.gifs).
module Message::Gif
  extend ActiveSupport::Concern

  included do
    validate :gif_allowed, on: :create, if: :gif?
  end

  def gif=(id)
    return if id.blank?

    found = Giphy.find(id)
    @gif_missing = found.nil?
    self.gif_id = found&.id || id.to_s.first(64)
    return unless found

    self.gif_title, self.gif_url, self.gif_still_url = found.title, found.url, found.still_url
    self.gif_width, self.gif_height = found.width, found.height
  end

  def gif?
    gif_id.present?
  end

  private
    def gif_allowed
      if handout? then errors.add(:base, "A handout is an image already")
      elsif !Giphy.enabled? || !campaign&.gifs? then errors.add(:base, "GIFs are off at this table")
      elsif @gif_missing then errors.add(:base, "That GIF isn't available")
      end
    end
end
