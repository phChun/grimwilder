# Spotlights (config/grimwild.yml spotlights:): the rule a planned scene
# teaches. At the GM table, its "How this works" card links to what the table
# already has for it, where there's one place to go.
module SpotlightsHelper
  # The link for the spotlight's action at this campaign's table, or nil.
  def spotlight_action(key, campaign)
    case key.to_s
    when "story_roll" then link_to "Call a story roll", new_campaign_story_roll_path(campaign), class: "button button--small", data: { turbo_frame: "modal" }
    when "montage" then link_to "Call a montage", new_campaign_montage_path(campaign), class: "button button--small", data: { turbo_frame: "modal" }
    when "quarrel" then link_to "Call a quarrel", new_campaign_quarrel_path(campaign), class: "button button--small", data: { turbo_frame: "modal" }
    when "pools", "challenge" then link_to "Go to pools", "#pools", class: "button button--small"
    when "rest_downtime" then link_to "Downtime", new_campaign_downtime_path(campaign), class: "button button--small", data: { turbo_frame: "modal" }
    when "crucibles" then link_to "Go to crucibles", "#crucibles", class: "button button--small"
    end
  end

  # Every spotlight for a select: [[name, key], …].
  def spotlight_options
    Grimwild.spotlights.map { |key, spotlight| [ spotlight["name"], key ] }
  end
end
