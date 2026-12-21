# AGENTS.md — Grimwilder

Guidance for AI coding agents (and humans) working in this repo. Read this before changing anything. It covers conventions, gotchas and the non-obvious rules; the code and `CHANGELOG.md` cover the rest.

## What this is

**Grimwilder** is a *play toolkit* for the tabletop RPG **Grimwild: Community Edition** (`Grimwild::EDITION`, shown in the footer). It is **not** a rules reference/SRD: quote only as much rule text as a player needs at the table.

Built: the public tools (action roller `/roll`, crucibles, talent catalog, bestiary), passwordless accounts with plans, campaigns (join links, archiving, on hold, schedules), character sheets, the GM table and campaign page, table chat, sessions and scenes, pools, the table log, optional rules, journals, polls and handouts, and the adventure planner with challenges, pre-gens, spotlights, and the library: its starter, *The Drowned Bell*, and adventures GMs share (`docs/design/adventures/BRIEF.md`, all seven parts).

Page numbers are the CE PDF's: talents, crucibles and the code's `pg.` references have all been checked against it. Crucibles and talent text come from the CE text.

## Stack

| Piece | Choice |
|---|---|
| Ruby / Rails | Ruby **4.0.10**, Rails **8.2.0.alpha** (`main` from GitHub) |
| Views | `.html.erb` compiled by **Herb**, routed through **ReActionView 0.6** (reactionview.dev) |
| JS | importmap-rails, Turbo, Stimulus, the `reactionview` client (pinned by the gem) |
| CSS | Plain CSS via Propshaft. No Tailwind, no Sass |
| DB / infra | SQLite, Solid Cache/Queue/Cable, Kamal to a droplet behind Cloudflare, images on ghcr.io (`ghcr.io/phchun/grimwilder`) |
| Image | Docker Hardened Images (`dhi.io/ruby:4.0.10-debian13[-dev]`; `docker login dhi.io` first). See *Production* |
| Tests | Minitest (`bin/rails test`) plus Node's built-in test runner for pure JS |
| Auth | Passwordless: emailed codes + passkeys (`webauthn`); no `has_secure_password` / bcrypt |

## Commands

```sh
bin/dev                                   # run the app (also starts the Herb dev server)
bin/rails test                            # Ruby tests
node --test test/javascript/*.test.mjs    # pure JS: dice, backgrounds, selects (Node 22+, no npm install)
bin/rubocop                               # Ruby style
npx @herb-tools/linter@0.11.0 app/views   # template lint, including reactive-state validation
bin/ci                                    # everything, then `gh signoff`
```

Run the Herb linter after every template change. Its `herb-state-valid-reads` rule catches state expressions the browser can't evaluate; those still render on the server but silently stop updating in the browser.

## Workflow

- `main` changes only through squash-merged PRs, which need the `signoff` status from `bin/ci` on the branch's latest commit (pushing again needs `bin/ci` again), signed commits and linear history.
- Every PR adds `CHANGELOG.md` entries: one bolded, user-facing line per change under the UTC merge day, ending with the PR link.
- Merging doesn't deploy; publishing a GitHub release (`gh release create v1.4.0 --target main --generate-notes`) does, via `.github/workflows/deploy.yml`, after the `production` environment's required reviewer approves. Only admins can create `v*` tags. Keep workflow actions pinned to commit SHAs.
- Don't commit or push unless asked.

## File map (the core)

```
app/assets/stylesheets/application.css   # @font-face, design tokens (dark only), base, shell, layout
app/assets/stylesheets/components.css    # buttons, cards, dice, pools, pips, steppers, each screen
app/helpers/application_helper.rb        # TOOLKIT_NAV (ready: false shows "soon"; signed in, the Tools menu), title_case, toasts
app/javascript/grimwild/dice.js          # PURE dice rules (no DOM), pinned as "grimwild/dice"
app/models/grimwild/dice.rb              # the same rules for server rolls
app/views/shared/                        # the partials every screen is built from (see *Design system*)
config/grimwild.yml                      # book lists: paths, backgrounds, traits, schools…
config/talents.yml                       # the talent catalog and its mechanics
config/crucibles.yml                     # every crucible table
config/plans.yml                         # account plans
config/initializers/reactionview.rb      # intercept_erb + slots on, debug_mode in development
test/dice_examples.json                  # shared cases for both dice implementations
.herb.yml                                # framework: actionview, template_engine: herb
```

## ReActionView conventions (important)

Reactive templates are **experimental (^0.6.0)**; markup, payload and JS API may change. Check https://reactionview.dev and https://herb-tools.dev/language/state when upgrading.

**Directives** go at the top of the template, one per line, no trim markers:
```erb
<%# herb:slots client %>
<%# herb:state (stat: 2, thorns: 0, mode: "action", outcome: "", critical: false) %>
```
- State defaults can be Boolean, Integer, String, Symbol or nil. **Float, Array and Hash are rejected.**
- `herb:slots client`: the browser evaluates everything. Use `server` only when a read needs Ruby or the DB; the controller then reads `herb_state(name, default)`.

**Actions**: `data-herb-set="name=value"` (or `"change->name=value"`; `$value` is the element's value), `data-herb-toggle`, `data-herb-increment`/`-decrement` (step `data-herb-by`), `data-herb-reset`, `data-herb-action="$refresh"`; timing with `data-herb-debounce`/`-throttle="ms"`.

**Browser-evaluable expressions**: a bare state; `!`/`not`; `==`/`!=` against a literal; `< > <= >=` on Integers; `||`; `case/when` with literal arms; `nil? positive? zero? one? empty? blank? present?`; `to_s`; `length`/`size` on Strings. **Not**: `count`, computed Ruby (`(!x).to_s`, `titleize`), ternaries; templates can't assign state. Need a computed value? Add a state and set it from an action or Stimulus.
- Boolean attributes (`disabled`, `checked`, `selected`) follow the expression: `disabled="<%= stat <= 1 %>"`. Non-boolean ones like `aria-pressed` can't be computed: use radios bound with `checked=` (`shared/_segmented`).
- Inside a keyed loop the loop variable counts as row state, so `pool.size != pool.starting_size` fails the linter; move it into a model method (`Pool#resettable?`).
- A hash key with a state's name (`@preset[:thorns]`) counts as reading that state; rename the key.

**Stimulus ↔ state**: `import { useState } from "reactionview"`; `connect() { useState(this) }`; `this.state.get("stat")`, `this.state.set({ outcome: "messy" })`; optional `<name>Changed(value)` and `this.state.on("name", fn)`. Pattern: **the template owns inputs and result text; Stimulus owns randomness and any DOM the template doesn't render.**

**Herb gotchas**
- **Don't use `stylesheet_link_tag :app` or `:all`**: Herb compiles it statically and looks for `app.css`. List each stylesheet by name; a new CSS file needs a new line in the layout. Other tag helpers may compile statically too: check the compiled output on the error page.
- **`link_to` with an interpolated attribute containing a space breaks** (`"aria-label": "Account: #{name}"` → `aria-label="Account:" gwen=""`). Write the `<a>` by hand (see `layouts/_app_header`); ignore the linter's "prefer link_to". `button_to` is fine.
- **Keep `locals:` defaults `nil`**: Herb prints non-nil defaults into the output. Default to `nil`, then `<% size ||= 44 %>` (`test/helpers/shared_components_test.rb` checks).
- **`tag.details`/`tag.section` drop a `**splat` inside `data:`**: spell the hash out or write the tag by hand.
- **`turbo_frame_tag` with a record breaks** (no prefix, empty `src`): use a literal string id or a hand-written `<turbo-frame>`.
- **`<%==` escapes like `<%=`** and the linter refuses `raw()`: gem-built HTML strings go through a helper that marks them `html_safe` (`AdminHelper`). Avoid `<%#=`.

## Grimwild glossary

**Core roll**
- **Stats** (1–3 to start, each starts at 1 plus 4 points): **Brawn**, **Agility** (physical), **Wits**, **Presence** (mental). (pg. 23)
- **Action roll**: d6s equal to the stat, plus dice from spark, assists and talents; **highest d6 is the result**: **Perfect** (6), **Messy** (4–5, success with an impact move), **Grim** (1–3, failure with an impact move), **Disaster** (a grim that gets cut; worse impact, and the player takes spark). (pg. 11, 18)
- **Defense roll**: avoiding danger the PC didn't cause. Perfect avoids, messy reduces, grim takes it, disaster takes worse, plus spark. (pg. 16)
- **Thorns (t)**: d8s for difficulty; each 7 or 8 is a **cut**, lowering the result one step. Usually 0–2, no cap. (pg. 12)
- **Critical**: a perfect with more than one 6; thorns can't cut it. Pick **Greater effect** (drop 1d from the task pool first), **Secondary effect**, or **Setup** (a riskless assist); if none fits, take spark. (pg. 11)
- **Story roll** (luck or truth, usually 2d), **Montage roll** (a stretch of activity), **Quarrel** (PC vs PC, 2d each, higher die wins). (pg. 17, 24)
- **Vantage**: what's plausible now: Certain (no roll), Reasonable (+0–1t), Doubtful (+2t+), Impossible. (pg. 13–14)
- **Impact move**: a GM move bringing trouble, usually after messy, grim or disaster. (pg. 101)

**Currencies**: **Spark** (+1d each before a roll, max 2, carries over; from tangles, disasters, arcs, quarrels, bond changes; pg. 13). **Thread** (2 per session, adds story details; pg. 26). **Tangle** (a player's own complication, for spark). **Suspense** (the GM's: extra moves, dropping 1d from a pool; gained by skipping impact moves, suspense moves, and each session after the first; spending it prompts an impact move; pg. 97).

**Play structure**: **Session** (before each after the first: players take spark, reset thread and per-session talents; GM takes suspense and recaps; after: 1 XP, 2 for a standout; pg. 32). **Scene** (opens mid-action, closes with a montage; some talents and conditions last a scene; pg. 30). **Rest** (clears marks and harm). **Downtime** (full heal, per-session talents reset, GM rolls campaign pools and depletes one; pg. 31).

**Damage** (pg. 28–31): **Mark** (+1t on the stat's next roll, then clears; a second mark becomes harm). **Harm**: Bloodied (+1t Brawn/Agility), Rattled (+1t Wits/Presence), Desperate (+1t all; from a second bloodied or rattled); harm while desperate is **dropped**. **Vex**: fight, flight, freeze, freakout. **Conditions**: short to permanent, often a timer pool (`4d poisoned`), +1t when relevant.

**Pools** (pg. 19–20): d6s tracking progress; roll and **drop every 1–3**; at **0d** it happens. Written *4d* Barroom Brawl; 2d/4d/8d clear in about 2.7/3.5/4.4 rolls. Kinds: task, pressure, timer, resource (must be rollable to use), power (rolled *as* an action roll, then 1–3s drop; spark dice separate), linked (phases: 4d+4d), campaign (rolled in downtime). A task roll that drops nothing can **push** (take a mark, drop 1d) or **pivot**. *Tick pools* (optional, pg. 178) drop exactly 1d and are never rolled.

**Other**: **Crucible** (a 6×6 table, roll 2d6, "roll 2 and smash them together"), **Bonds** (intensity + nature toward each other PC, pg. 23), **Traits/Desires** (2 that fit, 1 that doesn't), **Wises** (expertise widening vantage), **Story arcs** (group + character; resolving gives spark), **Paths** (classes, each with a core talent), **Enemy tiers** (mook, tough, elite, boss; pg. 110).

## Dice

Two pure implementations (no DOM, no DB, randomness injected): `app/javascript/grimwild/dice.js` for the anonymous `/roll` page, `app/models/grimwild/dice.rb` for server rolls (all character rolls are server-rolled so the shared log can be trusted). Both run against `test/dice_examples.json`. **Change a rule in both files and add the case to the JSON.** Use the book's worked examples as cases (pg. 123: `[2,6]` vs a 7 thorn is messy; `[3,4,2]` vs `7,8` is disaster).

- `interpretRoll(dice, thorns, { boosts })` / `interpret(dice, thorns, boosts:)` → `{ result, critical, highest, cuts, appliedCuts, appliedBoosts, base }`. Extra cuts past disaster do nothing; a critical ignores every cut. Boosts are Panache's d8s, raising a step on 7–8.
- `countAs(dice, rule)`: `"reckless"` (5s as 6s, 4s as 1s) or `"teamwork"` (an assist's 5s as 6s). `isTwist(dice, thorns)`: two or more 1s, a magical twist when casting.
- `talentRoll(…)` mirrors the server's talent rules for `/roll`'s Talents fold; `rollPool(size)` mirrors `Pool#roll!`.

## Table rolls & the log

- **`Roll`** is one log entry: `action`/`defense` (from a sheet), `story`, `quarrel`, `montage`, `pool` (drop-first or push), plus `marker` (session/scene boundaries, campaign events) and `note` (`Roll.note!`, one line, no dice; skipped quietly in archived campaigns). Names are copied in, so the log survives renames and deletes. Rolls are stamped with the open `play_session`/`scene`.
- **`Character#roll!`** (`Character::Rolling`) does it all in one transaction: spends spark (`settle_spark`, the one place spark is spent and taken, capped at 2, doesn't save), rolls 1d per assisting character (`assists`, counted by `Roll#all_dice`), adds damage thorns, clears the stat's mark, gives spark on a disaster, applies talent bonuses and Panache, records the Roll. Unseated characters' rolls have no campaign and aren't logged.
- **Rolling on the sheet**: each stat card's Roll opens `characters/_roll_form` in a `<dialog class="roll-dialog">` (`roll_dialog_controller.js` closes it on submit, since a morph would leave the page inert). It posts to `characters/:id/rolls#create`, which redirects back; the result shows as the **roll toast**. The steppers post totals; the controller derives `help` and situational `thorns` only after checking the stat name (`Character#stat` is a `public_send`). "Only the GM sees it" makes it `gm_only`: `Roll.visible_to` shows it to GMs and the roller; it streams on `[campaign, :gm_rolls]` and the roller's `[membership, :rolls]`.
- **Power pools**: `Pool#roll!(as_action: true, …)` uses the highest die as the outcome, then drops 1–3s; spark dice are stored last in `dice` and never drop. Rolls on hidden pools are `gm_only`.
- **Custom rolls** (`Roll.custom!`, `rolls.custom`, `Campaigns::CustomRollsController`): the chat bar's Dice, for anyone at the table: a `story` roll with `custom` set, any 1–6d (`Roll::CUSTOM_DICE`) against up to 4t, by the roller with no character (so no spark, no follow-ups, never a scene's opening roll), optionally `gm_only`.
- **Story rolls, montages, quarrels** (`Roll::Story`, `Roll::Montage`, `Roll::Quarrel`): only the GM calls them (`require_gm`), from the GM table's Rolls fold. A story roll for no one in particular rolls at once (optionally GM-only); one for a character, a montage or a quarrel is a **roll call**. Montages have no thorns; each side's result goes in `sides`. Quarrels: everyone involved takes spark; a tie has no `winner`.
- **Roll calls** (`RollCall`): wait for each seated player to roll their own dice (`#roll!` spends their spark then). The GM can roll for anyone (`#roll_everyone!`) but never spends their spark; cancelling gives it back. One open call per campaign (partial unique index). It's a modal on every campaign page, live via a **`data-turbo-permanent` slot** (`Campaign#roll_call_slot_id`): each change broadcasts an *update* of the slot with an empty, non-permanent frame carrying a versioned `src` over `[campaign, :live]`, so each viewer fetches their own copy (replacing a permanent frame directly does nothing). Polls use the same pattern.
- **Follow-ups** (`follow_ups:` in talents.yml, `Talent::FollowUp`, `Roll::FollowUps`): talents that change a roll after it's made (`bonus`, `reroll`, `raise`, `assist`, `critical_effect`), only on a character's latest action/defense/story roll within 15 minutes at a table in play. `follow_up!` changes the roll in place; `was_outcome` keeps the first result (spark from a disaster stays). Page: `campaigns/:id/rolls/:roll_id/follow_up/new`.
- A critical where nothing fits: `Character#take_spark_for_critical!` from the toast, once, owner only.
- **Roll toast** (`rolls/_toast`, `RollsHelper#toast_roll`): your own rolls, on whatever page you land on, for 10 seconds (the server passes seconds left, so client clocks don't matter); dismissal is remembered per tab.
- **Live**: `rolls/_feed_item` is appended to `#table_feed` over `[campaign, :rolls]` and replaced on update. It renders in a job, so **no `Current`**. Load a member's log with `campaign.rolls.table_log(membership)`.
- Tests: `assert_no_turbo_stream_broadcasts` counts every broadcast so far in the test, not just its block. `FixedDice` stands in for `Random`.

## Table chat

- **`TableFeed`** merges `Message`s (chat) and `Roll`s (log) a member may see into one stream, `PAGE` (50) at a time; `feed_controller.js` loads older pages on scroll, keeps your place, shows a "3 new" pill and puts your own lines on the right. The rail is `campaigns/_table_rail` (GM table, seated sheets, the players' campaign page).
- **Kinds** (`messages.kind`): `narration`, `npc` and `handout` (GM), `in_character` (needs a seated active character), `table_talk`, `whisper`. The model enforces who may speak how; the composer sends only a context (the Show select), mapped by `Campaigns::MessagesController#speaking`.
- **Whispers are only ever seen by their two sides** (the GM side is every GM; GMs don't see player-to-player whispers). Never broadcast on `[campaign, :chat]`/`:table`; `Message.visible_to` filters them; `Message.streams_for` gives each member their streams.
- **The compact bar** (the Compact layout at 64rem and up): the same rail, docked along the bottom by CSS (`body[data-layout=compact]` in application.css; the classic table shell excludes it), as one bar: docked, the rail is a grid whose bottom row is `.table-rail__bar` (an unread count and the newest non-whisper line), then Show as three buttons (`.show-views`: Story, Table talk, Dice, each with its `feed:unread` count; no Everything, so a rail opening on it starts on Story; the select stays, hidden, as the truth, set through `chat-bar:thread` → `feed#choose`; each button, like each face, toggles the chat: the view that's open folds it, on click, since a checked radio fires no change) and the conversations' faces (from `.feed`), suspense and `.table-rail__dock` (from `.table-rail__head`; both `display: contents`, the head's title and avatars hidden); opened, the history and the composer's box (the `.composer` is `display: contents`) fill the rows above, with the **selection**, who's speaking, as a column at the right when there's a choice (Story, more than one voice, off a sheet that decides it); otherwise the history takes the width. `chat_bar_controller.js` opens, folds and pins it (pinned pads the body so the page moves up; open and pinned kept per campaign in localStorage, re-applied after a morph); the count comes from `feed_controller.js` (`feed:unread`), which treats lines in a folded bar as unseen. On the GM table, Kept crucibles and Coming up join the page (`.gm-view__side` is `display: contents`). Private conversations get faces (`campaigns/_thread_faces`, from `feed_filters`' private entries) beside Show, shown only docked: each opens its conversation (`chat-bar:thread` → `feed#choose`, which changes Show), shows its count (`feed:unread`'s `byView`) and carries a presence dot (the dot, not the button, has `data-presence-identity`, since presence rewrites labels). The dock has **Journal** (a player) or **Journals** (the GM), a drawer over the page (`.table-rail__drawer`, `data-turbo-permanent`) whose frame loads `campaigns/:id/journal_drawer` each time it opens, and **Dice** (a custom roll, in the modal); and for the GM **Share a file** and **Poll**, the Share fold's forms (`campaigns/handouts/_form`, `table_questions/_form`) in the modal, which go back to the page they came from. At the bar's left, **Playing** (`.table-rail__playing`, from the head) swaps sheets: a face per character of yours here (a player with more than one; a GM with any, plus a purple GM face for the GM table), each a link to its sheet, lit on the page you're on. On a sheet, a player's speaker picker steps aside docked (`composer__voices--sheet`), since the sheet decides. A GM's composer offers **As <character>** for each of their own: elsewhere a link to that sheet (`composer__voice-link`). On that sheet the GM gets **the player view** (`playing_as` in `_table_rail`): the story speaks as the character (a hidden `voice=character-<id>`, `in_character`, refused for anyone else's), and the GM's tools (Narrate, NPCs, Share a file, Poll, Journals) are gone. A view with no lines shows its own darkened empty panel (`feed_filters`' `empty:`, `feed#renderEmpty`: "No whispers yet."). Docked, chat lines are capped at 60% of the width; rolls fill it. The bar's icons say what they do on hover or focus (`data-tip`, `tip_controller.js`, a top-layer popover like the faces' `.face-tip`, since the rail clips), not `title`. Show's buttons and the voices are `.choice-buttons`, separate buttons over radios, not a button group.
- **Dice is a record**: with Show on Dice, the composer is hidden in either layout.
- `messages/_message` renders once for everyone (no `Current`); per-viewer bits (mine vs theirs, delete buttons, thread filtering, unread counts in localStorage) are done client-side via `data-from`/`data-to`/`data-identity`.
- **Presence**: `PresenceChannel` + `presence_controller.js`, check-ins every 30s (`Membership::PRESENCE_BEAT`), dropped after 75s silence.
- Times are `<time datetime>` localized by `local_time_controller.js`; the server fallback is UTC.

## Polls and handouts

- **Polls** (`TableQuestion`, `TableAnswer`): GM asks chosen players (choices up to 6, or words); only GMs see answers; closable. Shown to players as a modal through the permanent-slot pattern (`Campaign#question_slot_id`, `Campaigns::AskedQuestionsController`).
- **Handouts**: a `handout` `Message` with `has_one_attached :image` (PNG/JPEG/WebP/GIF by content sniffing, **never SVG**, ≤5 MB, no resizing). Served only through `Campaigns::Messages::ImagesController` (via `Message.visible_to`, `nosniff`, private cache), never Active Storage's signed URLs. Not built: moderation; add reporting if sign-ups open.

## Campaign screens

- **GM table** (`/campaigns/:id/table`, `Campaigns::TablesController`, `require_gm`, data from `CampaignTable#load_table`): scene bar (clocks, suspense, scene and session controls, Respite), party cards, pool cards, the Rolls fold, crucibles (lazy `turbo_frame_tag "crucible"`, `data-turbo-permanent`), Share with the table, and the rail.
- **Compact GM table** (`Identity#layout_compact?`, read in the view as `compact`): the scene bar's actions in groups split by `.scene-bar__divider` (Story roll, Montage, Quarrel as `.button--roll` modals and GM move as `.button--move`; suspense, with a diamond; the scene and session, End session as `.button--end`), and the sections in `.gm-columns` (party | pools, Polls (the Share fold without its forms, since the bar shares), crucible | Scene notes, which takes the story question and notes from the scene bar, then Kept crucibles and Coming up from the aside). The Rolls fold is hidden there. Classic renders the same markup with the groups and columns `display: contents` (suspense ordered first), so it's unchanged; keep it that way.
- **Campaign page** (`campaigns#show`): read-only overview for everyone: hero (pitch, party facts, rules in play, Coming up), party, what looms, Previously on…, kept crucibles. Nobody rolls here.
- **Settings** (`campaigns#edit`, GM only): pitch, characters (`Campaign::CharacterSettings`), optional rules, schedule, invite link, members and blocks, reset, archive, delete. Each section saves alone.
- **Redirects**: `back_to_table` sends the GM to the GM table, a player to the campaign page or their sheet (by referer). `campaign_play_path` sends a player to their seated sheet. Turbo drops a redirect's `#fragment` after a form post.
- **Live banner** uses its own `[campaign, :live]` stream, not `:table`: `:table` carries refreshes, which would wipe half-typed forms on pages that don't morph. `Campaign#broadcast_table_refresh` sends both.
- **Options menus** (⋯, `.options-menu`): `campaigns/_options_menu` on the campaign page (GM: settings, history, Edit Adventure, journals, archive, delete; player: history, journal, leave) and `characters/_options_menu` beside Edit sheet (owner only: move/unseat, story end, archive, delete). The Campaigns and Characters pages' ⋯ menus (cards and archived rows) offer the same archive/unarchive and delete. They repeat actions whose full explanations stay on the settings and edit pages. Deleting for good is a solid red `.button--delete`; popover titles cut to one line with the full name on hover.
- `details_memory_controller.js` remembers each `<details>`'s open state per campaign in localStorage and restores it after a morph. Floating menus use `menu_controller.js` (positions on screen; closes after a successful save).

## Sessions & scenes

- **`PlaySession`** (`Session` is sign-in): at most one open per campaign. `start!` resets present characters (thread, spark, talent uses and pools; not before session 1) and gives the GM 1 suspense; `end!` gives XP (twice if standout) and ends any open scene. Attendance is `play_session_characters`.
- **`Scene`**: one open per session; `start!` takes an optional `story_question`; `end!` clears the ticked scene conditions and per-scene uses. Starting a scene with a question sets `flash[:open_modal]`, which the layout turns into `modal_opener_controller.js` opening the story roll modal (`story_rolls#new`, `question=`) on the GM table; the scene bar keeps a Roll it until a story roll asks it, which becomes the scene's `opening_roll` (`Scene#opened_with!`). **Prep** is the campaign's own adventure (see *Adventures*): the GM table's **Edit Adventure** (`Campaigns::PlansController`, which makes it with `Campaign#adventure!`) opens it in the editor. Scenes start from its `ScenePlan`s, in **Start scene**'s wide grid (`campaigns/scenes/new`: a section per chapter, the one in progress first; a card starts its scene as written in one click, Adjust first opens the whole form with it, and a title box under the grid starts a new one); `campaign.scene_plans`/`scene_collections` read through the adventure, but **create through `campaign.adventure!`** (a has-many-through a has-one can't build).
- **Rest and downtime** (`Campaign::Breaks`) apply to `Campaign#resting_characters`. Downtime rolls campaign pools and depletes the one picked. **Expanded downtime** (`Campaign::DowntimeActions`, `Character::Goals`) gives each character an action and replaces carousing.
- **Talent uses** (`uses:` in talents.yml, `Talent::Use`, `Character::TalentUses`): counts, talent pools, extra thread; `per` `session`/`scene`/`rest`/`never`; `growth` by level; named, tally and track variants. Talent pools are `Pool`s with `character_id`. `test/models/talent_use_test.rb` checks every entry.
- **History** (`campaigns/:id/play_sessions`): sessions, with "Between sessions" stretches for rolls made outside any. **Journals** (`Journal` over `JournalPage`): per player per campaign, pages with an optional title, tied to no session, starred (`favorite`, the player's) first, then newest. The GM reads the player's pages while shared and adds pages of their own (`by_gm`, optionally `locked` so the player only reads them), which the GM always sees. Every player starts with an unlocked GM page, Character Secrets (`JournalPage.start_for!`). New page swaps a button for the form in the `journal_new` frame; a page's title opens it (`pages#show`) to read or edit.
- **Reset** (`Campaign::Reset`) deletes sessions, the log and roll calls (refunding spark); chat, pools and characters stay.
- **Suspense** is `campaigns.suspense`, GM-only to change, visible to all, never logged.
- Best moments were removed (2026-10-22): sharing them happens at the table, not in the app.

## Adventures

- **Planner vs table**: an `Adventure` is the plan, written in the Adventures section (`adventures_tab`, after Characters); a `Campaign` is the table that runs one. Running (`Adventure#run!`, `Adventure::Running`) makes a campaign from the overview (pitch, party, level, rules, paths; `players_make_characters = !pregens_only`) and copies the adventure in as **the campaign's own copy** (`campaign_id` set, unique), which is its prep. Edits to the original never reach a game in play. Running counts against the plan like any new campaign; over it, nothing is made.
- **Chapters and scenes**: an adventure's `flow` is **linear** (scenes in a loose order, numbered through the whole adventure) or **open** (scenes that could happen, in any order); switching keeps everything. A `SceneCollection` is shown as a **chapter** in both (`group_word`; in an open one, a heading like a place), a `ScenePlan` as a scene (title; optional `opening` to read aloud, notes, `story_question`, `crucible_keys` ≤3, `spotlight`). The plan never says "session": sessions are the table's (`PlaySession`). `Adventure#outline_sections` is the order: scenes in no chapter first, then each chapter's. The GM table's scene notes show the plan's opening and crucibles while its scene is on.
- **Who may**: `Adventure.editable_by(identity)` / `#editable_by?`: the owner of a standalone adventure, any GM of the campaign for its copy; players and strangers get 404. Controllers `include AdventureScoped` (sets `Current.campaign` for a copy; an archived campaign's plan is read-only). `identity.adventures.standalone` is the Adventures page; a copy's `identity` is nil once its owner's account is removed (`Identity::Removal` deletes their standalone ones).
- **Challenges** (`Challenge`): a pool planned in an adventure (`kind`, `size` or linked `phases` parsed by `Pool::Phases.parse`, `hidden`, `tick`) with its write-up (`ChallengeDetails`, shared with `Pool`: traits, moves, fail state; `shared/_challenge_fields` and `shared/_challenge_details`). A scene's (`scene_plan_id`) show in the GM table's scene notes while that scene is on; adventure-wide ones in its **Ready to place** fold (`@ready_challenges`, GM only). **Place** (`Challenge#place!`, `Campaigns::Challenges::PlacementsController`, `refuse_when_on_hold`) makes the pool once and keeps `pool_id`; deleting the pool nulls it, freeing it to place again. Running places adventure-wide `campaign` challenges at once, hidden. Removing a scene removes its challenges (placed pools stay).
- **Pre-gens** (`Character::Pregens`, `characters.adventure_id`; the UI never says "pre-gen": the editor's card is **Make Characters**, the sheet says "made for *X*"): characters written for a standalone adventure, owned by its owner, at no table, never up for grabs. Made with the normal character form (`new_character_path(adventure_id:)`), edited on the normal sheet pages (back links and Delete return to the adventure). Their rules come from the adventure as a table's would (`Character#table_rules`: `campaign || adventure`; `Adventure` answers `name`, `starting_level`, `path_allowed?`, `optional_rule?`). Not in play (`in_play?`), not seatable, no story ending or archiving. **List an identity's own characters with `.own`** (the Characters page does). Copying duplicates them for the new owner; running duplicates them into the campaign, held by the GM, up for grabs. A campaign's copy has none. A pre-gen or up-for-grabs character can carry a **secret** (`Character::Secret`, `characters.secret`, dropped from any other character): only its owner sees it (the Story card), copies, runs and snapshots carry it, the library shows it, and claiming moves it into the player's Character Secrets journal page (`deliver_secret_to!`) and off the sheet, since the table reads up-for-grabs sheets.
- **Spotlights** (`spotlights:` in `config/grimwild.yml`, `Grimwild.spotlight(key)`, `ScenePlan#spotlight_rule`): the rule a planned scene shows off; each has a `name`, `pages` (checked against the CE PDF) and a 2–4 line `summary` in our own words. The editor shows a chip on the scene; while the scene is on, the GM table's scene notes show **How this works** (`campaigns/tables/_spotlight`) with a link to the table's own action where there's one (`SpotlightsHelper#spotlight_action`). `ScenePlan` validates the key; `test/models/spotlight_test.rb` checks every entry.
- **GM moves** (`gm_moves:` in `config/grimwild.yml`, `Grimwild.gm_move(key)`, `ScenePlan#gm_moves`): up to 3 suggested moves a scene, each one of the book's eight (4 suspense, 4 impact, pg. 99–102, summaries in our words) with a note ≤120. Shown by `shared/_gm_moves` as purple chips (suspense filled, impact outlined) in the editor, the library and the GM table's scene notes. Copies, runs, snapshots and the official YAML seeds carry them.
- **Making a GM move** (the table's feed says it in one line, `RollsHelper#gm_move_line`: "**Build Up** used: Tibbs takes spark, and the GM takes suspense." then the note; the history keeps the chip) (`Campaign::GmMoves#make_gm_move!`, `Campaigns::GmMovesController`, the scene bar's **GM move** modal, or a suggested move's chip in the scene notes, which opens it with `move=` and `note=`): logged as a `Roll` of kind `move` (`stat` the key, `question` the note, `sides` who took spark), public unless the GM hides it. **Build Up** gives each character here spark (up to 2, `resting_characters`) and is never hidden; Build Up, **Clue In** and **Resolve** give the GM 1 suspense. The rest only log.
- **The library** (`/adventures/library`, `Adventures::LibraryController`, public, signed out too): every adventure in it is a `PublishedAdventure` (below), **official** ones first (Grimwilder's own: `official`, keyed by a readable `slug` like `drowned_bell` instead of `shared-<id>`), then those GMs shared. `Adventure::Library` (`official`, `shared`, `all`, `find`) gives each as an `Adventure::Blueprint` (the snapshot's shape: overview, `flow`, `groups` (chapters; older data's `sessions:` still read), `scenes` in no chapter, `challenges`, `pregens`), which reads, copies and runs them. A page shows all of it, GM notes included. Signed in: **Copy to my adventures** (`Blueprint#copy!(to:)` builds real records, credited, `source_key` the library key) and **Run it** (`Blueprint#run!(gm:)`: copies, runs that, then deletes the copy, so nothing's left in the GM's adventures).
- **Official adventures** start as `config/adventures/<key>.yml` (`Adventure::Official.seeds`): `bin/rails "library:import[admin@example.com]"` (`Adventure::Official.import!`) brings each one not yet in the library into that admin's adventures (uncredited, no `source_key`) and lists it as official version 1. From then on it lives in the database: the admin edits it in the editor and sends new versions, reviewed like any other, so **the YAML is only version 1 and test data** (the `drowned_bell` fixture loads it; `test/models/adventure_official_test.rb` imports, copies and runs every seed, so a talents.yml or crucible change that breaks one fails a test). Admins make any shared adventure official from its library page (**Make official**, a modal, `Admin::PublishedAdventures::OfficialsController`, `PublishedAdventure#make_official!(slug)`; the slug is for good, since links and copies keep it). One an admin owns is credited "“X” by Grimwilder" (`by_grimwilder?`); a GM's keeps its author's credit and CC BY 4.0. Pre-gens in YAML are `Character` attribute hashes (quote a look with a comma in it). The starter, **The Drowned Bell**, is a tutorial for a new GM and players: chapter 1 (one session) the essentials, chapter 2 (another) the deeper rules, 12 scenes, each but the setup scene teaching one spotlight rule, with notes as steps that name the app's buttons and a **Say:** line explaining the rule out loud; five level 1 characters with every talent pick made and a secret each.
- **Sharing** (`Adventure::Publishing`, `PublishedAdventure`): the owner of a standalone adventure sends it from the editor's **Share in the library** card, agreeing to **CC BY 4.0** each time; it goes as a frozen `snapshot` into `pending_data`, and is listed only when an admin approves it (`approve!` moves it to `data`, replacing the listed version). Later edits change nothing until sent again. Each send is the next version (`versions_count`, its number in the snapshot as `version`; `listed_version`, `pending_version`, `Blueprint#version`). Admins do it all on the adventure's **library page** (a status line, `adventures/library/_admin`, and Review, Make official and Take down beside Run it and Copy; they can open one that isn't listed, reading the waiting version or `version=listed`): **Review** (a modal, `Admin::PublishedAdventures::ReviewsController`, `PublishedAdventure#review!`: approve with an optional comment, or decline, which needs one; `review_decision` says which, so the author sees a decline as one even while an older version stays listed), **Take down** (a modal, `hide!`), and a **Reports** tab to dismiss each. Modal forms that submit within the modal, so errors show there, use `data-modal-submit`: once saved, the modal closes and the page they're redirected to is shown from the response (`frame_modal_controller.js#fetched`; requests for the `modal` frame get the whole layout, `ApplicationController`). `data-modal-stay` instead moves on to the next modal step (a montage back to ending the scene). Library keys are `shared-<id>` (an official one's, its slug); credit "“X” by Name (CC BY 4.0)". Deleting the adventure or the account takes it out of the library; copies people made stay. **Reports** (`LibraryReport`): anyone signed in but the author, rate-limited, into Admin › Library.
- **Usage**: `Adventure::Library.usage(keys)` counts campaigns (runs) and standalone adventures (copies) by `source_key`, which copies keep, so copies of copies count; deleted ones don't. No counter columns.
- **Copy** (`Adventure#copy!`, `Adventure::Copying`): deep (sessions, scenes, challenges none placed, and pre-gens), nothing played, `source_adventure`, and a `credit` ("Based on “X” by Name") kept from the source if it has one. The campaign page shows a run campaign's credit.
- **Quick outline** (`Adventure::Outline`, `outline#edit`): `# ` lines are chapters, other lines scenes under them (list markers dropped); saving adds what's new by title and never deletes or moves.
- **The editor** (`adventures#show`) is tabs (`adventures/_tabs`, folding into a select when they don't fit on one line, `plan_tabs_controller.js`): **Overview** (default; with Share in the library), **Characters** (pre-gens; not a campaign's copy), **Chapters** (`adventures/_arrange`: order of chapters and their scenes, Move to, Add a chapter, and the campaign's pools, the adventure-wide challenges), then one tab per chapter (`group=<id>`, or `group=none` for scenes in none). A chapter's tab lists its scenes as always-open cards with ↑/↓ (`ScenePlan#move!`, within the chapter). `AdventuresHelper#plan_path(adventure, record)` is the tab a record lives on; redirect there. A campaign's copy keeps played scenes in place, marked; only its title, summary and flow edit there (the rest is the campaign's settings). The library's page uses the same tabs (`chapter=<n>`), with the pools on its Overview.
- The migration that made adventures (`20261216160000`) keeps aside which session each scene is in: SQLite rebuilds tables to change columns, and dropping the old `scene_collections` fires `scene_plans`' ON DELETE SET NULL, since foreign keys can't be turned off inside a migration's transaction. **Do the same in any migration that rebuilds a table other tables point at with `on_delete`.**

## Schedules

`Campaign::Schedule` holds a rule (weekly every N weeks or monthly by weekday, a time and IANA zone); dates are computed (`rule_dates`, `upcoming`, `next_game`), never stored. `GameDate` stores only exceptions (`skipped`, `moved`) and `extra` dates. Times are built in the schedule's zone so DST keeps 7pm at 7pm; `game_time_tag` renders them and `local_time_controller.js` rewrites them for other zones. Changing the rule drops exceptions no longer on it. Hidden when archived or on hold.

## Accounts, campaigns and tenancy

- **Passwordless**, modelled on Fizzy: `Identity` (by email), `Session` (signed http-only cookie, 6-hour `LIFETIME`), `MagicLink` (6-char code, 15 minutes, single use, keyed by email so asking never creates an account, redeemable only in the browser with the `pending_authentication` cookie; shown on the page in development), `Passkey` (discoverable WebAuthn; challenges in the Rails session; `APP_ORIGIN` must match production's origin).
- **Tenancy = shared database + `campaign_id`** (not activerecord-tenanted). Campaign controllers `include CampaignScoped`, which loads the campaign *through* `Current.identity.memberships` (non-members get 404); `require_gm` for GM actions. New campaign-owned models `belongs_to :campaign` and are always queried through `Current.campaign`. `Membership` is `gm`/`player`; a campaign always keeps a GM.
- Join via `/join/:code` (12 random base58 chars), which the GM can reset or turn off. GMs can remove or block players (`Campaign::Blocking`).
- **Plans** (`config/plans.yml`, `Plan`, `Identity::Plans`): limits on campaigns run and played. **`Identity#apply_plan!` is the only way a plan changes**; it holds GM seats past the limit (**on hold**, `Campaign::Hold`): readable, chat works, but no play (`Campaign#playable?`, `refuse_new_play`, `refuse_play!`, `refuse_when_on_hold`). Tester accounts must never be downgraded by a future Stripe webhook.
- **Archived** campaigns (`Campaign::Archive`) are read-only: `refuse_when_archived` on non-GETs, models refuse new rolls/messages/roll calls, `Character#in_play?` gates sheet actions (character controllers use `refuse_when_campaign_archived`). Not while a session is open.
- **Sign-ups** follow `ALLOW_SIGNUPS` (`config.x.signups_open`). Closed, only existing accounts or holders of a working invite link get a code; others can leave their email on `/interest`. Tests flip `Rails.configuration.x.signups_open` and restore it in teardown.
- **Rate limits** (`rate_limit`, Solid Cache, real IP via `cloudflare-rails`) on codes, sign-ins, passkey challenges and the interest form. Tests use a null cache.
- **Layout** (`identities.layout`, `Identity::LAYOUTS`, prefixed enum: `layout_compact?`): the profile's Layout on big screens setting, saved alone by `Profiles::LayoutsController`. The layout writes it on `<body data-layout>`; **compact** folds the table chat into a bar along the bottom on laptop-sized and wider screens, **classic** keeps the rail. Phones always stack, whichever is picked.
- Controllers opt in with `require_authentication`; sign-in pages use `require_unauthenticated_access`. The public tools stay public.
- The home page is marketing (`pages/home`); `pages/_cta` adapts to signed-in and sign-up state. Keep its claims true when features or plans change.
- Tests: `sign_in_as(identity)` goes through the real code flow; passkey tests use `WebAuthn::FakeClient.new("http://www.example.com")`.

## Admin

`identities.admin` is set only from the console (`bin/kamal console`). `/admin` (`Admin::BaseController`; 404 for non-admins) has Stats, Accounts (plans via `apply_plan!`), Library (the shared adventures that need a look, a version waiting or open reports, each linking to its library page; badge counting both), Interested (the nav's badge counts `Interest.waiting`, those with no account yet) and Campaigns (overview, plus Delete for everyone), searchable (`AdminSearch`) and paged with pagy. Admins get no way into campaigns they aren't in. Last sign-in is `identities.last_signed_in_at` (not `sessions`, which sign-out deletes). **Removing an account** (`Identity::Removal`) deletes campaigns it's alone in and refuses while it's a campaign's only GM; its rolls, chat, roll calls and polls stay with `identity_id` nil (`OutlivesItsAccount` reads them as `Identity.removed`), and whispers to it are deleted. **Welcome emails** (`Interest#welcome!`, `WelcomeMailer`) go once (`interests.welcomed_at`) when an interest's email gets an account, on creation and in an hourly `Interest.welcome_all` sweep.

## Pools

`Pool` belongs to a campaign: `kind`, `starting_size` 1–20, `size`, `hidden`, the last roll, linked `phases`, `tick`. Rolled **on the server** (`Pool#roll!`, mirroring `rollPool`). A pool can be written up as a challenge (`ChallengeDetails`: `traits` ≤2, `moves` ≤3, `fail_state`, pg. 105), set on the pool form or the card's ⋯ menu, or carried over from a planned `Challenge`, and shown only on the GM table's pool card. Members roll and push what they can see; the GM adds, resets, hides and deletes; players get 404 for hidden pools. Dropping 1d first: `Pool#drops_first_for?(gm:)`. Live via `broadcasts_refreshes_to [campaign, :pools]` and morph refreshes, so each viewer refetches with their own permissions and hidden pools never leak.

## Crucibles

Data in `config/crucibles.yml` (97 crucibles, 152 tables), read by a plain `Crucible` class (`Crucible::Table` Data objects; reloaded each request outside production). Tables may be 6×6, narrower (`Crucible::WIDTHS`) or d8 (`Table#d8?`). Rolling is client-side and public (`crucible_controller.js`). When adding tables, check cell boundaries against the source; `test/models/crucible_test.rb` enforces shape and spot-checks hand-transcribed tables. The CE text is the source from now on; heritage, eldritch mutations and monster crucibles still come from Preview 6.

## Monsters

Data in `config/monsters.yml` (90 blocks, CE Chapter 5, pg. 146–172) and `config/monster_roles.yml` (the combat kit's 4 tiers and 10 roles, pg. 110–112), read by plain classes like `Crucible`: `Monster` (`all`, `find`, `find_by` (nil for an unknown or blank key), `grouped`: the book's categories first, then the rest by letter), `Monster::Role` (strengths, weakness, moves, a d6 suspense table) and `Monster::Tier` (the book's pool-size examples, not rules). Extracted by script from the PDF's text layer (`docs/design/monsters/`, gitignored): check a block against the page before trusting it. Palettes are three colour words, or one phrase (Doppelganger, Mephit); only the Balor has a `scene`. `test/models/monster_test.rb` checks every block and guards against the PDF's U+0002 hyphenation marks. **Pages** (`MonstersController`, public like the crucibles, at `/bestiary`): the index (sections from `grouped`, searched and narrowed by role with `catalog_filter_controller.js`, which the crucibles list shares: `data-search` on each card, an optional facet select matched against `data-facet`), a monster's page (its block, its table's crucible embedded in a lazy `crucible` frame where there is one, and its role via `monsters/_role`), and `/bestiary/roles` (tiers, then the ten roles, anchored `#role-<key>`). It's in `TOOLKIT_NAV`, the home page's free tools, the crucibles' Monsters heading and the sitemap. **As challenges**: the challenge form and the GM table's **New pool** for a task pool (New pool is a menu of `Pool::KINDS`, each opening `pools#new?kind=` in the modal, submitting within it; only a task pool's form has the picker, linked phases and challenge details, `Pool::TICKABLE` kinds offer Tick pool, and the dice presets are `size_presets_controller.js`, not herb state, which no modal page uses) start with **From the bestiary** (`shared/_bestiary_picker`, `bestiary_picker_controller.js` on the form): choosing a monster fetches `/bestiary/:key.json` and fills in the name, type, dice (from the tier's `dice:` in `monster_roles.yml`, the book's examples), moves, and traits from tickboxes (up to `TRAIT_COUNT`). It only overwrites a text field that's empty or still holds what it put there. The form saves `monster_key` (on `challenges` and `pools`, in `ChallengeDetails#monster`, nil for an unknown key), only a link: the challenge's own traits and moves stay the truth, so published snapshots never change with `monsters.yml`. The key goes with copies, snapshots, blueprints and placing (`to_pool_attributes`). With no monster, a **role** and a tier build a foe like goblins (pg. 110): the role's moves, and its two strengths as traits with its weakness offered as a third tickbox (each role option carries them as data attributes). Choosing a monster sets the role to its usual one. The form saves `role_key` beside `monster_key`, also only a link, carried the same way; `ChallengeDetails#role` is the role's, else the monster's usual one. A pool with either shows a GM-only fold on its card: a monster's goals and senses, or a role's strengths and weakness, then the role's suspense table and a link.

## Characters

- Owned by an identity, optionally seated in one of the owner's campaigns (`Character::Seating`). Owners edit; members of that campaign read; others get 404 (`Character.visible_to`). **`tended_by?`** (owner or the campaign's GM) may change harm, marks, conditions, talent uses, choices and re-skins; GM changes are logged and refresh the owner's sheet.
- Book lists live in `config/grimwild.yml`, read through `Grimwild`. JSON detail columns are cleaned and capped by model setters, which accept Rails' `{"0"=>…}` hashes. Stats total 8 on create (3 at level 0).
- **Status** (`active`/`fallen`/`retired`, `Character::Farewell`) and **archived** (`Character::Archive`, housekeeping) take characters out of play. **Up for grabs** (`Character::Claiming`): GM-made characters any player can claim (`with_lock`). Query the party as `campaign.characters.played.active`.
- **Path titles**: `path_title` is the player's own name for their path (Woodmen for a Ranger), set by the form's "Call your path something else" box (`rename_path`; unticked, the name goes). Show the path with `path_label(character)` (the book's path on hover); rules and talents always use `path`.
- **Copies** (`Character#duplicate(identity:, campaign:, adventure:, up_for_grabs:)`, `Character::Duplicating`): the sheet, items and arcana, with fresh play state and bonds by name only; keeps level and stats past the new-character rules. Every `characters` column must be in `COPIED` or `RESET` (a test checks), so **classify each new column there**.
- `Character::Damage` (marks, harm, conditions as `{ "name", "lasts" }`, vex, `damage_thorns`, `take_mark`), `Character::Advancement` (XP, max level 7). `changed_by` records who changed harm.
- **Compact sheet**: `.sheet__play` (the stats 2×2 beside harm, vex and conditions) and `.sheet__columns` (talents | the table's pools, journal and arcana, then Who and Story, Story last by CSS `order`), placed by grid at 64rem and up in Compact; `display: contents` otherwise, and the markup keeps the classic order (talents first), so classic is unchanged.
- The sheet (`characters#show`) is a size container; quick changes are `button_to` PATCHes with `quick: 1` and morph refreshes. Every card but the stats and harm is a `<details class="sheet-fold">` remembered by `details_memory_controller.js`.
- **Who** (backgrounds, traits, desires, features, gear) and **Story** (bonds, arcs, notes) edit in their own cards through turbo frames, on their own paths: `Characters::ProfilesController` and `Characters::StoriesController`, each permitting only its `FIELDS`. `characters#update` permits neither; only `create` takes them. The form fields are shared partials in `characters/fields/`.
- Arcana (`Arcanum`, irregular inflection; `Character::Arcana`) get power pools sized by tier, refreshed by `refresh_arcana_pools!`.
- Important items (`Item`, `Character::Items`): a name and a description, no other mechanics, in the same sheet card as the arcana (`characters/_arcana`, titled Arcana and items); `Characters::ItemsController` for those who tend the character.
- Arcana and items fold like talent cards, with no ⋯ menu: their buttons (count, Use it up, Edit, Remove) sit along the bottom. Either may be `counted` (`Countable`, `quantity` 0–999), counted one at a time by − and + (`characters/_count`, `Characters::ArcanaCountsController`, `Characters::ItemCountsController`).

## Talents

- Catalog in `config/talents.yml` (`Talent`, `Talent::Group`, Data classes): 18 paths, background/heritage and legacy talents. Keys are slugged names unless the YAML sets `key:` (none do now). Prohibitions and "[X Only]" go through `Talent#prohibited_for?`, checked only for new picks.
- `talent_keys` are capped by level (`talents_fit_level`, validated only when talents or level change, so old over-cap sheets still save). Eldritch talents (Pact) are a separate list. Optional rules: Level 0, stat progression, legacy cores.
- Every talent has our own `summary:` (≤100 chars, not book text). Mechanics are declared in YAML and each has a test checking every entry: `uses:`, `rolls:` (`Talent::Roll`), `bonuses:` (`Talent::Bonus`; use `only:`, not `on:`, which YAML reads as `true`), `follow_ups:`, `choices:` (`Talent::Choice`, `Character::TalentChoices`; options must appear in the talent text), `arcana:`, `makes:`, `state:`.
- Re-skins (`Character::TalentSkins`, `SkinnedTalent`) change name, summary and text only; mechanics stay. The card's ⋯ is a short list (Choose…, Name your pools…, Re-skin…, Remove talent): each form opens in the modal (`talent_skins#edit`, `talent_pool_names#edit`).
- **Pool names** (`nameable: true` on a pool use, `Character::PoolNames`, `characters.pool_names` keyed by the use's id): Channel Divinity's rites, which the book treats as touchstones. The pool reads "Odo: Dawnfire (major rite)" (`talent_pool_name`, used by `refresh_talent_pools!`), renamed at once when saved. A talent's live pools (and those it made) sit under its card, outside the fold; only the "ready at the first session" previews are inside.
- The PDF extraction left U+0002 hyphenation characters once; a test guards against them.

## Design system (night-table)

- **Dark only.** Every color, font and radius is a custom property in `:root` in `application.css`; components use only the variables. Fonts are self-hosted (Spectral, IBM Plex Sans, IBM Plex Mono); no Google Fonts.
- Body 15px/1.5. Every button and input is at least `--tap` (44px). Icons are inline SVGs from `icon(:name)`, never emoji or glyphs; icon-only buttons need an `aria-label`.
- Result colors `--perfect`, `--messy`, `--grim`, `--disaster`: **always show the word next to the color.** Spark amber circles, thread blue diamonds, suspense purple diamonds.
- One `.button--primary` (ember) per area; `.button` outline, `.button--ghost` text. BEM-style class names. Layout `.fluid` > `.fluid__main` + `.fluid__rail`; 16px gutter, no horizontal scroll at 390px.
- **Shared partials** (`app/views/shared`): `_die`, `_roll_result`, `_pool_track`, `_pips`, `_segmented` (radios, not `aria-pressed`), `_tally`, `_stepper`, `_card`, `_close_button`, `_popover_head`, `_confirm`, `_toasts`, `_frame_modal`. Broadcast-rendered partials must not use `Current`.
- **Selects** are redrawn by `selects_controller.js`; the native select stays the truth, so write selects as usual (`data-native` to opt out).
- **Confirmations**: write `form: { data: { turbo_confirm: "…" } }`; `shared/_confirm` handles it.
- **Modals**: link with `data: { turbo_frame: "modal" }` to a page wrapping its content in `turbo_frame_tag "modal"`; its forms target `_top`.
- **Toasts**, no flash banners: `notice:` is a neutral toast; `alert:`, 422 re-renders and unrescued `RecordInvalid` are grim-red failure toasts (`ApplicationController#not_saved`).
- Every popover and modal has a title and a ✕, except the header's tab menus (Tools, My characters), which close from their tab or a click outside. Lists that grow end with a dashed "Create new …" card (`.add-card`), no + glyph.
- Text boxes with the book's words use `type_or_select` placeholders. Show list words with `title_case` (never Rails' `titleize`, which turns hyphens into spaces); stored values stay lowercase.
- Accessibility: skip link, `:focus-visible` outlines, `aria-live` on changing results, `prefers-reduced-motion`.

## Roadmap

**Set aside**: RSVPs and game-day reminder emails (`docs/design/holds-and-schedules/BRIEF.md` part 4); payments (Stripe prices in `plans.yml`, Checkout, Customer Portal, a webhook that moves accounts only between Free and paid, never touching Tester).

**Not modelled** (the book gives no rules): Wild Shape's and the Vassal's per-form details, the vassal's thematic path aspect; Augury's omens on others' open roll calls; using talent picks in the roll setup; the hex flowers and the lich's spell list.

**Decided**: no sharing a roll without an account; Sorcery's twist is one open pick; the quarry die is an after-roll follow-up on action rolls only.

The repo is open source under O'Saasy (`LICENSE.md`).

## Production

- **Image**: Docker Hardened Images with **no shell, no package manager and no `/usr/bin/env`**. `bin/docker-entrypoint` is Ruby and runs `db:prepare`; run commands as `ruby bin/rails …` inside a container (`docker run image bin/rails …` goes through the entrypoint and is fine). `BUNDLE_VERSION=system`. jemalloc and zoneinfo are copied from the build stage; there's no libvips, so images are never transformed (`variant_processor = :disabled`). Runs as uid 1000. Keep the Ruby version in `mise.toml`, the `RUBY_VERSION` build arg and `ruby-version` in `deploy.yml` together.
- **Live** at https://grimwilder.com (`www.` redirects). `bin/kamal deploy|console|logs` from the Mac need secrets from 1Password; the server address and secrets never go in the repo. `APP_VERSION`/`APP_REVISION` are baked into the image and shown in /admin.
- SQLite lives in the `grimwilder_storage` volume, with nightly `DatabaseSnapshot`s. Mail goes through an SMTP provider (name it only that way in docs). `ErrorNotifier` emails server errors and failed jobs when `ERROR_EMAIL_TO` is set.
- Server setup and operations notes are kept locally, outside the repo, in `docs/ops/production-server.md`.

## Search engines and link previews

`layouts/_meta` writes description, canonical, Open Graph and Twitter tags; pages set `content_for :description`/`:title`. The preview image (`app/assets/images/og-image.png`) is our own, **never the book's art**. Invite-link previews show only the campaign name and GM. `public/robots.txt` disallows signed-in areas and `/join/` (allowing `/adventures/library` under `/adventures`); `/sitemap.xml` lists the public tools, crucibles and the library's adventures.

## Licensing (must keep)

- The footer must credit *Grimwild* by J. D. Maxwell (Oddity Press) under **CC BY 4.0**, say the site is unofficial and not endorsed, and note the CE text is CC0.
- **Do not** reuse the book's Canva graphic assets or Per Janke's illustrations.
- Quote the book's text only as much as a tool needs.

## Agent working notes

- The user develops on macOS and runs the app there.
- Sandboxes may not be able to `bundle install` (rubygems.org blocked, old Ruby). If Rails won't boot, still run the Herb linter and the Node tests, and say plainly that the Rails tests weren't run.
- Useful npm packages: `@herb-tools/linter@0.11.0`, and `reactionview@0.6.0` (its source shows the client API).
