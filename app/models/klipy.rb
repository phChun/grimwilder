require "net/http"

# GIFs for the table chat, from KLIPY (docs.klipy.com). Tenor's API closed on
# 2026-06-30, and GIPHY charges past 100 searches an hour. We use a server key,
# so our server does the asking (Campaigns::GifsController) and the key stays
# here: KLIPY hears the words and a customer token it can't tie to anyone
# (customer_id), never who searched or from where. Results are rated G and PG
# (content_filter; the Partner Panel's filters and blocks apply too), shown as
# KLIPY gives them, in its order and uncached. A GIF is looked up again when
# it's sent (find), so a hand-made request can't post one KLIPY didn't give.
# Media load from KLIPY's own URLs, kept exactly as given. The required
# attribution is the picker's "Search KLIPY" placeholder.
#
# Off unless KLIPY_APP_KEY is set (config.x.klipy_app_key): then the composer
# has no GIF button, the search answers 404 and a GIF is refused. Tests set
# `Klipy.client` to a lambda taking (method, path, params) and returning
# KLIPY's JSON as a Hash.
module Klipy
  API = "https://api.klipy.com/api/v1".freeze
  CONTENT_FILTER = "medium".freeze
  PER_PAGE = 24
  MEDIA = %r{\Ahttps://static\d*\.klipy\.com/[^\s"'<>]+\z}
  SLUG = /\A[a-z0-9][a-z0-9-]{0,99}\z/i

  Gif = Data.define(:slug, :title, :url, :still_url, :width, :height, :preview_url) do
    def to_preview
      { slug:, title:, preview: preview_url, width:, height: }
    end
  end

  class << self
    attr_writer :client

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

    # What's trending for no words, else a search, as KLIPY orders them.
    def search(query, identity)
      query = query.to_s.squish.first(50)
      params = { page: 1, per_page: PER_PAGE, customer_id: customer_id(identity), content_filter: CONTENT_FILTER }
      body = query.empty? ? get("gifs/trending", params) : get("gifs/search", params.merge(q: query))
      items(body).filter_map { gif_from(it) }
    end

    # One GIF by its slug, as KLIPY has it now; nil if it doesn't. Search
    # gives slugs with a suffix ("cat-no-20--kfb5aEOc2") that the Items API
    # answers without ("cat-no-20"): either matches. The slug asked for is
    # kept, since it's the one KLIPY's share trigger knows.
    def find(slug)
      return unless SLUG.match?(slug.to_s)

      body = get("gifs/items", slugs: slug.to_s)
      slug = slug.to_s
      items(body).filter_map { gif_from(it) }.find { it.slug == slug || slug.start_with?("#{it.slug}--") }&.with(slug:).tap do
        Rails.logger.warn("Klipy: no usable #{slug} in #{body.to_json.first(600)}") unless it
      end
    end

    # KLIPY's share trigger, which its docs ask for: which GIF, the search
    # that found it ("" for trending), and the customer token.
    def shared(slug, identity, query: "")
      return unless enabled? && SLUG.match?(slug.to_s)

      client.call(:post, "gifs/share/#{slug}", customer_id: customer_id(identity), q: query.to_s.squish.first(50))
    end

    def client
      @client ||= method(:fetch)
    end

    private
      def get(path, params)
        return {} unless enabled?

        client.call(:get, path, params) || {}
      end

      def items(body)
        data = body["data"]
        Array(data.is_a?(Hash) ? data["data"] : data)
      end

      # The "sm" size (about 220px) as WebP, else GIF, for the chat; its JPG
      # still for less motion; "xs" for the picker's grid. Only KLIPY's media.
      def gif_from(item)
        return unless item.is_a?(Hash) && SLUG.match?(item["slug"].to_s)

        file = item["file"] || {}
        pick = ->(size, *formats) { formats.lazy.map { file.dig(size, it) }.find { it.is_a?(Hash) && it["url"].present? } }
        moving = pick.("sm", "webp", "gif") || pick.("md", "webp", "gif")
        still = pick.("sm", "jpg") || pick.("md", "jpg")
        preview = pick.("xs", "webp", "gif") || moving
        return unless moving && MEDIA.match?(moving["url"]) && MEDIA.match?(preview["url"]) && (still.nil? || MEDIA.match?(still["url"]))

        Gif.new(slug: item["slug"], title: item["title"].to_s.squish.first(100).presence || "A GIF", url: moving["url"], still_url: still&.dig("url"),
          preview_url: preview["url"], width: moving["width"].to_i.clamp(1, 1000), height: moving["height"].to_i.clamp(1, 1000))
      end

      # KLIPY's answer as a Hash, or {} when it doesn't answer in time.
      def fetch(method, path, params)
        uri = URI("#{API}/#{app_key}/#{path}")
        response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 3, read_timeout: 5) do |http|
          if method == :post
            http.post(uri.request_uri, params.to_json, "Content-Type" => "application/json")
          else
            uri.query = URI.encode_www_form(params)
            http.get(uri.request_uri)
          end
        end
        return JSON.parse(response.body) if response.is_a?(Net::HTTPSuccess)

        # Never the URI: it carries the key.
        Rails.logger.warn("Klipy: #{method} #{path} answered #{response.code}: #{response.body.to_s.first(300)}")
        {}
      rescue StandardError => error
        Rails.logger.warn("Klipy: #{error.class}: #{error.message}")
        {}
      end
  end
end
