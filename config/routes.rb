Rails.application.routes.draw do
  # One canonical origin: passkeys and cookies are bound to grimwilder.com.
  constraints(host: "www.grimwilder.com") do
    match "(*path)", to: redirect { |_params, request| "https://grimwilder.com#{request.fullpath}" }, via: :all
  end

  root "pages#home"

  # Play toolkit (public)
  resource :roll, only: :show
  resources :crucibles, only: %i[ index show ]
  resources :monsters, only: %i[ index show ], path: "bestiary" do
    get :roles, on: :collection
  end
  resources :talents, only: :index

  resources :characters do
    scope module: :characters do
      resources :rolls, only: :create do
        resource :critical_spark, only: :create, module: :rolls
      end
      resource :experience, only: :create
      resource :print, only: :show
      resource :damage, only: :update
      resource :vex, only: %i[ create destroy ]
      resources :conditions, only: %i[ create destroy ] do
        resource :roll, only: :create, module: :conditions
      end
      resource :talent_list, only: :update
      resources :talents, only: %i[ new create destroy ] do
        resource :skin, only: %i[ edit update destroy ], controller: "talent_skins"
        resource :pool_names, only: %i[ edit update ], controller: "talent_pool_names"
        resource :choices, only: %i[ edit update ], controller: "talent_choices"
        resource :roll, only: :create, controller: "talent_rolls"
        resource :push, only: :create, controller: "talent_pushes"
        resources :made_pools, only: :create, controller: "talent_made_pools"
        resource :state, only: :update, controller: "talent_states"
      end
      resource :talent_uses, only: :update
      resources :arcana, only: %i[ new create edit update destroy ] do
        resource :use, only: %i[ create destroy ], controller: "arcana_uses"
        resource :opus, only: %i[ create update ], controller: "magnum_opuses"
        resource :count, only: :update, controller: "arcana_counts"
      end
      resources :items, only: %i[ new create edit update destroy ] do
        resource :count, only: :update, controller: "item_counts"
      end
      resource :claim, only: %i[ create destroy ]
      resource :seat, only: :update
      resource :profile, only: %i[ show edit update ] # who they are: backgrounds, traits, desires, features, gear
      resource :story, only: %i[ show edit update ] # what changes in play: bonds, arcs, notes
      resource :story_end, only: %i[ create destroy ]
      resource :archive, only: %i[ create destroy ] # the owner puts a character away (Character::Archive), or back
      resource :stat_progression, only: %i[ create destroy ]
      resource :stat_point, only: :create
      resource :oath, only: %i[ create destroy ]
      resource :coins, only: :create
      resource :plan_thread, only: :destroy
      resources :goals, only: :destroy
    end
  end

  # Adventures: the plan (scenes, under optional headings), apart from any table. A
  # campaign's own copy is edited here too (Adventure).
  # The library (public): Grimwilder's own adventures, then those GMs shared (Adventure::Library), to
  # read, copy to your adventures or run. Before adventures, so "library"
  # isn't read as an adventure's id.
  resources :library_adventures, path: "adventures/library", controller: "adventures/library", only: %i[ index show ], param: :key do
    resource :copy, only: :create, controller: "adventures/library/copies"
    resource :run, only: :create, controller: "adventures/library/runs"
    resource :report, only: :create, controller: "adventures/library/reports"
  end

  resources :adventures, except: %i[ new edit ] do
    scope module: :adventures do
      resources :groups, only: %i[ new create edit update destroy ] do # SceneCollection: a part, or a heading
        resource :move, only: :create, module: :groups # ↑ or ↓
      end
      resources :scenes, only: %i[ new create edit update destroy ] do # ScenePlan
        resource :move, only: :create, module: :scenes # ↑ or ↓, across headings
      end
      resources :challenges, only: %i[ new create edit update destroy ] # pools to place on the table
      resource :outline, only: %i[ edit update ] # the plan as lines of text
      resource :copy, only: :create
      resource :run, only: :create
      resource :publication, only: %i[ create destroy ] # sharing it in the library
    end
  end

  # Passwordless sign-in: emailed code or passkey
  resource :session, only: %i[ new create destroy ] do
    scope module: :sessions do
      resource :magic_link, only: %i[ show create ]
      resource :passkey_challenge, only: :create
      resource :passkey, only: :create
    end
  end

  resource :profile, only: %i[ show update ] do
    scope module: :profiles do
      resource :layout, only: :update # classic or compact on big screens (identities.layout)
    end
  end

  # Admins only (identities.admin): site stats, accounts and their plans, campaigns
  namespace :admin do
    root "dashboards#show"
    resources :identities, only: %i[ index create update destroy ], path: "accounts"
    resources :campaigns, only: %i[ index destroy ]
    # Shared adventures with a version waiting or open reports; each is looked
    # at on its library page, which gives admins these modals.
    resources :published_adventures, only: :index, path: "library" do
      scope module: :published_adventures do
        resource :review, only: %i[ new create ] # the modal: approve, or decline with a comment
        resource :listing, only: %i[ new destroy ] # the modal: take a listed one down
        resource :official, only: %i[ new create ] # the modal: make an admin's one Grimwilder's own
      end
    end
    resources :library_reports, only: :destroy, path: "library-reports" # dismiss
    resources :interests, only: %i[ index destroy ] do
      resource :account, only: :create, module: :interests
    end
  end

  resource :whats_new, only: :show, controller: "whats_new" # updates, once in a popup and always here (WhatsNew)
  get "sitemap.xml", to: "sitemaps#show", as: :sitemap, defaults: { format: "xml" }

  # "I'm interested", while sign-ups are closed: the form, then thanks.
  resource :interest, only: %i[ new create show ]

  namespace :passkeys do
    resource :challenge, only: :create
  end
  resources :passkeys, only: %i[ create destroy ]

  # Campaigns: the shared table a GM runs and players join
  resources :campaigns, except: :new do
    scope module: :campaigns do
      resource :join_code, only: :update
      resource :join_link, only: %i[ create destroy ] # the GM turns the invite link on or off
      resource :play, only: :show
      resource :table, only: :show
      resources :memberships, only: :destroy
      resources :blocks, only: %i[ create destroy ] # the GM keeps someone out (Campaign::Blocking)
      resources :story_rolls, only: %i[ new create ] # new: the modal, with a question to start on (a scene's)
      resources :custom_rolls, only: %i[ new create ] # the chat bar's dice, for anyone at the table
      resources :gm_moves, only: %i[ new create ] # new: the modal, with a scene's suggested move picked (move=, note=)
      resource :feed, only: :show # older lines for the table rail, as you scroll back
      resources :quarrels, only: %i[ new create ]
      resources :montages, only: %i[ new create ]
      # The story roll, montage or quarrel waiting on its players (RollCall)
      resource :roll_call, only: %i[ show destroy ] do
        resources :rolls, only: :create, module: :roll_calls
      end
      # Polls (TableQuestion): the GM asks, each player answers, only the GM sees the answers
      resource :asked_question, only: :show # the question waiting on this player, as a frame
      resources :questions, only: %i[ new create destroy ], controller: "table_questions" do
        scope module: :table_questions do
          resource :answer, only: :update
          resource :closing, only: :create
        end
      end
      # Talents that change a roll after it's made (Roll::FollowUps)
      resources :rolls, only: [] do
        resource :follow_up, only: %i[ new create ], module: :rolls
      end

      resources :play_sessions, only: %i[ index show new create update ] do
        scope module: :play_sessions do
          resource :ending, only: %i[ new create ]
        end
      end
      resource :suspense, only: :update

      resource :plan, only: :show # the GM table's Plan: the campaign's own adventure, in the editor
      resources :challenges, only: [] do
        resource :placement, only: :create, module: :challenges # a planned challenge becomes a pool on the table
      end
      resource :journal_drawer, only: :show # the Compact layout's journal drawer, from the chat bar
      resources :journals, only: %i[ index show update ] do # by character: a character's journal at the table
        resources :pages, only: %i[ new show create update destroy ], module: :journals do
          resource :favorite, only: %i[ create destroy ], module: :pages # the player stars it
        end
      end
      resources :scenes, only: %i[ new create update destroy ] do
        resource :ending, only: %i[ new create ], module: :scenes
      end
      resources :messages, only: %i[ create destroy ] do
        resource :image, only: :show, module: :messages # a handout's image, only for the table
      end
      resources :gifs, only: :index # the chat's GIF picker searches KLIPY here (Klipy)
      resources :handouts, only: %i[ new create ] # the GM shares an image in the chat (Message, kind handout)
      resource :rest, only: :create
      resource :rest_reset, only: %i[ new create ]
      resource :milestone, only: :create
      resource :archive, only: %i[ create destroy ] # the GM archives the campaign, or unarchives it
      resource :hold, only: :destroy # "Play this one": the GM lifts their plan hold, holding another if need be
      resource :schedule, only: :update # Settings › Schedule
      resources :game_dates, only: %i[ create update destroy ] # a rule date by its date (2026-11-07), an extra by id
      resource :reset, only: :create # the GM clears sessions and the roll log
      resource :downtime, only: %i[ new create ]

      resources :pools, only: %i[ index new create update destroy ] do
        scope module: :pools do
          resource :roll, only: :create
          resource :push, only: :create
          resource :smite, only: :create
          resource :reset, only: :create
        end
      end
    end
  end

  resources :pools, only: :index

  get "join/:code", to: "joins#show", as: :join
  post "join/:code", to: "joins#create"

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check
end
