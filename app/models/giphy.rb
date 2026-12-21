require "net/http"

# GIFs for the table chat, from GIPHY's API (developers.giphy.com). Tenor's
# API closed on 2026-06-30. Our server does the asking, so the key stays here
# and GIPHY never hears who searched: only the words. Results are rated G or
# PG (tables include strangers), and a GIF is looked up again when it's sent
# (find), so a hand-made request can't post one rated higher.
#
# Off unless GIPHY_API_KEY is set (config.x.giphy_key): then the composer has
# no GIF button and the search answers 404. GIPHY's terms ask for "Powered by
# GIPHY" wherever its search shows; the picker carries it.
#
# Answers are cached for 10 minutes. Tests set `Giphy.client` to a lambda
# taking (path, params) and returning GIPHY's JSON as a Hash.
module Giphy
  ENDPOINT = "https://api.giphy.com/v1/gifs".freeze
  RATING = "pg".freeze
  RATINGS = %w[ g pg ].freeze
  LIMIT = 24
  ID = /\A[A-Za-z0-9]{1,64}\z/
  MEDIA = %r{\Ahttps://(?:media\d*|i)\.giphy\.com/}

  Gif = Data.define(:id, :title, :url, :still_url, :width, :height, :preview_url) do
    def to_preview
      { id:, title:, preview: preview_url, width:, height: }
    end
  end

  class << self
    attr_writer :client

    def enabled?
      key.present?
    end

    def key
      Rails.configuration.x.giphy_key
    end

    # What's trending for no words, else a search: G or PG, LIMIT at most.
    def search(query)
      query = query.to_s.squish.first(50)
      body = query.empty? ? get("trending", limit: LIMIT, rating: RATING) : get("search", q: query, limit: LIMIT, rating: RATING, lang: "en")
      Array(body["data"]).filter_map { gif_from(it) }
    end

    # One GIF by its id, if GIPHY has it and it's rated G or PG; else nil.
    def find(id)
      return unless ID.match?(id.to_s)

      gif_from(get(id.to_s)["data"])
    end

    def client
      @client ||= method(:fetch)
    end

    private
      def get(path, params = {})
        return {} unless enabled?

        Rails.cache.fetch([ "giphy", path, params ], expires_in: 10.minutes) { client.call(path, params) } || {}
      end

      def gif_from(data)
        return unless data.is_a?(Hash) && ID.match?(data["id"].to_s) && data["rating"].to_s.in?(RATINGS)

        images = data["images"] || {}
        moving, still, small = images.values_at("fixed_height", "fixed_height_still", "fixed_width_small").map { it || {} }
        url, still_url, preview_url = moving["webp"] || moving["url"], still["url"], small["webp"] || small["url"] || moving["url"]
        return unless [ url, still_url, preview_url ].all? { MEDIA.match?(it.to_s) }

        Gif.new(id: data["id"], title: data["title"].to_s.squish.first(100).presence || "A GIF", url:, still_url:, preview_url:,
          width: moving["width"].to_i.clamp(1, 1000), height: moving["height"].to_i.clamp(1, 1000))
      end

      # GIPHY's answer as a Hash, or {} when it doesn't answer in time.
      def fetch(path, params)
        uri = URI("#{ENDPOINT}/#{path}")
        uri.query = URI.encode_www_form(params.merge(api_key: key))
        response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 3, read_timeout: 5) { it.get(uri.request_uri) }
        response.is_a?(Net::HTTPSuccess) ? JSON.parse(response.body) : {}
      rescue StandardError => error
        Rails.logger.warn("Giphy: #{error.class}: #{error.message}")
        {}
      end
  end
end
