require "test_helper"

class KlipyTest < ActiveSupport::TestCase
  include KlipyTestHelper

  test "off without a key: nothing asked, nothing found" do
    assert_not Klipy.enabled?
    assert_empty Klipy.search("bell", identities(:pip))
    assert_nil Klipy.find("bell-ring-7")
  end

  test "trending for no words, a search for some: rated G and PG, with a customer token, never who" do
    asked = []
    pip = identities(:pip)
    with_klipy(asked:) do
      assert_equal %w[ rolling-dice-42 bell-ring-7 ], Klipy.search("", pip).map(&:slug), "in KLIPY's order"
      assert_equal %w[ bell-ring-7 ], Klipy.search("  bell ", pip).map(&:slug)
    end
    token = Klipy.customer_id(pip)
    assert_equal [ :get, "gifs/trending", { page: 1, per_page: 24, customer_id: token, content_filter: "medium" } ], asked.first
    assert_equal [ :get, "gifs/search", { page: 1, per_page: 24, customer_id: token, content_filter: "medium", q: "bell" } ], asked.last
    assert asked.flatten.none? { it.to_s.include?(pip.email_address) }
  end

  test "find gives the small size as WebP, its still and its preview, with KLIPY's URLs as given" do
    with_klipy do
      gif = Klipy.find("bell-ring-7")
      assert_equal "A ringing bell", gif.title
      assert_equal "#{MEDIA}/bell-ring-7-sm.webp?cid=abc", gif.url
      assert_equal "#{MEDIA}/bell-ring-7-sm.jpg?cid=abc", gif.still_url
      assert_equal "#{MEDIA}/bell-ring-7-xs.webp?cid=abc", gif.preview_url
      assert_equal [ 220, 124 ], [ gif.width, gif.height ]
      assert_equal "bell-ring-7--kfb5aEOc2", Klipy.find("bell-ring-7--kfb5aEOc2")&.slug, "search's suffixed slug, kept as asked"
      assert_nil Klipy.find("nope-404")
      assert_nil Klipy.find("../share")
    end
  end

  test "media only from KLIPY's own servers" do
    bad = KlipyTestHelper.item("evil-1", "Elsewhere").deep_merge("file" => { "sm" => { "webp" => { "url" => "https://evil.example/x.webp" } } })
    with_klipy do
      Klipy.client = ->(*) { { "data" => { "data" => [ bad ] } } }
      assert_nil Klipy.find("evil-1")
    end
  end

  test "the share trigger sends the slug, the search and the customer token" do
    asked = []
    pip = identities(:pip)
    with_klipy(asked:) { KlipyShareJob.perform_now("bell-ring-7", pip, "bell") }
    assert_equal [ [ :post, "gifs/share/bell-ring-7", { customer_id: Klipy.customer_id(pip), q: "bell" } ] ], asked
  end

  test "the customer token is stable for a person, different between people, and not their id" do
    pip, gwen = identities(:pip), identities(:gwen)
    assert_equal Klipy.customer_id(pip), Klipy.customer_id(pip.reload)
    assert_not_equal Klipy.customer_id(pip), Klipy.customer_id(gwen)
    assert_match(/\A\h{32}\z/, Klipy.customer_id(pip))
  end
end
