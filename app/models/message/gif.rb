# A GIF on a chat line (Klipy), in any kind but a handout, alongside words or
# instead of them. The browser picked it from KLIPY and sends what KLIPY gave
# (slug, title, the URLs and size), kept as given so the line never changes:
# KLIPY asks that its URLs aren't altered. Refused unless its media is on
# KLIPY's servers, or when the GM has turned GIFs off here (campaigns.gifs).
# gif_id holds KLIPY's slug.
module Message::Gif
  extend ActiveSupport::Concern

  included do
    validate :gif_allowed, on: :create, if: :gif?
  end

  def gif=(attributes)
    attributes = attributes.respond_to?(:to_unsafe_h) ? attributes.to_unsafe_h : attributes.to_h
    attributes = attributes.stringify_keys.slice(*%w[ slug title url still_url width height ])
    return if attributes["slug"].blank?

    self.gif_id = attributes["slug"].to_s.first(100)
    self.gif_title = attributes["title"].to_s.squish.first(100).presence || "A GIF"
    self.gif_url, self.gif_still_url = attributes["url"].to_s.first(1000), attributes["still_url"].to_s.first(1000).presence
    self.gif_width, self.gif_height = attributes["width"].to_i.clamp(1, 1000), attributes["height"].to_i.clamp(1, 1000)
  end

  def gif?
    gif_id.present?
  end

  private
    def gif_allowed
      if handout? then errors.add(:base, "A handout is an image already")
      elsif !Klipy.enabled? || !campaign&.gifs? then errors.add(:base, "GIFs are off at this table")
      elsif !Klipy::SLUG.match?(gif_id) || !Klipy::MEDIA.match?(gif_url.to_s) || (gif_still_url && !Klipy::MEDIA.match?(gif_still_url))
        errors.add(:base, "That GIF isn't from KLIPY")
      end
    end
end
