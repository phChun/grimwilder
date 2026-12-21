# KLIPY without the network: `with_klipy` turns GIFs on with a key and a fake
# client answering from ITEMS in KLIPY's shape, records what was asked, and
# puts both back after. A slug not in ITEMS is unknown to KLIPY.
module KlipyTestHelper
  MEDIA = "https://static.klipy.com/ii/935d7ab9d8c6202580a668421940ec81/14/af".freeze

  def self.item(slug, title)
    size = ->(name, width, height) { %w[ webp gif jpg ].to_h { [ it, { "url" => "#{MEDIA}/#{slug}-#{name}.#{it}?cid=abc", "width" => width, "height" => height } ] } }
    { "id" => 1, "slug" => slug, "title" => title, "type" => "gif", "file" => { "sm" => size.("sm", 220, 124), "xs" => size.("xs", 90, 51) } }
  end

  ITEMS = [ item("rolling-dice-42", "Rolling dice"), item("bell-ring-7", "A ringing bell") ].freeze

  def with_klipy(asked: [])
    key, client = Rails.configuration.x.klipy_app_key, Klipy.client
    Rails.configuration.x.klipy_app_key = "test-app-key"
    Klipy.client = ->(method, path, params) {
      asked << [ method, path, params ]
      found = case path
      when "gifs/trending" then ITEMS
      when "gifs/search" then ITEMS.select { it["title"].downcase.include?(params[:q].downcase) }
      when "gifs/items" then ITEMS.select { it["slug"] == params[:slugs].sub(/--\w+\z/, "") } # KLIPY answers without search's suffix
      else []
      end
      { "result" => true, "data" => { "data" => found, "current_page" => 1, "has_next" => false } }
    }
    yield
  ensure
    Rails.configuration.x.klipy_app_key = key
    Klipy.client = client
  end
end
