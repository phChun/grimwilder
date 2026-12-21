# GIFs for the table chat, from KLIPY (docs.klipy.com). Tenor's API closed on
# 2026-06-30, and GIPHY charges past 100 searches an hour. KLIPY's integration
# requirements have the browser ask it directly (gif_picker_controller.js),
# with its app key in the page, and keep media where KLIPY serves it, URLs
# untouched; our server never calls KLIPY. Its required attribution is the
# picker's "Search KLIPY" placeholder.
#
# What reaches KLIPY from a browser: the search words, the person's IP, and a
# customer_id, a stable token KLIPY can't tie to anyone (customer_id). The
# content filter asks for results rated G and PG (KLIPY follows Tenor's
# levels; the Partner Panel can block more). A line's GIF arrives from the
# browser, so Message::Gif only takes one whose media is on KLIPY's servers.
#
# Off unless KLIPY_APP_KEY is set (config.x.klipy_app_key): then the composer
# has no GIF button and a GIF is refused.
module Klipy
  API = "https://api.klipy.com/api/v1".freeze
  CONTENT_FILTER = "medium".freeze
  PER_PAGE = 24
  MEDIA = %r{\Ahttps://static\d*\.klipy\.com/[^\s"'<>]+\z}
  SLUG = /\A[a-z0-9][a-z0-9-]{0,99}\z/i

  class << self
    def enabled?
      app_key.present?
    end

    def app_key
      Rails.configuration.x.klipy_app_key
    end

    # Stable for a person, meaningless to KLIPY: never their id or email.
    def customer_id(identity)
      OpenSSL::HMAC.hexdigest("SHA256", Rails.application.key_generator.generate_key("klipy customer"), identity.id.to_s).first(32)
    end
  end
end
