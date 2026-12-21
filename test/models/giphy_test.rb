require "test_helper"

class GiphyTest < ActiveSupport::TestCase
  include GiphyTestHelper

  test "off without a key: no asking, nothing found" do
    assert_not Giphy.enabled?
    assert_empty Giphy.search("bell")
    assert_nil Giphy.find("bellRing2")
  end

  test "trending for no words, a search for some; never above PG, and GIPHY never hears the key from anyone but us" do
    asked = []
    with_giphy(asked:) do
      assert_equal %w[ dice1Roll bellRing2 ], Giphy.search("").map(&:id), "the R one is dropped"
      assert_equal %w[ bellRing2 ], Giphy.search("  bell ").map(&:id)
    end
    assert_equal [ "trending", { limit: Giphy::LIMIT, rating: "pg" } ], asked.first
    assert_equal [ "search", { q: "bell", limit: Giphy::LIMIT, rating: "pg", lang: "en" } ], asked.last
  end

  test "find copies what GIPHY says, and refuses an unknown id, a bad one, or one rated above PG" do
    with_giphy do
      gif = Giphy.find("bellRing2")
      assert_equal "A ringing bell", gif.title
      assert_equal "https://media2.giphy.com/media/bellRing2/200.webp", gif.url
      assert_equal "https://media2.giphy.com/media/bellRing2/200_s.gif", gif.still_url
      assert_equal [ 356, 200 ], [ gif.width, gif.height ]

      assert_nil Giphy.find("nope404")
      assert_nil Giphy.find("../search")
      assert_nil Giphy.find("rudeOne3")
    end
  end

  test "media only from GIPHY's own servers" do
    bad = GiphyTestHelper.gif("evil1", "Elsewhere").deep_merge("images" => { "fixed_height" => { "webp" => "https://evil.example/x.webp" } })
    with_giphy do
      Giphy.client = ->(*) { { "data" => bad } }
      assert_nil Giphy.find("evil1")
    end
  end
end
