# Running an adventure (Run it): a new campaign, GMed by whoever runs it, set
# up from the adventure's overview, with its own copy of the plan as its prep
# (Adventure::Copying); its pre-gens wait at the table up for grabs, and its
# adventure-wide campaign challenges become hidden campaign pools. A new campaign counts against the plan like any other:
# over the limit, nothing is made.
module Adventure::Running
  extend ActiveSupport::Concern

  # What the campaign takes from the adventure.
  CAMPAIGN_SETTINGS = %w[ pitch setting party_is party_never group_arc starting_level optional_rules allowed_paths ].freeze

  def run!(gm:)
    raise ArgumentError, "#{title} is a campaign's plan already; run the adventure it came from." unless standalone?

    transaction do
      campaign = Campaign.create_with_gm!(name: title.first(80), gm: gm)
      # Every path open is the campaign's default; setting it empty would close them all.
      settings = attributes.slice(*CAMPAIGN_SETTINGS).reject { |name, value| name == "allowed_paths" && value.empty? }
      campaign.update!(settings.merge(players_make_characters: !pregens_only))
      plan = copy!(to: gm, campaign: campaign)
      # The pre-gens wait at the table for players to pick, held by the GM.
      pregens.ordered.each { _1.duplicate(identity: gm, campaign: campaign, up_for_grabs: true) }
      # Long clocks for the whole adventure go on the table at once, hidden (pg. 20).
      plan.challenges.adventure_wide.where(kind: "campaign").ordered.each { _1.place!(hidden: true) }
      campaign
    end
  end
end
