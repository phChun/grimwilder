# A GIF on a chat line (Klipy), in any kind but a handout, alongside words or
# instead of them. Setting `gif` to a KLIPY slug keeps it; validating the line
# looks it up with KLIPY and copies in what KLIPY says (title, URLs exactly as
# given, size), so a line never changes and a hand-made request can't post one
# KLIPY didn't give. Refused when KLIPY doesn't have it, or when the GM has
# turned GIFs off here (campaigns.gifs). gif_id holds the slug.
module Message::Gif
  extend ActiveSupport::Concern

  included do
    validate :gif_allowed, on: :create, if: :gif?
  end

  # Kept until validation, when the campaign is known: a table with GIFs
  # off never asks KLIPY.
  def gif=(slug)
    self.gif_id = slug.to_s.first(100).presence
  end

  def gif?
    gif_id.present?
  end

  private
    def gif_allowed
      if handout? then errors.add(:base, "A handout is an image already")
      elsif !Klipy.enabled? || !campaign&.gifs? then errors.add(:base, "GIFs are off at this table")
      elsif (found = Klipy.find(gif_id))
        self.gif_id, self.gif_title, self.gif_url, self.gif_still_url = found.slug, found.title, found.url, found.still_url
        self.gif_width, self.gif_height = found.width, found.height
      else errors.add(:base, "That GIF isn't available")
      end
    end
end
