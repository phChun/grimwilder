# A GIF on a chat line (Klipy), in any kind but a handout, alongside words or
# instead of them. Setting `gif` to a KLIPY slug looks it up with KLIPY and
# copies in what KLIPY says (title, URLs exactly as given, size), so a line
# never changes and a hand-made request can't post one KLIPY didn't give.
# Refused when KLIPY doesn't have it, or when the GM has turned GIFs off here
# (campaigns.gifs). gif_id holds the slug.
module Message::Gif
  extend ActiveSupport::Concern

  included do
    validate :gif_allowed, on: :create, if: :gif?
  end

  def gif=(slug)
    return if slug.blank?

    found = Klipy.find(slug.to_s)
    @gif_missing = found.nil?
    self.gif_id = found&.slug || slug.to_s.first(100)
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
      elsif !Klipy.enabled? || !campaign&.gifs? then errors.add(:base, "GIFs are off at this table")
      elsif @gif_missing then errors.add(:base, "That GIF isn't available")
      end
    end
end
