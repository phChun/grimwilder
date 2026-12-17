# The quick outline (Adventure::Outline): the plan as lines of text, for
# pasting in a plan written elsewhere. Saving only adds.
class Adventures::OutlinesController < ApplicationController
  include AdventureScoped

  def edit
  end

  def update
    groups, scenes = @adventure.apply_outline!(params.expect(adventure: [ :outline ])[:outline])
    added = [ (helpers.pluralize(groups, @adventure.group_word) if groups.positive?), (helpers.pluralize(scenes, "scene") if scenes.positive?) ].compact
    redirect_to adventure_path(@adventure), notice: added.any? ? "Added #{added.to_sentence}." : "Nothing new to add."
  end
end
