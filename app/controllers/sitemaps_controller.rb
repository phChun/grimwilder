# /sitemap.xml: the public pages for search engines, from the data, so new
# crucibles and monsters are listed as they're added.
class SitemapsController < ApplicationController
  def show
    @crucibles = Crucible.all
    @monsters = Monster.all
    @adventures = Adventure::Library.all
    respond_to { _1.xml }
  end
end
