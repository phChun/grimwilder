# Changelog

What changed in Grimwilder, one entry per merged pull request, grouped by the day it merged (UTC), newest first.


## 2026-12-27

- **Print a character**: Print in the sheet's ⋯ menu opens a landscape page laid out like the book's character sheets, filled in with stats, harm, spark, talents and their boxes, traits, bonds and XP, with arcana, items and notes on a second page. ([#167](https://github.com/phChun/grimwilder/pull/167))
- **Pick a scene before you start it**: in Start scene, clicking a card shows that scene in full beside the grid, with Start this scene there, so a stray click no longer starts a scene. ([#166](https://github.com/phChun/grimwilder/pull/166))
- **Undo start**: a scene started by mistake can be taken back from the scene bar until anything happens in it, and picked again. ([#166](https://github.com/phChun/grimwilder/pull/166))
- **Play a scene again**: played scenes stay in Start scene, marked, to play again. ([#166](https://github.com/phChun/grimwilder/pull/166))

## 2026-12-21

- **GIFs from KLIPY**: the chat's GIFs now come from KLIPY instead of GIPHY, free without a search limit; searches go through Grimwilder, so KLIPY never sees who's searching, and the box reads Search KLIPY. ([#161](https://github.com/phChun/grimwilder/pull/161))
- **What's new**: after an update, the next page you open shows what's changed, once, in a popup; it's always at What's new, at the bottom of every page. ([#160](https://github.com/phChun/grimwilder/pull/160))
- **GIFs in the table chat**: a GIF button beside Send searches GIPHY (rated G or PG) and sends the one you pick into Story, Table talk or a private chat, with or without words. GMs can turn GIFs off for their table in settings. ([#159](https://github.com/phChun/grimwilder/pull/159))
- **Talent pools are always to hand**: a talent's pools, like Wild Shape or a cleric's rites, now show under its card on the sheet, folded or not, with their Roll buttons. ([#158](https://github.com/phChun/grimwilder/pull/158))
- **Name your rites**: a cleric names their major and minor rites from Channel Divinity's ⋯, and the pools carry the names at the table ("Dawnfire (major rite)"). ([#158](https://github.com/phChun/grimwilder/pull/158))
- **Roomier talent options**: re-skinning a talent and naming its pools open in their own windows instead of a crowded menu. ([#158](https://github.com/phChun/grimwilder/pull/158))
- **Roll dice in the classic layout**: with the chat showing Dice, a Roll dice button sits where you'd type, for any dice against any thorns. ([#158](https://github.com/phChun/grimwilder/pull/158))
- **Private chats in one place**: the chat bar has a single Private button for every private conversation, with one unread count, and the conversations are listed beside the chat to switch between, so a big table no longer crowds the bar. ([#158](https://github.com/phChun/grimwilder/pull/158))
- **Deleting a chat line from a menu**: the hard-to-see ✕ is now a ⋯ after the time that opens Delete, and the chat keeps clear of its scrollbar. ([#158](https://github.com/phChun/grimwilder/pull/158))
- **A journal for each character**: every character at a table now keeps its own journal, a GM's own characters included, with Character Secrets from the start. Players with more than one character get one each, and a journal goes with its character when someone else takes it. The chat bar's Journal opens the journal of the sheet you're on. ([#158](https://github.com/phChun/grimwilder/pull/158))
- **A tidier Compact sheet**: what looms sits above the talents, and the journal lives in the chat bar instead of a card. ([#158](https://github.com/phChun/grimwilder/pull/158))
- **Picks to make stand out**: on the GM table's party cards, a red alert beside a character's name counts what they still have to pick; click it for the list. ([#158](https://github.com/phChun/grimwilder/pull/158))
- **GM moves read as one line in the table chat**: "Build Up used: Tibbs takes spark, and the GM takes suspense." with the GM's note after it. ([#157](https://github.com/phChun/grimwilder/pull/157))
- **Layout on big screens**: the profile has a Layout setting for laptop-sized and wider screens. Classic keeps the table chat in its own column; Compact will give the page the whole width and fold the chat into a bar along the bottom. Phones keep the usual layout either way. ([#157](https://github.com/phChun/grimwilder/pull/157))
- **The chat bar**: with Compact picked, on a laptop-sized or wider screen the GM table, character sheets and the campaign page take the whole width, and the table chat waits in a bar along the bottom: a count of unread lines and the newest one, buttons for Story, Table talk and Dice (each with its own unread count, and each opening the chat on that view or, clicked again, folding it), and the chat's tools. Dice is the log, so it has no message box. Click the bar to open the chat over the page: the history, the message box, and who you're speaking as in a column beside them when there's a choice. It stays as you left it from page to page. Each private conversation has a face beside Show, with its own count and a dot for whether they're here: click one to open that conversation. Open, chat lines take at most 60% of the width and rolls fill it; a view with nothing in it says so ("No whispers yet."). Hover over an icon in the bar to see what it does. ([#157](https://github.com/phChun/grimwilder/pull/157))
- **Dice for everyone, journals and sharing in the chat bar**: in the Compact layout, the chat bar has Dice for anyone at the table: a custom roll of up to 6d against up to 4 thorns, read like a story roll and logged as one (it can be kept to you and the GM). Journal opens a drawer with your pages; for the GM, Journals has each player's. The GM's bar also has Share a file and Poll. ([#157](https://github.com/phChun/grimwilder/pull/157))
- **Swap characters from the chat bar**: in the Compact layout, a player with more than one character at a table, or a GM who plays one, has Playing at the left of the bar: a face for each character (and the GM table, for the GM) that opens its sheet, and the chat speaks as whoever's sheet you're on. A GM can now speak in character as their own characters: picking one opens its sheet, the player view, where the chat speaks as them and the GM's tools step aside. ([#157](https://github.com/phChun/grimwilder/pull/157))
- **A roomier GM table in Compact**: with the chat in the bar, the GM table lays out in three columns: the party, the pools and crucible, and the scene's notes with Coming up. The scene bar groups Story roll, Montage, Quarrel and GM move, then suspense, then the scene and session, with End session in red. Share a file and Poll live in the chat bar, so the table keeps only a Polls fold for the answers. ([#157](https://github.com/phChun/grimwilder/pull/157))
- **A roomier character sheet in Compact**: the stats sit two by two beside harm, vex and conditions, then two columns: the talents, and beside them the table's pools, journal and arcana with who the character is and their story. ([#157](https://github.com/phChun/grimwilder/pull/157))


## 2026-12-18

- **Feedback on GitHub**: signed in, the footer says where to send feedback or report a problem: open a GitHub issue. ([#155](https://github.com/phChun/grimwilder/pull/155))
- **Foes from a role and a tier**: for goblins, bandits or any foe that isn't in the bestiary, From the bestiary builds a challenge from a role and a tier alone. Its strengths become traits, with its weakness offered too, and its moves fill the moves. On the GM table, the pool's fold shows the role's strengths, weakness and what it does with suspense. New pool is now a menu of the pool types: each opens its own form with only what that type needs, and a task pool's, for a foe or challenge, has From the bestiary and its challenge details side by side. ([#154](https://github.com/phChun/grimwilder/pull/154))
- **Monsters as challenges**: the challenge and pool forms start with From the bestiary. Pick a monster and a tier, and the name, dice, traits and moves fill themselves in, ready to change before saving. On the GM table, a pool made from a monster has a fold, for the GM only, with its goals, senses and what its role does with suspense. ([#153](https://github.com/phChun/grimwilder/pull/153))
- **The bestiary**: every monster in the book, free at /bestiary, in the book's categories and then A–Z, searchable and filtered by role. Each monster's page has its traits, moves, goals, senses and palette, rolls its table where it's a crucible, and shows its role's strengths, moves and what it does with suspense. A roles and tiers page lays out the combat kit. ([#152](https://github.com/phChun/grimwilder/pull/152))
- **The bestiary's monsters**: Grimwild's 90 monsters and the combat kit's tiers and roles are in, checked against the book, ready for the bestiary pages. ([#151](https://github.com/phChun/grimwilder/pull/151))
- **The Drowned Bell, rewritten as a tutorial**: the first session teaches the essentials one scene at a time, starting with a setup scene; the second goes deeper. Each scene is a step-by-step script for the GM: what it teaches, what to read out to explain the rule, which button to press, examples, what to do if the table gets stuck, and when to move on. Each chapter ends with a cheat sheet. The five characters start at level 1 with every choice made, and each has a secret. ([#150](https://github.com/phChun/grimwilder/pull/150))

## 2026-12-17

- **GM moves at the table**: a GM move button on the GM table picks one of the book's eight moves and puts it in the table's log, with a note. Build Up gives everyone here spark and the GM suspense; Clue In and Resolve give the GM suspense. A scene's suggested moves open it with the move picked. Players see moves unless the GM hides one. ([#149](https://github.com/phChun/grimwilder/pull/149))
- **Modals close cleanly**: after saving a review, a take-down or a GM move, the modal closes and the page behind it updates, styled as it should be. ([#149](https://github.com/phChun/grimwilder/pull/149))
- **Copy for an AI is gone**: the GM table's Copy for an AI button, and the Markdown export behind it, are removed. ([#149](https://github.com/phChun/grimwilder/pull/149))
- **Edit Adventure**: the GM table's Plan button, and the campaign's ⋯ menu entry, now say Edit Adventure. ([#145](https://github.com/phChun/grimwilder/pull/145))
- **Start a scene in one click**: Start scene shows your planned scenes as a grid of cards by chapter, the chapter in progress first; click one to start it. Type a title under them to start one you didn't plan. ([#145](https://github.com/phChun/grimwilder/pull/145))
- **Roomier confirmations**: the "Are you sure?" box is wider, with the question as its title and anything after it underneath. ([#144](https://github.com/phChun/grimwilder/pull/144))
- **Share in the library's buttons sit together**: sending, withdrawing and taking an adventure out are a row of small buttons. ([#144](https://github.com/phChun/grimwilder/pull/144))
- **Secrets for ready-made characters**: give a character made for an adventure, or one up for grabs, a secret. Only you see it; the player who picks the character finds it in their Character Secrets journal page. ([#144](https://github.com/phChun/grimwilder/pull/144))
- **Grimwilder's own adventures are ordinary shared ones**: The Drowned Bell and any to come live in the library like a GM's, owned by an admin, so they get version numbers, review and reports, and are revised in the editor. ([#143](https://github.com/phChun/grimwilder/pull/143))
- **Make an adventure official**: admins can make any shared adventure one of Grimwilder's own from its library page, listed first under From Grimwilder at an address of its own. A GM's keeps its author's credit. ([#143](https://github.com/phChun/grimwilder/pull/143))
- **The Drowned Bell's characters look right**: Garrick's "a broad, scarred back" is one feature again, not two. ([#143](https://github.com/phChun/grimwilder/pull/143))
- **Version numbers on shared adventures**: each time an author sends their adventure to the library it's the next version, shown on its library page, in the review and on the author's sharing card, so it's clear what changed hands. ([#142](https://github.com/phChun/grimwilder/pull/142))
- **Characters in full in the library**: a library adventure's Characters tab, and the admin review, show each one's stats, backgrounds and wises, traits, desires, talents, look, gear, arcs and bonds. ([#142](https://github.com/phChun/grimwilder/pull/142))
- **Modal errors stay in the modal**: a review that can't be sent says why in the modal, instead of reloading the page behind it. ([#142](https://github.com/phChun/grimwilder/pull/142))
- **Reviewing shared adventures on their library page**: admins review a waiting version in one modal (approve, with an optional comment, or decline, which needs one), take an adventure down from a modal, and read its reports in a Reports tab. Admin › Library lists only what needs a look. ([#142](https://github.com/phChun/grimwilder/pull/142))
- **Linear or open adventures**: an adventure's scenes run in a loose order, numbered, or are scenes that could happen in any order. Plans are in chapters, not sessions, since a session at the table can cover any number of scenes. ([#142](https://github.com/phChun/grimwilder/pull/142))
- **The adventure editor in tabs**: Overview, Characters, Chapters (the order of everything, and the campaign's pools), then a tab for each chapter, with its scenes as cards you move up and down. On a phone the tabs become a menu. ([#142](https://github.com/phChun/grimwilder/pull/142))
- **Library adventures in tabs**: each library adventure reads in the same tabs, a chapter at a time. ([#142](https://github.com/phChun/grimwilder/pull/142))
- **Suggested GM moves**: give a planned scene up to three GM moves to reach for, like Foreshadow or Hit Hard, with a note on how each plays there. They show in purple in the plan, in the library, and at the GM table while the scene is on. *The Drowned Bell* suggests a few. ([#142](https://github.com/phChun/grimwilder/pull/142))
- **Level 0 no longer loses your overview**: choosing "starts at level 0" for an adventure or campaign turns on the Level 0 rule, instead of refusing the whole form. ([#141](https://github.com/phChun/grimwilder/pull/141))
- **Toasts stand out**: failures are bolder and red with a warning icon, and stay until you close them; news has an ember edge. ([#141](https://github.com/phChun/grimwilder/pull/141))
- **Credit on the campaign page**: a campaign run from a library adventure says where it came from, linked to its library page. ([#141](https://github.com/phChun/grimwilder/pull/141))
- **Share your adventures**: send one of your adventures to the library under CC BY 4.0. Once an admin approves it, anyone can read, run or copy it, credited to you; send edits again whenever you like. Anyone signed in can report one that shouldn't be there. ([#141](https://github.com/phChun/grimwilder/pull/141))
- **See how often an adventure is used**: library cards and pages show how many tables have run each adventure and how often it's been copied. ([#141](https://github.com/phChun/grimwilder/pull/141))
- **The adventure library**: under Adventures, a library of ready-to-run adventures that anyone can read, signed in or not. Run one to start a campaign, or copy it to your adventures and make it your own. ([#140](https://github.com/phChun/grimwilder/pull/140))
- **The Drowned Bell**: Grimwilder's starter adventure for 3–5 players, two sessions that teach Grimwild one rule per scene, with five ready-made characters starting at level 0. ([#140](https://github.com/phChun/grimwilder/pull/140))
- **Spotlights**: give a planned scene a rule to show off, such as montages, pools or quarrels. While it's on, the GM table explains the rule in a few lines with the book's pages, and links straight to the montage, quarrel or story roll it's about. ([#139](https://github.com/phChun/grimwilder/pull/139))
- **Make characters for an adventure**: in an adventure's Make Characters card, create ready-to-play characters with the usual character form, under its rules (a level 0 start, the paths it allows). They stay out of your Characters page; running the adventure puts them at the new table, up for grabs, for players to pick. ([#137](https://github.com/phChun/grimwilder/pull/137))
- **Challenges in the plan**: give a scene its challenges (a pool's dice or linked phases, with traits, moves and a fail state), or give the whole adventure some. While that scene is on, the GM table lists them with Place, which puts the pool on the table; the adventure's own ones wait under Ready to place, and running an adventure puts its campaign pools on the table, hidden. ([#136](https://github.com/phChun/grimwilder/pull/136))
- **Adventures**: a new Adventures tab to plan a game apart from any table: sessions of scenes, each scene with an opening to read aloud, notes, a story roll question and up to three crucibles. Paste a whole plan as an outline, make a copy, or press Run it to start a campaign with the plan as its prep. ([#135](https://github.com/phChun/grimwilder/pull/135))
- **Scene prep is now the Plan**: on the GM table, Scene prep becomes Plan, the campaign's own copy of an adventure. Scene collections are now sessions, standalone scenes are unsorted scenes, and everything you'd prepared is still there. While a planned scene is on, its opening and crucibles show in your notes. ([#135](https://github.com/phChun/grimwilder/pull/135))
- **Pools as challenges**: a GM can give a pool up to two traits, three moves and a fail state (pg. 105), when adding it or later from its ⋯ menu. They show on the pool's card at the GM table, never to players. ([#134](https://github.com/phChun/grimwilder/pull/134))

## 2026-12-16

- **No more beta warning**: the "data may be reset any time" notice is gone from the top of every page. ([#138](https://github.com/phChun/grimwilder/pull/138))
- **Feedback button removed**: the header's Feedback button and the admin Feedback page are gone; anything sent through it is deleted. ([#138](https://github.com/phChun/grimwilder/pull/138))
- **Admin: who's waiting**: the Interested link shows how many people are still waiting for an account, and the page lists them first, with those who already have one muted underneath. ([#138](https://github.com/phChun/grimwilder/pull/138))
- **Admin tables on phones**: accounts, campaigns and the interested list show each row as a card, with every value labelled, instead of a table that scrolls sideways. ([#138](https://github.com/phChun/grimwilder/pull/138))
- **Call your path something else**: under the path picker, tick "Call your path something else" and a Ranger can be one of the Woodmen. The sheet, party cards and character lists show your name for it, with the book's path on hover; talents and rules still follow the path. ([#133](https://github.com/phChun/grimwilder/pull/133))
- **Full names on the Campaigns page**: a card says "Playing Duke Aldric", not just "Duke", and long names wrap. ([#133](https://github.com/phChun/grimwilder/pull/133))

## 2026-12-15

- **Rename a pool**: on the GM table, a pool's ⋯ menu has a Rename box, so a typo or a change of plan no longer means deleting the pool and starting over. Every pool now has the ⋯ menu, even one at 0d. ([#132](https://github.com/phChun/grimwilder/pull/132))

## 2026-11-23

- **A ⋯ menu on the campaign page**: the GM finds settings, history, scene prep, journals, archive and delete there; a player finds history, their journal and Leave campaign. ([#122](https://github.com/phChun/grimwilder/pull/122))
- **A ⋯ menu on your character's sheet**, beside Edit sheet: move them to another table or take them out, end their story, archive or delete them. ([#122](https://github.com/phChun/grimwilder/pull/122))
- **Delete from the lists**: the Campaigns and Characters pages' ⋯ menus can delete, and archived campaigns and characters get a ⋯ with Unarchive and Delete. ([#122](https://github.com/phChun/grimwilder/pull/122))
- **Deleting stands out**: Delete buttons are solid red. ([#122](https://github.com/phChun/grimwilder/pull/122))
- **Long names fit their menus**: a menu's title is cut to one line, with the full name on hover. ([#122](https://github.com/phChun/grimwilder/pull/122))
- **Admins can delete a campaign** from the admin Campaigns list. ([#122](https://github.com/phChun/grimwilder/pull/122))
- **Ruby 4.0.10** in production too, matching development. ([#122](https://github.com/phChun/grimwilder/pull/122))

## 2026-11-16

- **Library updates**: passkey sign-in (webauthn), the web server proxy (Thruster) and other libraries are up to date. ([#119](https://github.com/phChun/grimwilder/pull/119))

## 2026-11-10

- **Keep track of important items**: the sheet's Arcana card is now Arcana and items; Add item keeps a name and a description for a key, a letter or an heirloom. ([#113](https://github.com/phChun/grimwilder/pull/113))
- **Arcana and items fold like talents**: each card shows its name and a one-line summary, and opens to the rest, with Edit and Remove at the bottom instead of a ⋯ menu. ([#113](https://github.com/phChun/grimwilder/pull/113))
- **Keep a count**: tick Keep a count on an arcana or item (three healing potions, ten torches) and tap − or + on its card. ([#113](https://github.com/phChun/grimwilder/pull/113))

## 2026-11-09

- **The dice favicon shows everywhere**: some browsers still showed an old red dot in the tab; the icon now always loads fresh after it changes. ([#111](https://github.com/phChun/grimwilder/pull/111))
- **A steadier menu bar**: signed in, every page has All campaigns, Characters and a Tools menu (Roll, Crucibles, Talents); inside a campaign, its own tabs come first. ([#110](https://github.com/phChun/grimwilder/pull/110))
- **Your campaigns at a glance**: each card on the campaigns list shows your part (GM, or who you play), the pitch, whether it's live or when it was last played, how many sessions, and who's in the party, in a wider, shorter card. ([#109](https://github.com/phChun/grimwilder/pull/109))
- **Journal pages fold open on your sheet**: the Journal card shows your favorites and your latest page, each under its own heading; tap a title to read it there, with Edit below to change it, and See all for the rest. ([#108](https://github.com/phChun/grimwilder/pull/108))
- **The journal uses the whole screen**: pages sit side by side, all the same height, and the GM's list of journals spreads out too. ([#108](https://github.com/phChun/grimwilder/pull/108))
- **Sort your journal**: favorites first, chronologically, or last updated. ([#108](https://github.com/phChun/grimwilder/pull/108))
- **Need help with formatting?** under the chat box and journal pages shows examples of italics, bold and lists. ([#108](https://github.com/phChun/grimwilder/pull/108))
- **Star a page as you write it**, and stars sit neatly beside their titles. ([#108](https://github.com/phChun/grimwilder/pull/108))
- **Talent uses in the log are the GM's call**: a new setting, Post talent uses to the table log, puts every use a character spends in the log. It replaces the checkbox each player had on their sheet. ([#107](https://github.com/phChun/grimwilder/pull/107))
- **Talents to take show on your sheet**: when your level allows more talents (or Eldritch Talents) than you have, the Talents card's title says how many, even folded, and tapping it opens the talent picker. ([#107](https://github.com/phChun/grimwilder/pull/107))
- **Scene collections**: scene blocks are now called scene collections, laid out two across on the prep page, each with its scenes and its buttons at the bottom. Scenes in no collection are standalone scenes. Every card folds, with Expand all and Collapse all at the top, and Add a scene opens its form right in the card. ([#107](https://github.com/phChun/grimwilder/pull/107))
- **Move scenes from a menu**: each prepared scene has Edit, Move and Remove; Move lists the other collections. ([#107](https://github.com/phChun/grimwilder/pull/107))
- **Starting a scene shows everything you've prepared**: each collection's scenes, then the standalone ones, then a new scene. Sessions no longer ask where the players are headed. ([#107](https://github.com/phChun/grimwilder/pull/107))
- **Your scene collection in progress comes first**: the collection the last scene came from leads the prep page and the scene picker, open and marked In progress; the others start closed. ([#107](https://github.com/phChun/grimwilder/pull/107))
- **Cut to a new scene without leaving the table**: ending the scene, calling a montage for it, and starting the next all happen in pop-ups over the GM table. ([#107](https://github.com/phChun/grimwilder/pull/107))
- **Scenes open with a story question**: give a scene a story roll question, and starting it opens the story roll with the question filled in, so you pick the odds and who rolls. Until it's rolled, the question waits on the table with Roll it. ([#107](https://github.com/phChun/grimwilder/pull/107))
- **Journals are pages you keep as you like**: New page opens a form right in the journal or on your sheet, with a title if you want one, whenever you want. Pages no longer belong to a session; the ones you'd written keep their session as their title. Tap a page's title to read it, change it or tear it out. ([#105](https://github.com/phChun/grimwilder/pull/105))
- **Lists in the chat and journals**: start lines with `- ` for bullets or `1. ` for numbers. ([#105](https://github.com/phChun/grimwilder/pull/105))
- **Star your favorite pages** to keep them at the top of your journal and your sheet. ([#105](https://github.com/phChun/grimwilder/pull/105))
- **Character Secrets**: every player's journal starts with a starred page that you and your GM both write in. ([#105](https://github.com/phChun/grimwilder/pull/105))
- **The GM can add pages to a player's journal**, from the journal or the character's sheet: a secret, a backstory. They're read only for the player unless the GM says otherwise, and the GM sees them even in a private journal. ([#105](https://github.com/phChun/grimwilder/pull/105))
- **Fold away the sheet's cards**: every card on a character sheet but the stats and harm opens and closes from its title, and remembers how you left it. Talents come first, then What looms, Journal, Arcana, Story and Who; What looms, Journal, Arcana and Story start closed. ([#104](https://github.com/phChun/grimwilder/pull/104))
- **What looms shows a count** of the pools looming over the table, like a notification badge. ([#104](https://github.com/phChun/grimwilder/pull/104))
- **Your journal on your sheet**: write about this session right from your character's sheet, see your last page, and open every journal from the card. Your GM sees it there too while you share it. ([#104](https://github.com/phChun/grimwilder/pull/104))
- **Who they are, and their story, edit in place**: the sheet splits who a character is (backgrounds, traits, desires, features, gear) from their story (bonds, arcs, notes), and each card has its own Edit. They're no longer on the Edit sheet page. ([#104](https://github.com/phChun/grimwilder/pull/104))
- **Pages use more of a wide screen**: the margins at the sides are a quarter of what they were on a tablet or wider, so the talent catalog, sheets and tables spread wider. ([#103](https://github.com/phChun/grimwilder/pull/103))
- **The table chat takes a third of the page** beside the character sheet, the GM table and the campaign page on a wide screen, instead of a narrow column. On a wide screen these pages fit the window: the header and footer stay put, the page scrolls on its own, and the chat fills the height with Send always in view. ([#103](https://github.com/phChun/grimwilder/pull/103))
- **A roomier Taken list** when you choose talents: wider, with each talent's name, its summary and a Remove button in place of the ✕. ([#103](https://github.com/phChun/grimwilder/pull/103))
- **The path picker fills more of the screen**, with less space around it. ([#103](https://github.com/phChun/grimwilder/pull/103))
- **Talents follow Community Edition 1.0**: Flurry, which the book no longer has, is gone, and every talent's page number now points to the right page in the book. Settings now give the right pages for the Wealth, Milestone levels and Focused growth optional rules. ([#101](https://github.com/phChun/grimwilder/pull/101))
- **Pick your path from cards**: making or editing a character, Pick your path opens a list of every path with its tagline and core talent, and the talent's full text a tap away. New characters no longer start as a Fighter. ([#100](https://github.com/phChun/grimwilder/pull/100))
- **The Warlock's core talent is Pact again**, as the Community Edition's book calls it. Saved characters keep it. ([#98](https://github.com/phChun/grimwilder/pull/98))
- **Trap Making is back among the Artificer's talents**, with the book's text (no spark when a trap goes off). ([#98](https://github.com/phChun/grimwilder/pull/98))
- **The Taken list shows each talent's summary** under its name when you choose talents, so you can compare your picks without scrolling back to their cards. ([#98](https://github.com/phChun/grimwilder/pull/98))
- **Path taglines follow the book** for the Druid, Monk, Paladin, Ranger, Summoner, Swashbuckler and Wizard, the Fighter is also known as a warrior, and Spellcraft and Audacity's tip match its wording. ([#98](https://github.com/phChun/grimwilder/pull/98))

## 2026-11-05

- **Admins can remove an account** from Admin › Accounts. Its characters go, and so does any campaign it was alone in; its rolls and chat stay in the log as a removed account's. It can't be your own account, or the only GM of a campaign others are in. ([#96](https://github.com/phChun/grimwilder/pull/96))
- **A welcome email for the interest list**: once someone who asked to try Grimwilder has an account, they're emailed once to say it's ready and how to sign in. People given accounts before now get theirs too. ([#96](https://github.com/phChun/grimwilder/pull/96))

## 2026-11-03

- **Safer deploys**: only a release made by the site's admin can deploy, and the deploy's GitHub Actions are pinned to exact versions. ([#92](https://github.com/phChun/grimwilder/pull/92))
- **Tidier sheet controls**: spark, thread and XP are the same width on your character sheet, and Edit sheet is an outlined button. ([#91](https://github.com/phChun/grimwilder/pull/91))
- **A menu on phones**: below tablet width the header is just the wordmark and a ☰ menu holding the tabs, Feedback and your account, so pages start higher up the screen. ([#90](https://github.com/phChun/grimwilder/pull/90))
- **The chat fills the width** whenever it sits below the page (phones, tablets, narrow windows), instead of staying a narrow column. ([#90](https://github.com/phChun/grimwilder/pull/90))
- **Jump to the chat on a phone**: where the table chat sits below the page (the sheet, the GM table, the campaign page), a Chat button in the corner takes you straight to it, ready to type. It hides once the chat is on screen. ([#90](https://github.com/phChun/grimwilder/pull/90))
- **Easier to tap on a phone**: bigger, better-spaced talent tick boxes; full-height spark, thread, XP and suspense buttons; pool rows that keep Roll and ⋯ together when a long name wraps; and tidier lines on the GM table and the roll setup. ([#90](https://github.com/phChun/grimwilder/pull/90))
- **Archive a character**: put a character away from the ⋯ on their card or their edit page. They move to an Archived list at the foot of your Characters page, out of play (and out of any table they were playing at) until you unarchive them. ([#89](https://github.com/phChun/grimwilder/pull/89))
- **Archived campaigns get their own list** at the foot of the Campaigns page, with Unarchive for the GM, instead of sitting among the ones still playing. ([#89](https://github.com/phChun/grimwilder/pull/89))
- **Campaigns still playing come first** in a character's campaign dropdown, before archived ones. ([#89](https://github.com/phChun/grimwilder/pull/89))
- **Long campaign names fit**: the campaign dropdown on a character's card no longer runs outside the card; a long name is cut short on the button and shown whole when the list opens or on hover. ([#89](https://github.com/phChun/grimwilder/pull/89))
- **Polls**: from the GM table's new "Share with the table" fold, the GM asks the players a question, written answers or a set of choices. Each player answers in a pop-up on whatever campaign page they're on, and only the GM sees the answers, live, until the poll is closed. ([#88](https://github.com/phChun/grimwilder/pull/88))
- **Handouts**: the GM shares an image (a map, a letter, a diagram) with an optional caption. It lands in the table chat, and only people at that table can open it. ([#88](https://github.com/phChun/grimwilder/pull/88))
- **Feedback**: an admin can turn on a Feedback button for an account; it sends what they think along with the page they were on. Admins read it under Admin › Feedback and can copy it all as Markdown for an AI. ([#87](https://github.com/phChun/grimwilder/pull/87))
- **Searchable dropdowns**: every dropdown is drawn in Grimwilder's own style, and long ones (time zones, paths, talents) have a search box. They work from the keyboard too. ([#86](https://github.com/phChun/grimwilder/pull/86))
- **Early access**: new accounts start on the Early access plan, with no limits on how many campaigns they run or play in. ([#85](https://github.com/phChun/grimwilder/pull/85))
- **Scene blocks**: group your prepared scenes by where the players might go ("The castle"), each block with its own notes. Start a session on a block and its scenes come first; any prepared scene can still be pulled into any session. ([#85](https://github.com/phChun/grimwilder/pull/85))
- **A new way to start a scene**: from the GM table, a modal lists this session's block, the loose scenes and the other blocks; start one as written in one tap, adjust it first, or make a new one. ([#85](https://github.com/phChun/grimwilder/pull/85))
- **Running clocks** on the GM table: how long the session and the current scene have run, ticking beside the scene's title. ([#85](https://github.com/phChun/grimwilder/pull/85))
- **Scene notes at the table**: while a scene is on, its notes (and its block's) show in the GM table's scene bar. ([#85](https://github.com/phChun/grimwilder/pull/85))
- **Journals**: each player keeps a journal at a campaign, a page per session or for the stretch between, with *italics* and **bold** as in the chat. The GM can read it unless the player keeps it private. ([#85](https://github.com/phChun/grimwilder/pull/85))

## 2026-11-02

- **Chat opens on Table talk** on the GM table and on character sheets; the campaign page still shows everything. ([#84](https://github.com/phChun/grimwilder/pull/84))
- **Releases deploy**: merging no longer ships the site; publishing a GitHub release does, and admin's Site stats shows the release running. ([#84](https://github.com/phChun/grimwilder/pull/84))
- **Turn the invite link off**: in settings, the GM can switch the invite link off so no one new joins, and back on later. ([#83](https://github.com/phChun/grimwilder/pull/83))
- **Game schedules**: set when your table plays (every week or few, or monthly like "first Saturday"), skip or move a date, add one-offs, and everyone sees the next game on the campaigns list, the campaign page and the GM table, in their own time zone. ([#82](https://github.com/phChun/grimwilder/pull/82))
- **On hold**: when a plan runs fewer campaigns than you have, the most recently played keeps going and the rest wait, with chat and sheets still open. Choose which to play from the campaigns list. ([#81](https://github.com/phChun/grimwilder/pull/81))
- **Done is now Archived**: an archived campaign stays to read, and nothing new is played there. ([#80](https://github.com/phChun/grimwilder/pull/80))
- **Archive from the campaigns list**: each campaign you run has a ⋯ menu to archive or unarchive it. ([#80](https://github.com/phChun/grimwilder/pull/80))
- **Switching backgrounds swaps their wises**: picking another common background replaces the wises the last one filled in, and keeps any you wrote. A filled-in background box offers the whole list again, not just the one already there. ([#79](https://github.com/phChun/grimwilder/pull/79))

## 2026-10-30

- **Copy for an AI** includes characters up for grabs. ([#78](https://github.com/phChun/grimwilder/pull/78))
- **Copy for an AI**: the GM can copy the campaign and the party as Markdown, to hand to an AI that helps tell the story. ([#77](https://github.com/phChun/grimwilder/pull/77))
- **The home page** says what Grimwilder keeps track of, rather than calling Grimwild fiddly. ([#76](https://github.com/phChun/grimwilder/pull/76))
- **The Respite fold-out** shows Rest again: it was squeezed beside the close button. ([#75](https://github.com/phChun/grimwilder/pull/75))
- **Links look good when shared**: pasting a Grimwilder link in Discord, Slack or iMessage shows a preview card, and an invite link names its campaign and GM. ([#74](https://github.com/phChun/grimwilder/pull/74))
- **Search engines** get a sitemap and stay off signed-in pages and invite links. ([#74](https://github.com/phChun/grimwilder/pull/74))
- **Expanded downtime**, an optional rule: the GM picks how each character spends downtime (rest, plan ahead, pursue a goal, unwind or venture), and it replaces carousing. ([#73](https://github.com/phChun/grimwilder/pull/73))
- **Clearer downtime pools**: the form says every campaign pool rolls before the one you pick is depleted. ([#73](https://github.com/phChun/grimwilder/pull/73))
- **New crucibles**: the solo rules' consequences (rolled on a d8) and a random potion. ([#73](https://github.com/phChun/grimwilder/pull/73))
- **Wild Shape** lists the book's example wild talents. ([#73](https://github.com/phChun/grimwilder/pull/73))
- **A new home page** that shows what Grimwilder does at the table and on a sheet, with an example of play. ([#72](https://github.com/phChun/grimwilder/pull/72))
- **I'm interested**: while sign-ups are closed, leave your email, how you'd play and a note, and we'll be in touch. ([#72](https://github.com/phChun/grimwilder/pull/72))
- **Admin**: an Interested list to make accounts from, and search and pages on every list. ([#72](https://github.com/phChun/grimwilder/pull/72))
- **Sign-in codes are limited per email address** too, so no one can flood an inbox. ([#72](https://github.com/phChun/grimwilder/pull/72))
- **Search crucibles** by name, blurb or any word they roll, like the talent catalog. ([#69](https://github.com/phChun/grimwilder/pull/69))
- **Crucibles follow the Community Edition**: CE's Extra Wises, atmospherics for each season, all seven criminal-history reactions, and new crucibles for magitechnobabble, a paladin's tenets, finding treasure and potion qualities. ([#69](https://github.com/phChun/grimwilder/pull/69))
- **Crucible tables and results spread out** by how many tables there are: one has the page's width, with bigger cells, and two share it. A roll leads with the words smashed together, then a row per table (its name, the dice, the readings); a single reading is ember text, not a button. ([#69](https://github.com/phChun/grimwilder/pull/69))
- **Talent summaries are written for choosing**: what each talent lets you do, how often, and the catch. ([#70](https://github.com/phChun/grimwilder/pull/70))
- **Trap Making is retired**, as the Community Edition removed it. Sheets that have it keep it. ([#70](https://github.com/phChun/grimwilder/pull/70))
- **The Community Edition.** Talents follow its text and summaries, and the footer names it. Page numbers are still Preview 6's until they're re-checked. ([#68](https://github.com/phChun/grimwilder/pull/68))
- **Pact is now Hex**, the Warlock's core talent. Saved characters keep it. ([#68](https://github.com/phChun/grimwilder/pull/68))
- **Shared Soul is Summoner only, Bailiwick Witch only.** Sheets that already have them keep them. ([#68](https://github.com/phChun/grimwilder/pull/68))
- **Downtime depletes a campaign pool**: after the rolls, the GM picks one on the form and it runs out. ([#68](https://github.com/phChun/grimwilder/pull/68))

## 2026-10-28

- **Sign-ins last six hours**, then you sign in again with a code or a passkey. ([#61](https://github.com/phChun/grimwilder/pull/61))
- **Up-for-grabs characters** no longer say "played by" the GM who holds them. ([#61](https://github.com/phChun/grimwilder/pull/61))
- **Crucibles:** each table's reading sits side by side when there's room, with a rule between them. ([#61](https://github.com/phChun/grimwilder/pull/61))
- **The footer spans the page** in two halves: the toolkit's links on the left, the legal notice on the right. ([#61](https://github.com/phChun/grimwilder/pull/61))
- **The GM can block a player** from settings: they're removed, and the invite link won't let them back in until they're unblocked. Remove still lets them rejoin with the link. ([#61](https://github.com/phChun/grimwilder/pull/61))
- **Secret rolls.** The GM's story roll for no one in particular can be "Only I see it", and a player's ability roll "Only the GM sees it". GM-only rolls are outlined in dashed purple, like whispers. ([#59](https://github.com/phChun/grimwilder/pull/59))
- **The campaign page is an overview**: the hero, the party, what looms and "Previously on…". Players roll the shared pools on their sheets, and only the GM calls for rolls. ([#58](https://github.com/phChun/grimwilder/pull/58))
- **Campaign settings are the GM's.** Players leave from the campaign page. ([#57](https://github.com/phChun/grimwilder/pull/57))
- **Chat: Show decides where you send.** Private conversations with the GM or another player, and unread markers. ([#55](https://github.com/phChun/grimwilder/pull/55), [#56](https://github.com/phChun/grimwilder/pull/56))
- **Chat: speak as** a character, an NPC or the narrator, a "Chat" filter, and no separate game-event box. ([#54](https://github.com/phChun/grimwilder/pull/54))
- **Campaign settings** get a Characters section, and the optional rules a section of their own. ([#53](https://github.com/phChun/grimwilder/pull/53))
- **Chat is taller**, and the composer has no roll button. ([#52](https://github.com/phChun/grimwilder/pull/52))
- **The roll setup opens in a modal**, so the sheet doesn't shift. ([#51](https://github.com/phChun/grimwilder/pull/51))
- **Vex** on the Harm card: fight, flight, freeze or freakout. ([#50](https://github.com/phChun/grimwilder/pull/50))
- **Fix:** the session history before any session. ([#49](https://github.com/phChun/grimwilder/pull/49))

## 2026-10-27

- **Scene prep.** The GM writes scenes ahead and starts one from them. ([#48](https://github.com/phChun/grimwilder/pull/48))
- **Talent cards** say "Roll it in a session", and the ⋯ menu sits beside the chevron. ([#47](https://github.com/phChun/grimwilder/pull/47))
- **Talents fold** to their name and summary on the character sheet. ([#46](https://github.com/phChun/grimwilder/pull/46))
- **Talent picker:** add several, then save. ([#45](https://github.com/phChun/grimwilder/pull/45))
- **Pick the level** when making a character. ([#44](https://github.com/phChun/grimwilder/pull/44))
- AGENTS.md: the roadmap as it stands. ([#43](https://github.com/phChun/grimwilder/pull/43))
- **Crucibles:** the monster pages' word grids. ([#42](https://github.com/phChun/grimwilder/pull/42))
- **Arcana additions** and the bard's song. ([#41](https://github.com/phChun/grimwilder/pull/41))
- **Optional rules:** Bulwark's rework, Coins, Reset conditions, and rule pools made at once. ([#40](https://github.com/phChun/grimwilder/pull/40))
- **Reminders:** picks to make on party cards, and a note on "[X Only]" talents. ([#39](https://github.com/phChun/grimwilder/pull/39))
- **The /roll page** gets the talent dice rules. ([#38](https://github.com/phChun/grimwilder/pull/38))
- **Crucibles:** the monster pages' d6 tables and the vassal's aspects. ([#37](https://github.com/phChun/grimwilder/pull/37))
- **Optional rules as campaign settings** (Preview 6). ([#36](https://github.com/phChun/grimwilder/pull/36))
- **Talent features:** Oathsworn's tenets, Monster Menagerie, Archivist and path builders. ([#35](https://github.com/phChun/grimwilder/pull/35))
- **Fixes after Preview 6:** undoing stat progression, level 1 links. ([#34](https://github.com/phChun/grimwilder/pull/34))
- **Stat progression** goes only to 3, as the book says. ([#33](https://github.com/phChun/grimwilder/pull/33))
- **Preview 6, phases 4 and 5:** the Adventurer, Oathbreaker and optional rules. ([#32](https://github.com/phChun/grimwilder/pull/32))
- **Preview 6, phase 3:** talent mechanics. ([#31](https://github.com/phChun/grimwilder/pull/31))
- **Preview 6, phase 2:** Mastermind and Expertise's new skills, with saved characters moved across. ([#30](https://github.com/phChun/grimwilder/pull/30))
- **Preview 6, phase 1:** page numbers, talent text and lists. ([#29](https://github.com/phChun/grimwilder/pull/29))
- Design tokens replace the old CSS aliases. ([#28](https://github.com/phChun/grimwilder/pull/28))
- **Crucibles, path builders and legacy talents.** ([#27](https://github.com/phChun/grimwilder/pull/27))
- **Table rules:** tick pools, assists on story rolls, named help and spark from bonds. ([#26](https://github.com/phChun/grimwilder/pull/26))
- **The optional stat progression rule.** ([#25](https://github.com/phChun/grimwilder/pull/25))
- **Cast:** a button on spellcasting talents. ([#24](https://github.com/phChun/grimwilder/pull/24))
- **Talent trackers:** what talents keep track of between rolls. ([#23](https://github.com/phChun/grimwilder/pull/23))
- **Dice rules talents bend:** reckless rolls, Teamwork, twists and panache. ([#22](https://github.com/phChun/grimwilder/pull/22))
- **After the roll:** talents that change a roll once it's made. ([#21](https://github.com/phChun/grimwilder/pull/21))
- **Talent bonuses:** tick the talents that add dice to a roll. ([#20](https://github.com/phChun/grimwilder/pull/20))
- The rules edition is named: *Grimwild* CE Preview 6. ([#19](https://github.com/phChun/grimwilder/pull/19))

## 2026-10-26

- **Talent choices, phase 3:** arcana on the character sheet. ([#18](https://github.com/phChun/grimwilder/pull/18))
- **Talent choices, phase 2:** picks from crucibles and from other picks. ([#17](https://github.com/phChun/grimwilder/pull/17))
- **Talent choices, phase 1:** pick what a talent asks for. ([#16](https://github.com/phChun/grimwilder/pull/16))

## 2026-10-25

- Ruby 4.0.9. ([#15](https://github.com/phChun/grimwilder/pull/15))

## 2026-10-24

- **Plans:** Free, Patron and Tester, assigned by an admin. ([#14](https://github.com/phChun/grimwilder/pull/14))
- Mail credentials rotated. ([#13](https://github.com/phChun/grimwilder/pull/13))
- **A dice mark and icon** for Grimwilder. ([#12](https://github.com/phChun/grimwilder/pull/12))
- Getting ready to open-source under O'Saasy. ([#11](https://github.com/phChun/grimwilder/pull/11))
- Last sign-in is kept on the account, since signing out deletes sessions. ([#10](https://github.com/phChun/grimwilder/pull/10))
- **Admin:** an admin flag and an admin area at /admin. ([#9](https://github.com/phChun/grimwilder/pull/9))
- The trait and desire you aren't are set apart in a muted rose. ([#8](https://github.com/phChun/grimwilder/pull/8))
- Production errors are emailed, and how production works is written down. ([#7](https://github.com/phChun/grimwilder/pull/7))
- Mail goes to the SMTP provider on port 2587. ([#6](https://github.com/phChun/grimwilder/pull/6))
- Sign-in codes are sent through an SMTP provider. ([#5](https://github.com/phChun/grimwilder/pull/5))
- New emails are told sign-ups are closed. ([#4](https://github.com/phChun/grimwilder/pull/4))
- **Live at grimwilder.com:** ready to deploy. ([#3](https://github.com/phChun/grimwilder/pull/3))

## 2026-10-22

- Dependencies: sqlite3 2.10.1 ([#2](https://github.com/phChun/grimwilder/pull/2)) and Rails `main` at `7e3828a` ([#1](https://github.com/phChun/grimwilder/pull/1)).
