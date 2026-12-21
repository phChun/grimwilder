# GIPHY without the network: `with_giphy` turns GIFs on with a key and a fake
# client answering from GIFS (one rated R, which Giphy must drop), and puts
# both back after. Any id not in GIFS is unknown to GIPHY.
module GiphyTestHelper
  def self.gif(id, title, rating: "g")
    media = "https://media2.giphy.com/media/#{id}"
    { "id" => id, "title" => title, "rating" => rating, "images" => {
      "fixed_height" => { "url" => "#{media}/200.gif", "webp" => "#{media}/200.webp", "width" => "356", "height" => "200" },
      "fixed_height_still" => { "url" => "#{media}/200_s.gif" },
      "fixed_width_small" => { "url" => "#{media}/100w.gif", "webp" => "#{media}/100w.webp" } } }
  end

  GIFS = [ gif("dice1Roll", "Rolling dice"), gif("bellRing2", "A ringing bell", rating: "pg"), gif("rudeOne3", "Too rude", rating: "r") ].freeze

  def with_giphy(asked: [])
    key, client = Rails.configuration.x.giphy_key, Giphy.client
    Rails.configuration.x.giphy_key = "test-key"
    Giphy.client = ->(path, params) {
      asked << [ path, params ]
      case path
      when "trending", "search" then { "data" => GIFS.select { params[:q].nil? || it["title"].downcase.include?(params[:q].downcase) || it["rating"] == "r" } }
      else { "data" => GIFS.find { it["id"] == path } }
      end
    }
    yield
  ensure
    Rails.configuration.x.giphy_key = key
    Giphy.client = client
  end
end
