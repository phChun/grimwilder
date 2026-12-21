# KLIPY without a key in the environment: `with_klipy` turns GIFs on with a
# test key and puts it back after. GIF is a GIF as the picker sends it, with
# KLIPY's URLs as given (query string and all).
module KlipyTestHelper
  MEDIA = "https://static.klipy.com/ii/935d7ab9d8c6202580a668421940ec81/14/af".freeze
  GIF = { slug: "rolling-dice-42", title: "Rolling dice", url: "#{MEDIA}/dice.webp?cid=abc&rid=1", still_url: "#{MEDIA}/dice.jpg", width: "220", height: "124" }.freeze

  def with_klipy
    key = Rails.configuration.x.klipy_app_key
    Rails.configuration.x.klipy_app_key = "test-app-key"
    yield
  ensure
    Rails.configuration.x.klipy_app_key = key
  end
end
