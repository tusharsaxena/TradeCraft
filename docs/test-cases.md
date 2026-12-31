# Test Cases

The full inventory of every headless test case in this repo, grouped by the suite file it
lives in. The `## Totals` table below counts the cases that run: its **Total** is the
authoritative pass count, and the README test badge and any count quoted in the docs must equal
it. A declared skip is listed by name in its group and counted on the `Skipped` row, never in
Total.

**Generated — do not hand-edit.** Regenerate with `lua tests/run.lua --list > docs/test-cases.md`.

### test_loadorder.lua (9)

- loadorder: the runner loads exactly the TOC's files and the library XML's files
- loadorder: the binding's button and NS.BINDINGS load before the General page that reads them
- loadorder: FONT_MONO resolved from the Media seam, not the fallback (MediaSetup before Constants)
- loadorder: NS.Print is reclaimed from AceConsole and is the same object as NS.Util.print
- toc: the Forever-only shape (clients-§9): one 16001 number and both gating lines, in order
- toc: one version everywhere: the TOC, NS.version, the suite's metadata and the README's newest Version History row
- clients-§9: no Retail branch, no client read and no retail declaration in the addon's source
- loadorder: the one MakeCloseButton wrapper is the only caller of the library factory
- hygiene: no Drop Watcher-era dw-prefixed private field in the shipped files (TradeCraft#3)

### test_schema.lua (13)

- schema: every row resolves against the defaults tree
- schema: every row carries a group, a label and a desc (options-ui-§13)
- schema: the Master controls come first, the mats bar's visibility and Test mode present
- schema: a write through the seam lands in the profile and reaches its reaction
- schema: the minimap row says SHOWN while LibDBIcon's stored key says hidden (launcher-§3)
- schema: the reset-all veto keeps the minimap row and every profile row out of the walk
- schema: every page the plan lists carries its rows, the pages in the plan's order
- schema: a first tab is General only where it holds the page's switch, and the one-tab pages draw their subsections once each
- schema: every schema row has defaults + enUS
- schema: char.treeFolded is a char-scope bool row with a default, drawn by no control
- schema: the mats bar counts the whole account by default, every location ticked, in the default order
- schema: bar.whereOrder takes every location once and nothing else
- schema: each mats bar counter is a composed Font block with its place, defaults from the tree (ML-01)

### test_settings_words.lua (7)

- settings words: the sidebar names are in Title Case, the tabs in sentence case, and each page's Defaults follows one pattern
- settings words: a page's Defaults tooltip names every setting the page draws, where it lists them
- settings words: every drawn setting says its default
- settings words: the default says what the player sees: a choice's label, a percent, a unit, the skin's color
- settings words: the shared labels, none over 40 letters
- settings words: a dimmed setting names every switch it needs, its own first, and the reset warns of what was added
- settings words: Close delay dims while the flyout opens on a click, and Category accents while the names are off

### test_locale.lua (9)

- locale: the TOC loads one enUS file, locales/enUS.lua
- locale: every enUS key is written once
- locale: the scan finds routed literals in the addon's files
- locale: enUS carries every string routed through NS.L
- locale: every enUS key is still read by the addon's or the library's files
- glyphs: every display string uses only characters every shipped skin face draws (localization-§7)
- glyphs: the guard is falsifiable, an unsafe character in a literal is found
- locale: no key names a Mats tree (retired in round 3 R4)
- locale: no format key is filled with empty strings to borrow its literal text

### test_database.lua (11)

- database: the defaults stamp 0 and the runner raises it to the code's target
- database: the runner is idempotent
- database: the store is the addon's own; nothing names another addon's SavedVariables
- database: a fresh profile wears the library's per-client default skin (skinning-§2)
- migration: orientation horizontal becomes grow right, vertical becomes down, and hidden survives
- migration: a stored tree.matsPoint is dropped, every other tree key survives, and the runner stamps 3
- migration: a v0.2.0 tree.open = false (a remembered close) is reset to the default, once, and the runner stamps the target
- migration: waypoint.arrow = false folds into waypoint.provider = chat, the old key is retired, and the runner stamps 5 (R8-TC3)
- migration: every profile reads profession.owner ask after the update, a stray value is dropped, and the runner stamps 6 (R9-TC4)
- migration: waypoint.provider moves onto the library's shared list, and the runner stamps 7 (LibKa0s#141, R14)
- database: a profile switch, copy and reset each drop the settings boxes' unsaved text first (options-ui-§36)

### test_bus.lua (5)

- bus: the message is declared once, PascalCase on the wire
- bus: the catalog is strict, so a misspelled constant raises instead of going silent
- bus: a subscriber on its own target receives a published message
- bus: the data core's six messages are declared, PascalCase on the wire (the plan's M2)
- bus: the reagent badges' two buttons send TREE_TOGGLE and SHOP_ADD (the plan's M4)

### test_counts.lua (7)

- counts: Have reads the bags only, and answers 0 for nil
- counts: secret value → 0
- counts: a count is cached for its generation and re-read after the bump
- counts: debounce: 10 BAG_UPDATE_DELAYED in 0.1s → one generation bump
- counts: debounce: a bag-update storm in combat runs one recompute per window
- counts: the debounce window is 0.2 s and a bump runs in the bags perf bracket
- counts: the stand-down cancels a pending bump, and the stand-up starts a new generation

### test_holdings.lua (26)

- holdings: with neither Loot History nor Syndicator, no source, nothing elsewhere, owned is the bags
- holdings: Loot History counts this character's bank and the alts' bags, bank and mail; never equipped, auctions or the warband
- holdings: Loot History first; Syndicator when Loot History is missing or unavailable, asked for the connected realms
- holdings: the list.elsewhere setting off turns the counts off
- holdings: a raising data addon reads as nothing elsewhere
- holdings: the source's change callback bumps the generation once per window and sends HOLDINGS_CHANGED
- holdings: the stand-down unregisters both sources' callbacks, a callback fired while disabled arms nothing, the stand-up registers again
- holdings: a data addon ready only after enable is hooked on the next read, and the source change bumps once
- holdings: an unreadable holder or an unknown current character counts nothing elsewhere
- holdings: NS.Craft:Owned is the crafts from everything owned; Evaluate stays the bags
- holdings: the Count the bank and alts row sits on the Recipe List page, grayed with neither data addon
- holdings: no cached count outlives a bag generation
- settings: Count the bank and alts names Ka0s Loot History while it counts
- settings: Count the bank and alts names Syndicator while it counts
- settings: Count the bank and alts falls back to the fixed words with neither
- settings: Count the bank and alts follows a source that becomes ready after the panel is built
- settings: hovering Count the bank and alts arms no holdings bump
- holdings: the location keys in their default order
- holdings: AccountItems sums per location from Loot History
- holdings: AccountItems ignores list.elsewhere (the recipe list's switch)
- holdings: AccountItems skips the warband and an unreadable holder
- holdings: AccountItems answers nil with no source, or a Loot History without Holdings
- holdings: Syndicator enumerates when GetAllCharacters and GetByCharacterFullName both exist
- holdings: Syndicator without enumeration, or with no current character, answers nil
- holdings: AccountItems is cached per holdings generation and bags generation
- holdings: a bag change merges the new bags into the account walk it has (MA-REV)

### test_known.lua (9)

- known: keyed by parent skill line
- known: linked view skipped
- known: a refresh replaces the profession's set, and an unchanged one sends nothing
- known: TRADE_SKILL_LIST_UPDATE and TRADE_SKILL_DATA_SOURCE_CHANGED refresh it
- known: no trade-skill API is no answer and no error
- known: the trade-skill events are counted for /tc probe, and its facts include the profession reads
- known: a storm of trade-skill events runs one refresh, in the known perf bracket
- known: a secret ready, linked or learned flag is false, with no error and no write
- known: the stand-down forgets a pending refresh

### test_recipe_facts.lua (8)

- recipe facts: falls back to library
- recipe facts: live schematic wins
- recipe facts: a live schematic with a secret count, or no Basic slot, falls back
- recipe facts: the answer is cached until Invalidate, which KNOWN_CHANGED drives
- recipe facts: MakersOf is the library's ByMade
- recipe facts: a live schematic's field names are noted for /tc probe
- recipe facts: an answer cached before the window was ready gives way to the live schematic
- recipe facts: a live yield below 1 is clamped to 1

### test_craftability.lua (20)

- craft: full ×N
- craft: partial counts satisfied slots
- craft: sub +N via known sub-recipe
- craft: unknown sub-recipe does not count
- craft: Possible counts sub-crafts when the bags already make one
- craft: shared reagent not double-counted
- craft: uses madeMin
- craft: cycle terminates
- craft: a recipe that needs what it makes terminates finite
- craft: depth cap 4
- craft: the simulation stops at 99 crafts
- craft: memo invalidates on generation bump
- craft: a known-recipe change invalidates the memo too
- craft: a recipe with no facts is none, and Simulate takes a caller's pool
- craft: a 1:1 cycle with some of the item held terminates with no gain
- craft: a transmute pair (each half makes the other's reagent) counts only real gains
- craft: a sub-recipe whose yield reads 0 counts as 1, never as free or endless
- craft: past the step budget every attempt fails, so the answer stays finite
- craft: the batched simulation crafts as the unit one did with two makers
- craft: the real recipe table evaluates every recipe within budget

### test_classify.lua (38)

- classify: crafted beats an unlimited vendor
- classify: limited vendor does not win
- classify: crafted
- classify: herb node via GatherNode, and a mining node
- classify: skinning
- classify: mob drop, and a container
- classify: fishing via category seed
- classify: Sources lists every source with its name, chance, price and stock
- classify: same-named nodes are one row that carries every id (LibKa0s#144)
- classify: the kinds keep their order, and a creature with no name keeps its row
- classify: a vein the curated table lacks is a mining node; a fishing pool is not a node (LibKa0s#144)
- classify: an object ForeverDB files as a node is one by its id, whatever its name (LibKa0s#176)
- classify: a source with a test name is left out (LibKa0s#144)
- classify: nothing loads ForeverDB but the scheduler (a hover never loads)
- classify: RequestSources asks, never loads in its own frame, and FDB_LOADED follows once
- classify: RequestSources in combat waits for the fight's end and loads on a later frame
- classify: RequestSources(true) asks for ForeverDB_Full in a frame of its own
- classify: a failed ForeverDB_Full load (loadfails) is asked for once a session
- classify: a failed ForeverDB_Full load (reshaped) is asked for once a session
- classify: FullLoading covers a Full load waiting for the fight's end
- classify: FullFailed reads the library's "failed" even for a load another addon asked for (LibKa0s#155)
- classify: the stand-down withdraws a pending load request; the stand-up asks afresh (LibKa0s#155)
- classify: the wish is idle at the stand-up and withdrawn at the stand-down
- classify: ForeverDB missing → item-class fallback, Sources nil
- classify: ForeverDB loadfails → item-class fallback, Sources nil
- classify: ForeverDB reshaped → item-class fallback, Sources nil
- classify: Category reads the seed first, then the item class, then Other
- classify: a loaded ForeverDB that does not place a seeded herb or ore still answers by category
- classify: a herb node plus a limited vendor is gathered
- classify: a herb node plus an unlimited vendor is still gathered
- classify: a seeded herb with no node row and a vendor answers by its category
- classify: only an unlimited vendor is vendor
- classify: only a limited vendor is still vendor (it is the one source)
- classify: an unlimited vendor beats a mob drop
- classify: PL-TC-146 a vendor with a purchase stack and no vlim row is unlimited
- classify: PL-TC-146 a vlim row limits a vendor whatever its stack, and its restock is kept
- classify: PL-TC-146 a vp-only vendor's stack comes from vp's second field
- classify: no open path calls a ForeverDB load directly (only the scheduler loads)

### test_matcats.lua (7)

- matcats: Small Egg → Egg
- matcats: fish → Fish
- matcats: Mild Spices → Spice
- matcats: unknown → Other
- matcats: the subclass and name rules split Metal & Stone, and Herb stays Herb
- matcats: every seed value and subclass fallback is one of the fourteen category keys
- matcats: the generated file names its build and bundle in its header

### test_recipe_list.lua (42)

- recipe list: attaches once Blizzard_Professions loads, through the ScrollBox's init callback
- recipe list: pip text per state
- recipe list: the pip's number takes the recipe's difficulty color, the state's color without one
- recipe list: the pip sits left of the row's label
- recipe list: header rows (no recipeInfo) untouched
- recipe list: no field written to row
- recipe list: linked view untouched
- recipe list: repaint on BAGS_CHANGED
- recipe list: list.pips off hides every pip, on brings them back
- recipe list: filter dims rows with no pip (default mode)
- recipe list: hide mode dims too, until a safe hiding path is probed
- recipe list: the chip toggles the filter and sits above Filter
- recipe list: the chip's tooltip opens above it through LibKa0s-Tooltip-1.0
- recipe list: a profile switch repaints the rows
- recipe list: the filter's full pass is time-sliced at about 2 ms a frame
- recipe list: a bag change restarts the pass instead of stacking a second
- recipe list: a repaint is one rows bracket and a pass slice one filter bracket
- recipe list: disabled → callback no-ops (latch)
- recipe list: the older initializer shape (frame, elementData) paints too
- recipe list: a switch to a linked view hides the chip with the filter off, and refuses it
- recipe list: a hidden list costs nothing on a bag change, and repaints when shown
- recipe list: a recipe not learned shows its pip but is dimmed and not counted, so the dim and the count agree
- recipe list: the pass waits for the list to be ready, then counts
- recipe list: the pass gives up waiting after a few tries
- recipe list: a timer left over a stand-down does not start a second pass
- recipe list: a hook that failed is tried again on the next data-source change
- recipe list: the whole recipe name takes its difficulty color, the client's own back without one
- recipe list: a name the client recolors with no init is painted again by the poll (TC-39)
- recipe list: the name recheck leaves the hovered row in the client's hover color and repaints the others (TC-39)
- recipe list: our own color read back a channel step off is still ours (TC-39)
- recipe list: every recipe row with reagents carries a pip, `0/N` when the bags hold none
- recipe list: each recipe row shows its profit per craft at its right, the auction house's first, a loss in danger
- recipe list: with Loot History, a hint right after the name reads the crafts from everything owned, its icons saying where
- recipe list: the client's [N] count after the name is hidden while our pip shows, and given back
- recipe list: every pip draws in one pinned font and size, ×N and a/b alike
- recipe list: the row's right-click menu gains a divider, Add to shopping list and Add to tracker after the game's own
- recipe list: the row menu's two entries are gray on an unlearned recipe and send nothing
- recipe list: the row menu adds nothing on a header, a linked view or while stood down, and its pick after a stand-down sends nothing
- recipe list: without Menu.ModifyMenu the row menu is left alone and nothing errors
- recipe list: under EllesmereUI's profession restyle the row draws no profit, and its tooltip still has it
- recipe list: under EllesmereUI's restyle the pip stands at the row's right, clear of the skill-up mark and EllesmereUI's icon
- recipe list: Show profit per craft hides the profit alone, and Color names by difficulty the name's color alone; both need the pips

### test_recipe_list_tip.lua (15)

- recipe list: the row tooltip opens however often the client re-sets the row's scripts, and nothing hooks the row
- recipe list: the client's own OnEnter taking GameTooltip from the row gets the row tooltip back on the next tick
- recipe list: a menu or window over the row holds the mouse focus: no row tooltip, nothing taken from it
- recipe list: hovering anywhere on a recipe row shows `<recipe> (<pip>)` and a check or cross, the name and held/needed per reagent
- recipe list: clicks reach the row: no frame of ours over the row takes the mouse, and no row script is ours
- recipe list: the client's SkillUps mark takes no mouse on a decorated row, again on each re-init, and gets it back bare and on the stand-down
- recipe list: a mark with EnableMouse alone, a mark whose mouse was off, and a row with no mark
- recipe list: the hover poll follows the pointer from row to row and runs only while the list shows and the addon stands up
- recipe list: the row tooltip carries a mini skill bar under the reagents, none without thresholds
- recipe list: the row tooltip opens left of the Professions window, the docked tree in its group
- recipe list: RL.Fit cuts a line to a width with an ellipsis, keeping a suffix
- recipe list: the row tooltip is one width, the profit under the skill bar, vendor always, auction when priced
- recipe list: the row tooltip spaces its header and its bar, the bar as wide as the tooltip's text
- recipe list: the row tooltip skips a forbidden GameTooltip, widens and re-places only where it can
- recipe list: the row tooltip prefixes each reagent's bank and alts counts and closes on the owned crafts

### test_profession_choice.lua (13)

- compat: EllesmereUI available, its Profession Tabs option and the session's restyle are three reads
- compat: Profession Tabs writes false for off and clears the key for on, and never touches reskinProfessions
- choice: no EllesmereUI, its card at Blizz Default, or its skin addon not loaded never asks
- choice: the window's first open asks once; × leaves ask and quiets it for the session, a pick never asks again
- choice: a show in combat waits for the fight's end
- choice: the skin picker waits behind the chooser and comes back when it closes
- choice: Use TradeCraft turns Profession Tabs off, offers a reload, and the rows step aside until it
- choice: Use EllesmereUI leaves its option on, needs no reload, and TradeCraft paints no row but keeps the tooltip's pip and the dim
- choice: the login writes the profile's choice back in both directions and offers a reload
- settings: the Profession window row is live only with EllesmereUI available, and a change applies it
- chooser: two cards, each with a live four-row preview under its header, its bullets and its button
- chooser: the card previews sit under an amber PREVIEW strip under the title band, and nothing is covered
- choice: the stand-down takes the chooser down without answering it

### test_reagent_badges.lua (31)

- reagent badges: attach once Blizzard_Professions loads, hooking Init and AllocationsModified
- reagent badges: badge per kind
- reagent badges: a gathered reagent carries its auction value in coins, none without a price (TC-5)
- reagent badges: a vendor reagent's price is drawn in coins, never an AH price (TC-5, R8-TC1)
- reagent badges: test mode tags every badge TEST and prices gathered and vendor reagents with the sample coins, with no Auctionator read; off repaints them live
- reagent badges: Format.Coins draws coins, the plain money without the client's read (TC-5)
- reagent badges: the badge sits inside its slot, under the reagent's name
- reagent badges: only Basic slots carry a badge
- reagent badges: pool enumerate guarded by pcall
- reagent badges: re-anchors below Auctionator frame when present
- reagent badges: no load in combat; asked, loaded a frame after the fight, then repainted
- reagent badges: a shown recipe asks for ForeverDB and never loads it in its frame; a hover never asks
- reagent badges: detail line names the best source
- reagent badges: a rare drop reads its small percent, never 0%
- reagent badges: the vendor named is the nearest one on the player's map
- reagent badges: the buttons send TREE_TOGGLE and SHOP_ADD for the selected recipe
- reagent badges: AllocationsModified repaints a changed recipe, in either callback shape
- reagent badges: an AllocationsModified burst repaints at most once
- reagent badges: an error inside a refresh never escapes the hooks
- reagent badges: a skin switch recolors the visible badges
- reagent badges: FDB_LOADED repaints the recipe on screen
- reagent badges: a forbidden form or slot is left alone
- reagent badges: no field written to a Blizzard frame
- reagent badges: ForeverDB missing: badges fall back to the recipe table and the category
- reagent badges: ForeverDB loadfails: badges fall back to the recipe table and the category
- reagent badges: ForeverDB reshaped: badges fall back to the recipe table and the category
- reagent badges: disabled hides everything, the hook no-ops (latch), enable repaints
- reagent badges: a hook that failed is tried again on the next data-source change
- reagent badges: a refresh is one badges bracket
- reagent badges: the probe records the first slot's fields
- reagent badges: Show source badges hides the badges at once and brings them back; the two buttons stay

### test_tree_model.lua (21)

- tree model: scaling by qty
- tree model: crafted node expands via madeMin
- tree model: an unknown sub-recipe still expands, marked not learned
- tree model: cycle guard
- tree model: depth cap
- tree model: uncached item placeholder then refresh on ITEM_DATA_LOAD_RESULT
- tree model: an unrelated item's data loading repaints nothing
- tree model: rollup gather/buy totals
- tree model: vendor prices read the same through NS.Prices.Vendor
- tree model: rollup counts a crafted reagent's own reagents, not the reagent
- tree model: an unlearned sub-recipe's mats are not to buy or gather, its item is
- tree model: rollup's after sub-crafts reads the gain when the bags already make one
- tree model: shared reagent across two parents is counted once
- tree model: a held node's display-only children consume no stock
- tree model: an uncached item is requested once a session, and a failed load is not asked again
- tree model: a used-in root lists the recipes that use the item, known first
- tree model: a used-in row whose per-craft amount is unknown is never a green 0/0
- tree model: one recipe using the item reads in the singular
- tree model: an item no recipe uses has an empty used-in root
- tree model: a mat root is one band with no children, keyed m<id>
- tree model: with Loot History, the roll-up fetches what the bank and alts hold before gathering or buying, and a short node carries them

### test_tree_view.lua (22)

- tree view: satisfied child collapsed by default
- tree view: a node row holds a toggle and a separate select button, never one inside the other
- tree view: select lists the node's sources, grouped by kind, best first
- tree view: missing preset shows needs-ForeverDB note
- tree view: no load in combat; the base and Full load on frames after the fight ends
- tree view: a failed ForeverDB_Full load is not asked for again by the open tree
- tree view: loadPending is true while a Full load waits for the fight's end
- tree view: the first open loads nothing in its frame, then the base and Full in frames of their own; fullDB never asks only for the base
- tree view: an open window that was never given a root loads nothing
- tree window: Alt+click on an item link opens the tree on it, Shift (chat insert) never does
- tree view: fullDB never, the base load deferred by combat redraws the tree
- tree view: a view opened in combat and closed before it ends still gets its load
- tree view: an item root's action bar sends crafts of its maker, and refuses an unlearned maker
- tree view: every Add to button's longest face fits its width at 6 px a character plus 16 (R9-TC2)
- tree view: a vendor's price is drawn in coins in the row's note, the source lines and the footer (SIM TS-6)
- tree view: a limited vendor line carries its stock
- tree view: the mat view's root stands alone, counts the recipes using the item, and acts on nothing
- tree view: a recipe root's craft counts lead its card, not the one-line status
- tree view: scrolled to the end, a line list whose lines carry a gap fills the pane to its last line
- tree view: the Have cell of a short node carries the bank and alts chip; the footer counts what to fetch
- tree view: the Have cell reads every node shape, the chip's marks bank first, absent counts as 0
- tree view: a node row's item icon is game icon art, cropped 0.08 a side (skinning-§11)

### test_slash.lua (8)

- slash: every entry is a positional triple
- slash: the reserved verbs are all present, `skin` directly after `config`
- slash: /tc lock and /tc unlock write `locked` through the seam and echo it
- slash: /tc test flips test mode, and again turns it off
- slash: the stub's one library string is pinned to the live major
- slash: on a library-absent load, /tc enable still lands through writeThrough
- slash: /tc help lists every verb the plan's M8 names, each with its description
- slash: help names the Recipe tree

### test_recipe_tree.lua (42)

- recipe tree: one frame, a child of UIParent in both placements
- recipe tree: docked and floating are 820 px wide, the tree pane is 330 and the right pane 490
- recipe tree: docked anchors past the side tabs at ProfessionsFrame's right edge; there is no edge tab
- recipe tree: never writes to ProfessionsFrame
- recipe tree: strata is ProfessionsFrame's while docked and HIGH while floating
- recipe tree: Placement reads the follower's visibility, not its shown flag
- recipe tree: the Recipe tree button's close is remembered, its open too, and tree.open is never written
- recipe tree: the close mark, Escape and /tc hide keep it closed across Professions windows until a show
- recipe tree: with Open with the Professions window off the host's show leaves it closed, and the button opens it
- recipe tree: the button shows this recipe when the tree shows another root
- recipe tree: tree.open is a schema row, default true, drawn on the Recipe Tree page
- recipe tree: docked hides with ProfessionsFrame and returns on its next show only when left open; floating stays
- recipe tree: the whole UI hidden (Alt+Z) leaves tree.open alone
- recipe tree: a profile whose tree.open is false leaves an open tree up; the next host show leaves it closed
- recipe tree: Escape (a plain hide) writes nothing
- recipe tree: Escape while docked closes both and keeps it open for next time
- recipe tree: closing test mode's sample window writes no tree.open
- recipe tree: dragging the docked title bar floats it where it was
- recipe tree: the dock mark docks and undocks
- recipe tree: docking with the Professions window closed stays where it floats and docks on the next show
- recipe tree: the binding opens it floating while the Professions window is closed, writing no tree.dock; Professions opening then docks it
- recipe tree: lock mark present; locked blocks drag-to-float and moving
- recipe tree: the dock mark draws its glyph while external-link waits on its file (D6)
- icons: every art name the code asks for is declared and shipped, or pending its restore (D6)
- recipe tree: the dock mark's tooltip follows the Professions window while floating
- recipe tree: a drag stop leaves the client's layout cache out (SetUserPlaced false)
- recipe tree: sends RECIPE_SELECTED on both callback shapes and follows it
- recipe tree: follows RECIPE_SELECTED; ShowItem pins it until ShowRecipe
- recipe tree: re-anchors past a side tab on every host show
- recipe tree: the host's show refreshes the tree, and a re-fired selection keeps its folds
- recipe tree: stood down, the window hides, writes nothing and the selection callback goes
- recipe tree: show, hide and toggle
- recipe tree: the body says what to do outside test mode
- recipe tree: `/tc tree <id>` opens the window on that item
- recipe tree: a refused `/tc tree <id>` pins nothing
- recipe tree: refused while disabled, with the disabled line
- recipe tree: the floating drop point is saved and read back
- recipe tree: a drag stop while locked saves no point
- recipe tree: floating, HIGH strata from the layers table, closed by Escape
- recipe tree: `/tc tree <link>` opens on the linked item; a word it cannot read prints the usage
- recipe tree: Compat.FrameStrata reads a frame's strata, MEDIUM when it cannot
- recipe tree: a drop anchored to another frame saves a point against the screen

### test_tree_reopen.lua (27)

- tree reopen: built from LargeSideTabButtonTemplate as the Professions window's child, Ability_Repair filling it
- tree reopen: the side tab's Ability_Repair is cropped 0.08 like every game icon (R10, skinning-§11)
- tree reopen: stays while the tree is open, checked; a click toggles the tree
- tree reopen: without the template it falls back to the Ka0s look
- tree reopen: a tab another addon adds where ours stands moves ours on the recheck, never under it
- tree reopen: the close mark, Escape and `/tc hide` each bring the tab with the host open
- tree reopen: the tab hides with the host and comes back with it, the tree with it
- tree reopen: a click opens the tree docked on the current recipe and writes no tree.open
- tree reopen: with no recipe selected a click shows the tree on what it had
- tree reopen: the floating tree closed with the host open shows the tab too
- tree reopen: never shown while the Professions window is closed
- tree reopen: with no side-tab column it stands where the docked tree starts, near the top, SIDE_DEFAULT square
- tree reopen: in the side-tab column it takes the column's size and spacing, under the last tab
- tree reopen: it takes the first gap in the column that holds it, and never overlaps another addon's tab on UIParent
- tree reopen: one frame starting inside the window's edge does not pull the button under the window
- tree reopen: a UIParent frame on the edge's line but above or below the window is not a column tab
- tree reopen: with no room left in the column it stands where the docked tree starts
- tree reopen: the tooltip `Open the Recipe Tree`
- tree reopen: the Ka0s fallback's hover shows a wash in the skin's hover color, a skin switch repaints it
- tree reopen: never writes to ProfessionsFrame and polls nothing
- tree reopen: hidden while stood down, back on stand-up
- tree reopen: test mode's sample window covers it, and its end brings it back
- tree reopen: nothing is built with no Professions window
- tree reopen: the tooltip says Close while the tree shows, Open while it does not
- tree reopen: a click the tree refuses leaves the button unchecked
- tree reopen: with no side-tab column the docked tree never starts under the button, even on the host's first frame
- tree reopen: the button moving into a column re-places the docked tree

### test_tree_chrome.lua (18)

- tree chrome: the title reads TradeCraft - Recipe Tree, docked and floating alike
- tree chrome: the title marks are shop, track, fold, dock, lock, minimize, settings, close; no swap mark
- tree chrome: the shop mark toggles the shopping list
- tree chrome: the track mark toggles the tracker, and the toggle is remembered
- tree rows: a recipe root and a crafted reagent with children draw as header bands in the heading token on list.header.bg
- tree rows: no row carries sub-text under its name
- tree chrome: the column header reads Reagent / Source / Have, painted by SortHeaderBar
- tree chrome: rows stripe every other row through ListRow; the hover and the selection are distinct washes, the selection with a gold edge
- tree chrome: every row has a tooltip
- tree rows: a reagent row's tooltip is the game item tooltip, then Need and Have, then one hint line; a recipe row keeps the Ka0s tooltip
- tree chrome: a repaint under a still pointer re-shows the hovered row's tooltip
- tree chrome: docked, a row's tooltip groups the Professions window with ours
- tree chrome: a row's name never runs under the Source and Have cells
- tree chrome: the footer is the library Footer, the roll-up left and v<version> right
- tree chrome: the Footer's pixel watch never reaches ProfessionsFrame (TC-07 retired)
- tree chrome: the Footer's pixel watch stops at our window (LibKa0s#132)
- tree chrome: the action bar holds Add to tracker ×N and Add to shopping list, no stepper, sending TRACK_ADD and SHOP_ADD
- tree chrome: the test strip docks under the title bar and pushes the column header down

### test_tree_fold.lua (9)

- recipe tree: one 1 px tc.paneHairline (the window border's) splits the panes, an equal gap each side, from the header to the footer
- recipe tree: the fold mark folds the right pane away to 342 px and back; a row selected while folded does not unfold it
- recipe tree: folding a floating window keeps its left edge; docked, the left edge stays on the host
- recipe tree: the fold survives a reload and a profile switch, copy or reset leaves it alone
- tree chrome: folded at 342 px the title never overlaps the marks
- recipe tree: the Recipe Tree page's Defaults puts a folded window back to 820, its left edge kept
- recipe tree: the panes are laid out in the body's width, so the folded tree pane has even margins
- recipe tree: the split reaches the top of the body; the column header spans the tree pane alone
- tree chrome: folded without the library's marks, the title stops at the fallback close button

### test_tree_nav.lua (23)

- tree rows: a plain click on a band folds and unfolds it; Ctrl-click, Shift-click and right-click keep their meanings
- tree rows: a plain click on the root band shows the recipe card and folds nothing; its chevron folds it
- tree rows: a double-click on the root band folds and unfolds the tree; on a nested band it adds nothing to the first click's fold
- tree rows: no row carries a ↗ mark or a go column; the Have cell sits at the row's right edge and the name ends before the cells
- tree rows: a 40-character name truncates before Source; a six-level chain indents and folds
- tree nav: Ctrl-click and the menu's first row show where a row's item is used; a node with no item has it disabled
- tree nav: Shift-click links to chat and opens nothing
- tree nav: Shift-click with the auction house open puts the item's name in its search box and searches
- tree nav: Shift-click on the legacy auction house fills BrowseName and searches
- tree nav: AH open with no Blizzard search box visible falls to the chat link quietly
- tree nav: AH open and the item not cached: the loading line, no search
- tree nav: the right-click menu offers Show where it's used, Show in Professions, Link to chat, Add to shopping list, Add to tracker
- tree nav: Show in Professions calls only C_TradeSkillUI.OpenRecipe, refuses in combat with one line, and is absent without the API
- tree nav: test mode acts on nothing through the menu or Ctrl-click
- tree nav: a window's hide closes its row menu; a stood-down menu row does nothing
- tree nav: Show in Professions is absent while a linked or guild profession is open
- tree nav: a Recipe tree item root offers Add to tracker and Add to shopping list on its maker while it is learned
- tree rows: a reagent's Ctrl-click selects it and opens its Used in tab; on the already-selected reagent it switches to Used in; the recipe root's Ctrl-click opens the mat view of its made item
- tree rows: folded, a reagent's Ctrl-click and the mat view unfold the right pane and show the Used in list
- mats bar: the mat view opens floating with the Professions window closed and docked with it open; in combat it opens with nothing protected; stood down it refuses with one line
- mats bar: a recipe picked in the Professions list takes the tree back from the mat view
- mats bar: in test mode a slot click leaves the tree's real state alone
- tree rows: a row with no item hints only its menu, never Ctrl-click or Shift-click

### test_recipe_card.lua (28)

- recipe card: skill-up chance is 1 at or below yellow, 0 at gray, (gray - skill)/(gray - yellow) between
- recipe card: without thresholds or skill the bar and chance hide, gray == yellow never divides by zero
- recipe card: client threshold fields win over LibKa0s-Recipes
- recipe card: thresholds fall back to LibKa0s-Recipes when the client lacks them
- recipe card: no thresholds when neither the client nor LibKa0s-Recipes has them
- recipe card: the card draws no Use text, even for an item with one (round 5c)
- recipe card: one source line per gathered reagent from ForeverDB; none for vendor or crafted reagents; none before ForeverDB loads
- recipe card: a merged node's zone is kept under all its ids, one look per source (LibKa0s#144)
- recipe card: a vein outside the curated table is a mining node with no skill (LibKa0s#144)
- recipe card: the cost table prices vendor first, then auction; the total sums the priced; the model's profit per skill-up = profit / chance
- recipe card: an unpriced reagent marks the total partial and withholds profit
- recipe card: a recipe of another profession reads no skill
- recipe card: late item data repaints the pane
- recipe card: at gray the profit lines read per craft
- recipe card: the reagent card shows held and needed in its header, its sources as waypoints on the Sources tab, and the recipes using it on Used in
- recipe card: the pane follows the selected row: a recipe row draws the recipe card, a reagent row the reagent card
- recipe card: a reagent's note (a cycle, the depth cap) shows muted on its card
- recipe card: building a card never loads ForeverDB
- recipe card: the pane's lines never wrap
- recipe card: a linked or guild view reads no skill, and a skill of 0 is none
- recipe card: a degenerate LibKa0s-Recipes record is none, an orange past yellow is clamped, and below orange the chance hides
- recipe card: a skin switch repaints the bar's segments and the loss color (Review Focus 1)
- recipe card: a reagent row picked before the made item loads drops the card's wait
- recipe card: a Profit / Loss section under Cost, each sale's price and its profit on rows of their own
- recipe card: RC.Profit, the per-craft profit at the auction house and at a vendor
- recipe card: RC.Profit is memoized per recipe until a price input moves
- tree rows: the recipe's band shows no count since the stepper went
- recipe card: the total reads Total, no Use section, no profit caption or cut note, the profit per craft

### test_recipe_card_layout.lua (25)

- recipe card: section heads Skill, Skill-up chance, Use, Gathered, Cost are header bands in the heading token, 8 px apart
- recipe card: a section's rows stripe every other row as the card list's, the first plain; the bar takes none
- recipe card: the bar has four segments sized by orange..yellow..green..gray, a marker at the skill, the four thresholds and You: N under it, no text inside
- recipe card: Skill range starts at N
- recipe card: the chance takes the band color (100% orange, then yellow, green, gray at 0%)
- recipe card: a gathered line names where the herb comes from, never the item twice
- recipe card: a node's skill is ForeverDB's by the object's id, and one nobody knows is left out, never 0 (LibKa0s#176)
- recipe card: the cost table right-aligns prices with coins, the source small and muted, and Total and the profits in gold, a loss in sem.danger
- reagent card: the icon header, then the Sources and Used in tabs, with no line sections
- recipe card: a real-shaped record (min 1, yellow 275, green 295, gray 315) opens the bar near yellow, its numbers never overlap and no range line reads 1
- recipe card: a tick number measured secret (the bar on a recipe tip, inside a tooltip) lays out by its character count, with no error
- recipe card: thresholds out of order draw no bar and the bar's scale is never empty
- recipe card: the bar's edge keeps its token's alpha
- recipe card: a long right-hand value is cut before the name is lost, and a gathered line's where is small and muted
- recipe card: a gathered reagent found only far away names no zone, and the zone is looked up once per zone change
- recipe card: a single reagent reads its name alone, the auction source reads AH, the chance goes through locales and every missing price is muted
- recipe card: the skill bar has an outer edge in tc.barOuter, a dark border, a 1 px gap between segments, and a gloss over each segment from tc.barGlossHi to tc.barGlossLo
- recipe card: a client that draws no gradient hides the gloss rather than covering the bands in white
- recipe card: the needle is a slim 2 px pin, 1 px past the bar each side, under one caret on the bar's top edge, with no glow
- compat: Triangle cuts a color texture into a triangle where the client offsets vertices, else falls back to the chevron art
- card header: a 44 px icon left of the name and the craft counts on the recipe card, and the need line on the reagent card
- card header: the icon shows the item's game tooltip; an enchant's, which makes no item, the line tooltip under its name
- card header: an enchant's recipe card shows the recipe's spell icon; a crafted reagent shows its note as the first sub-line
- recipe card: every section head and row explains itself in a tooltip on hover
- recipe card: the header's craft counts and the action buttons explain themselves on hover

### test_recipe_taught.lua (15)

- recipe taught: a recipe the character knows has no answer, nor has one nothing records
- recipe taught: a trainer recipe lists its trainers nearest first, the other faction's left out, both sides' and unknown ones kept
- recipe taught: every trainer the other faction's reads none recorded
- recipe taught: a pattern sold and dropped lists its vendors first, then the drops
- recipe taught: a pattern nothing sells or drops keeps its item and reads none
- recipe taught: of several patterns the item is the one with the best source
- recipe taught: a recipe a trainer and a pattern both teach is the trainer's, the pattern beside it
- recipe taught: no item and no ForeverDB row is a trainer's, none recorded
- recipe taught: before ForeverDB loads it reads loading and loads nothing, and the answer comes once it did
- recipe taught: an answer is kept until the zone, the recipes known, ForeverDB or the stand-down move it
- recipe taught: only a world drop's likeliest sources are ranked, and every one is counted
- waypoint: Rank orders by distance, then far, then unplaced, ties as given, on one read of the player
- recipe taught: a vendor ForeverDB also lists as a drop is one source, the vendor (REV-FIX)
- recipe taught: a vendor of the other faction alone is left out, its drop row with it (REV-FIX)
- recipe taught: a pattern with no other source names the quests that reward it (REV-FIX)

### test_recipe_card_taught.lua (13)

- taught by: a trainer recipe names the nearest trainer, its zone and how many more
- taught by: a trainer recipe with no trainer recorded says so
- taught by: a pattern recipe names the pattern, its best source and the zone
- taught by: before ForeverDB is readable the row says why there is no name yet, and nothing loads
- taught by: the tooltip has the profession and skill, eight names with their zones, and how many are left
- taught by: the tooltip says how a pattern comes, and lists the pattern of a recipe a trainer teaches
- taught by: a recipe the character knows has no section and no Not learned
- taught by: learning the recipe takes the section and Not learned off the open card (Review Focus 5)
- taught by: 25 trainers on another continent still name one, and a second paint reads no spot (Review Focus 4)
- taught by: a click on the row sets a waypoint to the trainer named, and a row with no position sets none
- taught by: a pattern the client has not cached is asked for, and its name repaints the row
- taught by: a pattern from a quest names the quest and says so, with no waypoint (REV-FIX)
- taught by: a zone change names the nearest from there on a card left open (REV-FIX)

### test_reagent_card.lua (17)

- reagent card model: sources fold into Drops, Vendors, Gathering nodes, Crafted and Other, only the kinds present, in that order, drops by chance highest first
- reagent card: the card is the icon header, then Sources and Used in tabs with their counts; Sources is the default on each new reagent
- reagent card: Sources rows show Source, Zone and Chance / Price under a SortHeaderBar header, 24 px high, striped, with a folding band per kind and its count
- reagent card: Used in rows show Recipe, Uses, Status and Can in the used-in tree's order (known first), Known in sem.good and Not learned in text.muted
- reagent card: a source row's tooltip names the source, its type, level and zone, the chance or price, the nearest spot, then the hint; a click sets a waypoint where a spot is known and Shift-click links
- reagent card: a Used in row's tooltip is the crafted item's game tooltip with the need line and a hint; a click opens that recipe in the tree, pinned; Shift-click links
- reagent card: 200 drops scroll inside the pane, the wheel stops at both ends, and only painted rows look up a zone
- reagent card: a reagent with no sources reads one line in the list and its tab reads Sources 0; before ForeverDB loads it reads Source needs ForeverDB
- reagent card: a rebuild keeps the tab and the scroll for the same reagent; folding and unfolding the pane keeps the tab
- reagent card: on Sources only the Used in count is read; its rows are built when the tab opens, not on each rebuild
- reagent card: a repaint shows a row's tooltip only while the pointer is over it
- reagent card: the Sources footer offers a waypoint only when a row can set one, the link alone for crafted rows, and nothing under a message
- reagent card: the Chance / Price column fits a gold, silver and copper price, and the zone gives it the room
- reagent card: without the library a tab marks its selection with an underline in an owner token
- reagent card: the list has an always-shown scroll bar whose thumb follows the scroll and moves it
- reagent card: a scroll-bar drag that leaves the offset where it is repaints nothing
- reagent card: the Sources and Used in tabs explain themselves on hover

### test_prices.lua (6)

- prices: Auctionator absent, raising or unscanned reads nil; the card says no auction data and stores nothing
- prices: the auction read asks Auctionator.API.v1.GetAuctionPriceByItemID with the caller id TradeCraft
- prices: Unit prefers the best vendor, then the auction price
- prices: Vendor reads ForeverDB's sources through Classify:BestVendor, only while ForeverDB is loaded, and TreeModel uses the same function
- prices: the sell price is nil for an uncached item or a raising read
- prices: SourceText words a reagent's source with its price: gathered as AH coins, vendor never AH, test mode's sample with no Auctionator read (R8-TC1)

### test_matsbar.lua (49)

- mats bar: the model is empty with empty bags, so a locked bar hides
- mats bar: unlocked, it stays on screen to be placed, its drag strip shown
- mats bar: `/tc bar` flips bar.enabled through the seam
- mats bar: visibility follows combat
- mats bar: the combat-start edge counts before lockdown begins (events-frames-taint-§2)
- mats bar: scale and opacity from the Master controls
- mats bar: reset position forgets the drop point
- mats bar: SetLayout writes bar.layout and refuses a bad value
- mats bar: held-only model, stacks summed, non-mats and empty categories left out
- mats bar: category order from profile
- mats bar: a stored order missing categories still lists every held one
- mats bar: top item is most-held, items listed most-held first
- mats bar: hidden items excluded, and unhiding brings them back
- mats bar: the model re-reads the bags after BAGS_CHANGED
- mats bar: a slot tooltip is the game item tooltip (SetItemByID on GameTooltip, placed beside the bar) with no TradeCraft block, then the shopping-list need, then one hint line
- mats bar: a slot the shopping list does not need says what is held, block on or off
- mats bar: an uncached slot item refills on GET_ITEM_INFO_RECEIVED while hovered
- mats bar: a client refresh of a slot's item tooltip keeps its extras, the hint still last
- mats bar: the slot's extra lines wrap, its click hints stay one line
- mats bar: an uncached slot item is asked for once however often its slot is hovered
- mats bar: a slot click opens the Recipe Tree's mat view, the mat as the only band and the card on Used in; Shift-click still links and Alt-click still hides
- mats bar: Shift+click links the item, Alt+click hides it
- mats bar: a right or middle click takes no left-click action
- mats bar: Shift+click says why it cannot link (no chat box, or the item still loading)
- mats bar: a click in combat still works (no secure template, nothing protected)
- mats bar: uncached item renders a placeholder, asks once and refreshes on ITEM_DATA_LOAD_RESULT
- mats bar: test mode sample data replaces the bags and shows the strip
- mats bar: stand-down hides the bar and its flyout
- mats bar settings: the page has General, Layout, Look, Counts and names, Items and Order tabs, and every new row is a schema row with a default
- mats bar settings: every row but Show the mats bar is dimmed while the bar is off; each layout's own rows switch with it
- mats bar settings: Layout draws only the rows its layout uses, and the Scale mirror once after the last of Bar
- mats bar settings: General leads with the unheaded switch, then Visibility; Look and Layout keep their subsections
- mats bar settings: no section passes 12 rows, no tab 6 sections (options-ui-§34)
- mats bar settings: under the grid, Look says why its flyout settings are gone (options-ui-§22)
- mats bar settings: every row the bar's switch dims names it, with its location off the General tab
- mats bar settings: the page's Defaults tooltip leads with the player's lists it resets
- mats bar: MoveCategoryTo moves one category to a new place and writes the whole order
- mats bar page: the category order is a pooled drag list (options-ui-§18, LibKa0s#161), a drop writes through the seam
- mats bar page: the Never show list on the Items tab shows each hidden mat and Remove brings it back
- layers: every SetFrameLevel offset in core/, modules/ and settings/ names a LAYERS.LEVEL member
- mats bar: account off or no source, the model is the bags-only one (Review Focus 1)
- mats bar: account mats rank by the first location in the Locations order that holds them
- mats bar: reordering Locations reorders the ranks
- mats bar: an unticked location counts toward neither the total nor the rank
- mats bar: with Bags unticked a bag mat still shows, ranked last, its bags count live (Review Focus 3)
- mats bar: away is true only for a mat none of is in the bags but some is elsewhere
- mats bar: Never show hides an account mat; Always show keeps one held nowhere grayed, with no total
- mats bar: a category's account total is the sum of its items' totals
- mats bar: HOLDINGS_CHANGED rescans, and recounts in place while the shape holds (Review Focus 4)

### test_matsbar_layout.lua (20)

- mats bar: bar layout, one button per held category with its top icon, total and label
- mats bar: layout switch rebuilds without leaking frames (Pool)
- mats bar: grid layout, one row per category, sorted by count or by name
- mats bar: the flyout has no header and no hint line
- mats bar: six mats are one column, seven are rows of four, thirty clamp to the screen; the biggest stack is nearest the bar
- mats bar: the flyout opens on hover out of combat only and builds no secure frame
- mats bar: in combat a hover on another category lets the open flyout close after its grace
- mats bar: the flyout lays its slots from the corner by the button in all four directions, sideways on a vertical bar
- mats bar: the flyout opens upward low on the screen and downward high on it
- mats bar: with bar.flyout on click, hover does nothing and a click toggles
- mats bar: the flyout is a popup one strata above the bar (frame-layering-§1)
- mats bar: in click mode a press outside the flyout closes it, a press on it does not
- mats bar: a refused flyout listener is recorded, not raised, and the flyout still opens
- mats bar: a category label is one step wide and one line
- mats bar: bar grows right, left, up or down and wraps after N in the wrap direction
- mats bar: the flyout grows auto (away from the edge) or in the chosen direction; column max and rows-of follow the settings; sort by count, name or quality
- mats bar: a bag change that keeps the bar's shape does not lay it again, and new counts land in place
- mats bar: an open flyout takes a bag change's new stacks without the bar being laid again
- mats bar: the grid keeps its slots through a bag change of counts alone
- mats bar: a category button shows the category's bags total and its account total; a category held only elsewhere is dimmed

### test_matsbar_look.lua (39)

- mats bar: a slot is a square icon with a black edge, the count in the HUD face at the bottom right and a label under it
- mats bar: the bar's backdrop paints bar.bg and bar.border
- mats bar: the grid layout draws the same slot
- mats bar: the drag strip reads TradeCraft - Mats bar while unlocked
- mats bar: the backdrop's edge follows the skin's bar border, one flat pixel under None
- mats bar: backdrop and border on or off, their colors follow the skin through a companion, a custom color survives a skin switch, the companion returns to skin
- mats bar: Use class color draws the backdrop and border in the player's class, ahead of the skin, the stored alpha kept (LibKa0s#135 S-2)
- mats bar: Use class color with a class that does not resolve falls through to the skin, then the swatch
- mats bar: a skin's real border style wins over Show bar border, read through S.BarBorder
- mats bar: the category accents keep their hue under every skin (skinning-§9 meaning colors)
- mats bar: an item's quality falls back to GetItemInfo's third answer
- mats bar: a repaint re-styles a slot only when its look changed; a skin switch re-styles every slot
- mats bar: slot border by quality, category or skin; icon zoom trims the texcoords; count and label positions and size
- mats bar: show always, out of combat only or on hover; fade alpha when not hovered; combat alpha
- mats bar: an open flyout holds the bar's fade until it closes
- mats bar: the account total sits in the corner mirrored from the count, in the count's color, hidden with counts off or no total (Review Focus 5)
- mats bar: a mat held only elsewhere is dimmed, not desaturated, its 0 gray; one held nowhere is desaturated with no total
- mats bar: the counters start on the skin, the count at 12 and the total at 10, both in hud.text (ML-01, Review Focus 1)
- mats bar: a picked font, size, color, flags or shadow styles its own counter only (ML-01)
- mats bar: the count's X and Y nudge it; the total mirrors on auto, or sits at a fixed point with its own nudge (ML-01)
- mats bar: by default the count stacks over "/total" in the count's corner; the nudges move the pair and the second line (MS-01)
- mats bar: a stacked count with no total sits in its corner alone, and stacks again when a total comes back (MS-01)
- mats bar: the Account total rows are dimmed while the account mode is off, the Bags count rows while counts are off (ML-01, Review Focus 3)
- mats bar: a counter's face is set only when its look changed (ML-01, PF-TC-01)
- schema: the slot look is a composed Border block and a composed background color pair, defaults from the tree (ML-02)
- mats bar settings: the slot look's rows dim with what they govern (ML-02)
- mats bar: at defaults every slot wears today's edge and no background (ML-02, Review Focus 1)
- mats bar: the slot border's style, thickness and color apply to category, flyout and grid slots (ML-02)
- mats bar: the slot's own edge sits over the library's HUD edge and under the counters (ML-REV)
- mats bar: Item quality and Category still win the edge's color, the style and thickness the group's (ML-02, Review Focus 4)
- mats bar: the slot border's and background's colors resolve class, then the skin, then the swatch (ML-02)
- mats bar: a slot background insets the icon so it shows as a frame, past our own edge (ML-05)
- mats bar: a skin switch repaints the slot edge and background; a repaint sets neither again (ML-02)
- schema: the flyout's own look is a switch and a backdrop and border block mirroring the bar's, under Look > Flyout (ML-03)
- mats bar: with its own look off the flyout wears the bar's backdrop and border byte for byte (ML-03, Review Focus 5)
- mats bar: with its own look on the flyout draws its own fill, edge, thickness, class color and skin companions, the bar unchanged (ML-03)
- mats bar settings: the flyout's own rows are dimmed while its own look is off (ML-03)
- mats bar: a skin switch repaints the flyout's own look; a real skin style wins its border at thickness 0 (ML-03)
- mats bar: a setting change repaints the open flyout's backdrop (ML-03)

### test_matsbar_items.lua (23)

- mats bar items: an override moves an item to another category, built-in or custom
- mats bar items: always-show items stay at count 0, grayed
- mats bar items: mode always shows only the whitelist; an empty whitelist shows a one-line hint
- mats bar items: never show hides, and Alt-click adds to it
- mats bar items: removing a custom category returns its items to their natural category and the order list stays valid
- mats bar items: the add box takes a name, an id or a link; an unknown name is refused with a line
- mats bar: a slot's right-click menu offers Move to category, Always show, Never show and Open the shopping list; a category button's offers Open the shopping list and Mats bar settings
- mats bar: in combat the menu opens but writes nothing protected
- mats bar items: a category name is counted in letters, not bytes
- mats bar items: the empty whitelist's hint follows the label size
- mats bar items: a non-mat on Never show reads Other; an unknown id is refused; a mat added to its own category says so
- mats bar items: the Items tab dims while the bar is off, and My categories refuses in combat
- mats bar: Mats bar settings follows combat while its menu is open
- mats bar page: no note sits flush on the control under it, on any tab (LibKa0s#127)
- mats bar page: Defaults confirms first, names the curated lists, and refuses in combat (options-ui-§13)
- mats bar: Locations lists the stored order with each tick, and repairs an old or partial list
- mats bar: AccountActive needs the switch on and a source that can enumerate
- locations list: Moved is pure, and moves one entry
- locations list: the Items tab leads with Locations: the switch, the help, then the list in the stored order
- locations list: a move stores the whole order, a box stores its own location's tick
- locations list: in combat a move and a box write nothing
- locations list: rows dim while the account count is inactive, and the tooltip says why
- locations list: the page's Park parks the list's host with the Order tab's

### test_save_boxes.lua (8)

- save box: New category name starts empty with a muted Add inside it, and no Add button stands beside it
- save box: a typed category name is not stored by leaving the box, a refresh, a redraw or the page closing
- save box: Enter adds the category, and so does the Add inside the box; each empties it after a green Saved
- save box: Escape empties the name box and lets go of the keys, for good
- save box: a refused category name stays in the box, not saved, with one line saying why
- save box: a category name saved in combat is refused and stays; it adds after the fight
- save box: a profile switch drops an unsaved category name, there and back
- save box: with the bar off the name box is dimmed and its Add does nothing; the text is kept

### test_matsbar_header.lua (23)

- mats bar header: on, the slots sit 24 px lower and the bar is 24 px taller; off, sizes and places are the old ones, in both layouts
- mats bar header: the header off, the bar never narrower than its own layout
- mats bar header: a pick writes bar.account through the seam and the lit side follows; the lit side writes nothing
- mats bar header: with no data addon Account is disabled, writes nothing and names the two addons
- mats bar header: a data addon that goes away lights Character and dims Account, the saved setting untouched (Review Focus 2)
- mats bar header: in character mode a data addon that comes or goes relights the switch with no walk of the account
- mats bar header: a source that cannot list the account leaves Character lit
- mats bar header: the switch is two icons at the right at every width, the title goes when it does not fit, and both sides still take a click (Review Focus 1)
- mats bar header: the empty list's hint line and an empty unlocked bar clear the header
- mats bar header: picking Character with empty bags keeps the header up, so the switch can go back
- mats bar header: it draws under every skin, its colors the skin's, and a skin switch repaints it
- mats bar header: its title takes the HUD face, so Ignore fonts covers it, and a plain repaint sets none
- mats bar header: test mode's switch flips the sample, with no data addon
- mats bar header: a recount in place leaves it alone, and it is one frame for good
- mats bar header: stood down, a pick writes nothing
- mats bar header: a click on the switch in combat with a flyout open raises nothing, and the flyout follows the new counts (Review Focus 3)
- mats bar header: the strip takes no mouse, and a side under the pointer holds the bar's fade
- mats bar header: the bar's edge sets how far in it sits
- mats bar settings: Show header closes Look > Backdrop and border, on by default, dimmed while the bar is off, and reaches the bar at once
- mats bar header: a flyout opening up from the top row clears the header, so the switch stays in reach (REV-FIX)
- mats bar header: the hover close waits long enough to cross the header, whatever the delay is set to (REV-FIX)
- mats bar header: a data addon that cannot list the account leaves Account disabled in character mode too (REV-FIX)
- mats bar header: a side's tooltip opens centered above its icon, not beside the bar (TC-32)

### test_icon_crop.lua (6)

- icon crop: the seam publishes the library's crop, its floor, CropIcon, SetIcon and IconText
- icon crop: the library-absent arm crops the same 0.08 (feature-detected fallback)
- icon crop: the bank and alt marks are inline markup cropped 8..92 of 100, not 5..59 of 64
- icon crop: the mats bar's zoom defaults to 8% and draws floored at the crop; nothing saved moves
- icon crop: every icon-art site calls the seam; no hand-written crop is left (anti-pattern #140)
- icon crop: the tracker toast's item icon is cropped

### test_waypoint.lua (20)

- waypoint: nearest spot on the player's continent
- waypoint: a source on another continent still answers, flagged far
- waypoint: a map on another instance is probed once, not once per spot
- waypoint: objects read object spots, a container has none
- waypoint: a merged source picks the nearest spot of all its ids (LibKa0s#144)
- waypoint: never loads ForeverDB to find a spot
- waypoint: To points the arrow at the picked spot
- waypoint: To on a source with no spot says so and sets nothing
- waypoint: the stand-down suspends the arrow and the stand-up resumes it
- waypoint: stub when library missing
- waypoint: Chat only writes the one shared set line and builds no arrow (LibKa0s#141)
- waypoint: the library's shared list, Resolve and TomTom adapter; no copy of its own (LibKa0s#141, R14)
- waypoint: with TomTom loaded the default hands the spot to TomTom, draws no arrow and says so in one chat line (R8-TC3)
- waypoint: TomTom chosen but not loaded draws the arrow and names it in chat; the arrow chosen with TomTom loaded draws the arrow (R8-TC3)
- waypoint: TomTom raising falls back to the arrow (R8-TC3)
- waypoint: a provider other than the arrow clears an arrow already up
- waypoint: a profile switch to one with Chat only clears the arrow
- test mode: the waypoint arrow shows its sample under a strip, and off hides it, a real target waiting under it
- test mode: the waypoint sample shows only while the arrow shows waypoints: an arrow already built stays dark under Chat only and under TomTom loaded (R8-TC3)
- test mode: the stand-down hides the waypoint arrow's sample strip, and a second sample reuses it

### test_tooltip.lua (28)

- tooltip: the post call is registered once, through TooltipBlock
- tooltip never triggers a load
- tooltip: IsForbidden skip
- tooltip: a secret item id is skipped
- tooltip: elsewhere the block is at most two lines, with no brand line, no Hold Shift line and no recipe names
- tooltip: in combat only the cheap lines
- tooltip: a crafted item says Crafted from the recipe table without ForeverDB
- tooltip: used in N of your recipes, with no recipe names
- tooltip: Shift still lists every source
- tooltip: a gathered item's line carries its auction price as AH coins, a vendor item's never (R8-TC1)
- tooltip: a vendor's price is drawn in coins, on the badge line and under Shift (SIM TS-6)
- tooltip: an item that is no mat and no reagent gets no block
- tooltip: tooltip.enabled off writes nothing
- tooltip: falls back to OnTooltipSetItem without TooltipDataProcessor
- tooltip: ForeverDB missing, failing or reshaped falls back and raises nothing
- tooltip: refills of one item build its lines once, ranking the vendors once
- tooltip: no first recipe-index build inside combat
- tooltip: the recipe index warms in the idle slot after the loading screen, never on the stand-up's next frame
- tooltip: a warm spent while stood down is queued again at the next stand-up
- tooltip: library-absent fallback skips comparison tooltips
- tooltip: TradeCraft's own surfaces get the item tooltip with no TradeCraft block, then the need line, then one hint line
- tooltip: without TooltipBlock our own surfaces get no block either
- tooltip: tooltip.enabled off leaves our own surfaces' lines in place
- tooltip: a fill is one tooltip bracket
- tooltip: the block is written by the library's line roles, a badge keeping its meaning color (LibKa0s#142)
- tooltip: the idle warm builds the recipe index stepped, never in the job's frame, and the stand-down cancels it (LibKa0s#158)
- tooltip: a combat fill reads the index another addon's build made ready (IndexReady, LibKa0s#158)
- tooltip: Show where it comes from and Show recipes that use it each pick a line; with both off there is no block

### test_shopping.lua (37)

- shopping only vendor leaves
- shopping: a gathered herb some vendor also sells is not to buy
- shopping: adds merge, each recipe named once
- shopping: SHOP_ADD from the tree footer or a badge button adds through the bus
- shopping: an add before ForeverDB loads asks for it, queues the add and never loads in the click's frame
- shopping: an add in combat before ForeverDB loads lands after the fight, once
- shopping: with ForeverDB loaded, an add in combat lands at once
- shopping: an add waiting on the load is dropped by the stand-down
- shopping: Remove and Clear
- merchant match caps at available
- BuyMerchantItem never called without click
- shopping: Buy passes min(n, available, maxStack) and keeps the rest listed
- shopping: Buy checks the merchant index again before buying
- shopping: Buy refuses in combat and buys no unchecked row
- shopping: rows the vendor does not sell are grayed, not sold here
- shopping: auto-open only if the vendor sells something on the list (setting)
- shopping: the window comes down with the addon
- shopping: the window's total is the library Footer's status line
- shopping: the window is HIGH strata, opened on demand (frame-layering-§1 T4, owner ruling 2026-12-04)
- shopping: uncached item
- shopping: ForeverDB missing, failing or reshaped lists nothing and raises nothing
- shopping: one held stack counts once across adds
- shopping: a refused buy leaves the row listed, and Buy waits for it to settle
- shopping: Buy stops at the money and says so once
- shopping: a bundle item is bought in whole bundles
- shopping: MERCHANT_UPDATE auto-opens once a visit when the slots arrive late
- shopping: an add in combat or without ForeverDB says why, not that nothing is needed
- shopping: the window takes the plan's colon call and lists sold rows first
- shopping: an item whose load failed reads Unknown item
- shopping: an unlearned sub-recipe's vendor mats are not listed
- shopping: vendor mats do not depend on tree.depth
- shopping: SetNeed down to what the bags hold takes the item off; a need of 0 or less removes it
- shopping: with Loot History, what the bank and alts hold is not left to buy
- shopping: a bank withdraw does not take off an entry still short
- shopping: - down to what bank and alts cover hides the entry; turning Count the bank and alts off shows it
- shopping: turning Count the bank and alts on hides a covered entry and off shows it again
- shopping: a data addon counting the bags twice hides an entry, never deletes it

### test_shopping_window.lua (28)

- shopping: titled TradeCraft - Shopping List; minimize, settings then close, the title fitted clear of them
- shopping: the column header reads Item / Need / Price
- shopping: rows stripe, hover, and show a tooltip naming the item, the recipes it is for and its price
- shopping: Later and Buy sit in the action bar above the Footer; the Footer's left line is the total and its right line v<version>
- shopping window: the Footer's pixel watch stops at our window
- shopping: a hovered row the window closed on reopens with no hover and no tooltip
- shopping: a hovered row its item left hides its tooltip
- shopping: the leave hides the row's tooltip, and a repaint under a still pointer shows it again
- shopping: an unsold row's tooltip reads not sold here and the recipes it is for
- shopping: the Need column reads what the list needs, not the vendor's stock
- shopping: a row's tooltip lists at most TIP_FOR_MAX recipes, then +N more
- shopping: a row's tooltip opens beside the window and the merchant
- shopping: the window's height follows the chrome's layout and a skin's title height
- shopping: the Price cell, the row's tooltip and the total are drawn in coins (SIM TS-6)
- shopping: the Price cell is wide enough for gold, silver and copper
- shopping window: its title bar drags it, never locked, and the drop is remembered per character
- shopping window: away from a vendor it opens at the remembered point; at a vendor beside the merchant
- shopping window: movable and clamped on screen from its build
- shopping: SHOP_ADD (every Add to shopping list) adds the recipe and opens the list
- shopping window: each row's − + × under the pointer change the need and remove
- shopping window: a row released under the pointer (× on the last row, Escape) comes back with its controls hidden
- shopping: SHOP_ADD that adds nothing opens no list
- shopping window: a drop anchored to another frame saves a point against the screen
- shopping window: the − + × art draws at one small size, the − cropped to its ink so all three read alike
- test mode: the shopping window opens on its sample list under its strip, buys nothing, and off takes it down
- test mode: the shopping sample shows a price over 10 gold and a row not sold here
- shopping: a Shift left-click on a row links (or AH-searches) its item; a plain click does nothing
- shopping: a row's item icon is game icon art, cropped 0.08 a side (skinning-§11)

### test_tracker.lua (32)

- tracker: Add, the per-character list and TRACK_CHANGED
- tracker: TRACK_ADD from the tree footer tracks through the bus
- tracker: progress reads the leaves, sub-recipes expanded
- tracker: a held crafted reagent is one satisfied leaf
- tracker: kinds come from the classification
- tracker progress and toast once
- tracker: craftable through known sub-recipes counts
- tracker: x3 with one direct craft and a known sub-recipe for the rest toasts
- tracker: tracker.toast off shows no toast
- tracker: one header per recipe and one bar per leaf
- tracker: movable while unlocked, held while locked
- tracker: a profile switch repaints the lock mark
- tracker: an item whose load failed reads Unknown item
- tracker: a bag change re-checks inside the tracker bracket
- tracker: the list and its toast come down with the addon
- tracker: uncached item
- tracker: a title band TradeCraft - Tracker with lock, minimize, settings and close marks
- tracker: one header band per tracked recipe, folding on its own
- tracker: a mat row's bar is trough, fill and centered have / need, in the done color when complete
- tracker: a skin switch repaints the bands and bars
- tracker: it updates in combat and takes nothing protected
- tracker: its close mark is remembered per character, so a reload does not bring it back
- tracker: with char.trackerOpen false in the store it stays away after a reload; a Track or /tc track opens it and remembers
- tracker: each band's − + × change the crafts and remove, and a control's click does not fold the band
- tracker: a band repainted away from the pointer has its controls hidden
- tracker: a Track, − or + lays the list out once
- tracker: a drop anchored to another frame saves a point against the screen
- tracker: drawn above the Recipe tree, docked or floating
- tracker: a Shift left-click on a mat row links (or AH-searches) that mat; a plain click does nothing
- tracker: a recheck that moved nothing repaints no line; a moved bar repaints in place; one build per state
- tracker: Tracker opacity is the list's alpha, 100% by default, 10% at the least, a change showing at once
- tracker: Hide in combat takes the list down for the fight and brings it back; off, combat changes nothing

### test_tracker_toast.lua (11)

- tracker toast: the card reads icon, quality name ×N, profession and skill, difficulty, chance and the click hint
- tracker toast: a gray recipe says no skill-up; a partial chance reads as a percent
- tracker toast: with no skill read the difficulty part drops out and the profession stays
- tracker toast: in combat the hint says it opens when combat ends
- tracker toast: a left click opens the recipe in Professions and closes the toast
- tracker toast: in combat the click waits (TreeNav's line) and the toast stays; a failed open says so
- tracker toast: test mode's preview never opens anything on a left click (a left drag places it)
- tracker toast: hovering the card shows the made item's tooltip
- tracker toast: Toast duration is how long it stays, 8 seconds by default, 2 to 30, read as each one shows
- tracker toast: test mode drags it and saves the place; outside test mode it does not move; the page Defaults puts it back
- tracker toast: letting go of a drag is not a click

### test_minimize.lua (21)

- minimize (before): the shopping list shows its header, body, action bar and Footer, its height from its rows
- minimize (before): opening and repainting the shopping list writes no saved point
- minimize (before): the tracker lays a band per recipe and a row per mat, its height from them
- minimize (before): a floating Recipe tree is FLOAT_H tall with its body shown; docked it spans the host
- minimize: the shopping list's mark folds it to its title bar and back, the saved point untouched
- minimize: a folded shopping list stays folded through a repaint, a list change and a reopen; its face turns only on a change
- minimize: the folded state is the profile's: a switch expands a list the other profile never folded, and back
- minimize: a folded shopping list opening away from a vendor stands by the top its rows would give it
- minimize: the shopping list folds in combat (nothing on it is secure)
- minimize: test mode's strip hides with a folded shopping list and comes back on the expand
- minimize: a floating Recipe tree already folded when test mode starts reads TEST on its title bar; the end takes it away, still folded
- minimize: the tracker's mark folds it to its title band; no band or row is laid, a Track keeps it folded
- minimize: a folded tracker opens at its saved point by its top edge, the point untouched
- minimize: a folded tracker in test mode keeps its HUD strip on its top edge, and its title stays plain
- minimize: the Recipe tree's mark shows only while it floats, inward of settings
- minimize: a floating Recipe tree folds to its title bar by its top edge, writing no point; the details fold stays
- minimize: a docked Recipe tree lays out expanded with tree.minimized on, and folds when it floats
- minimize: test mode's sample Recipe tree lays out expanded and its mark moves nothing
- minimize: a window dropped while folded saves its top-left, so the title bar stays put expanded and after a reload
- minimize: a window dropped expanded still saves the point the client gave it
- minimize: every minimized row is a profile bool drawn by no control, default false

### test_window_scale.lua (7)

- window scale: three settings, 0.5 to 2 in steps of 0.05, 1 by default, each beside its window's rows
- window scale: a change reaches the open window at once and keeps the place it was dropped at
- window scale: a drop of a scaled window saves the screen's units
- window scale: folding the scaled tree's details keeps its corner where it stands
- window scale: a scaled window folded to its title bar stands by the top it had expanded
- window scale: the docked tree keeps its gap from the Professions window at any scale
- window scale: a profile switch brings each window to the new profile's scale

### test_fade.lua (16)

- fade: the General page's Window tab carries the fade rows, after Master controls and before the skin
- window tab: Tool window scale is the fourth row, 0.5 to 2, default 1, in this addon's words
- window tab: Tool window scale's tooltip names this addon's own tool windows and Master scale
- window tab: a new Tool window scale reaches the open debug console at once
- fade: the owner's config is the profile's Window tab, read at every show and hide
- fade: the debug console follows the Window tab
- fade: the shopping list fades in and out; a second press during the fade-out reverses it
- fade: 0 s and the setting off show and hide the shopping list at once
- fade: the tracker fades in and out with its toggle; a second press during the fade-out reverses it
- fade: the floating Recipe tree fades in and out; a second press reverses; the player's close lands at the fade's end
- fade: a docked Recipe tree closing with the Professions window mid-fade keeps the player's close
- fade: the stand-down takes the Recipe tree down at once, writing nothing
- fade: the mats bar fades in to its opacity and out when it is no longer wanted; a lock press mid-fade reverses
- fade: the profession chooser fades in, and out after a pick, which is not a dismissal
- fade: a silent hide takes the profession chooser down at once, mid-fade included, neither dismissed nor followed by the skin picker
- fade: test mode fades the shopping list, the tracker and the mats bar in and out, and the test-opened Recipe tree in; its hide lands at once (FF-2's quiet hide)

### test_probe.lua (8)

- probe: the report lists every fact the plan names
- probe: a present path reads by its type and an absent one as missing
- probe: events seen are counted and the schematic fields recorded
- probe: `/tc probe` writes the report to the debug console with one chat pointer
- probe: on a library-absent load the report streams to chat with no pointer
- probe output lists all facts
- probe: reports the recipe-info field names, GetProfessionInfoByRecipeID, the profession skill read, GetItemSpell, GetSpellDescription, ContinueOnSpellLoad and Auctionator.API.v1
- probe: the dispatcher counts every feature event, whichever module handles it

### test_test_mode.lua (36)

- test mode: on opens the tree window and the bar on the samples, each with its strip
- test mode: off takes down the window it opened and leaves one the player opened
- test mode: refused in combat, and combat ends it
- test mode: the bar sample is real ids with invented counts, its totals and tops worked out
- test mode: nothing is stored
- test mode: the bar sample is the mockup's mats, in the default category order under the default setting
- test mode: the tree sample is the mockup's Bronze Tube x3
- test mode: the recipe card shows the sample card, with its bar
- test mode: the sample card names real trainers, read from no live source and with no waypoint
- test mode: the tracker shows the mockup's sample under its strip, and off takes it down
- test mode: the tracker's close mark and /tc track leave the sample alone
- test mode: a sample item's tooltip block reads the mockup's lines
- test mode: a folded tree shows the sample unfolded, and the fold mark moves no state
- test mode: the reagent card shows the header, both tabs and the sample lists; a row's click and Shift-click do nothing
- test mode: the samples draw a vendor's price in coins, as the live surfaces do (SIM TS-6)
- test mode: a vendor reagent's header prices it as its sample row does (Weak Flux, Vendor · 2c), not at the badges' sample price
- test mode: each reagent row's card lists that reagent's own sample sources and recipes
- test mode: every sample Used in recipe takes the item it is listed under
- test mode: every sample shopping row is for a recipe that takes its item, by the amount it needs
- test mode: Used in calls the sample recipe not learned, as its card does
- test mode: the reagent sample's zones are the client's map names
- test mode: the bar sample follows bar.order
- test mode: the Herb flyout overflows into rows and shows a grayed mat at 0
- test mode: a four-digit category total reaches the button's count
- test mode: the Ready to craft toast previews once with a test marker, and off removes it
- test mode: the gathered and crafted sample items' tooltip blocks carry their badge tokens
- test mode: the gathered tooltip sample carries the AH price as the live line does (R8-TC1), with no Auctionator read
- test mode: the composed row declares default = false itself (OptionsComposeMaster 2)
- test mode: Reset all settings ends it
- test mode: never draws the player's real name or realm (LibKa0s#138)
- test mode: the bar sample carries account totals, each category's account the sum of its items' totals
- test mode: Count the whole account off samples the bags-only bar
- test mode: Linen Cloth's slot and Cloth's button carry a stacked total
- test mode: the Herb flyout ranks two away mats after the bag mats, bank before alt
- test mode: the bar sample weighs each mat's holdings through the Locations list
- test mode: the Ready to craft preview draws a difficulty and a skill-up chance on a character without Engineering

### test_announce.lua (8)

- announce: OnEnable registers TradeCraft with the ForeverDB load and the recipe index as its shared jobs
- announce: the host prints through the addon's own chat printer
- announce: the setting is a General > Master controls row, a bool defaulting on
- announce: enabled() reads off while the setting is off
- announce: stood down reads off and unhosts; the stand-up hosts again
- announce: perf-held reads off
- announce: test mode reads off
- announce: an older winning Stepper copy with no Announce is left alone

### test_launcher.lua (5)

- launcher: the object is the brand, the 128 px logo, registered once OnEnable runs
- launcher: left-click opens the settings panel through the same opener as /tc config
- launcher: the menu is Enabled, Locked, Test mode, Show window, Mats bar in that order (launcher-§2)
- launcher: each entry runs the verb's own handler and reads its state
- slash and launcher: no verb or launcher entry was the Mats tree's; /tc help lists none

### test_keybinds.lua (5)

- keybinds: Bindings.xml is one CLICK line in this addon's category, no header, no default
- keybinds: the binding keeps TradeCraftToggleTree and reads Toggle Recipe tree
- keybinds: the bound button is plain and runs the window's one toggle handler
- keybinds: a press while stood down refuses on the toggle verb's line
- keybinds: the General page ends with the Keybindings tab over NS.BINDINGS (options-ui-§20)

### test_skinsetup.lua (12)

- skin: this addon is a registered owner wearing its stored choice
- skin: writing the skin row applies it through the owner
- skin: the picker's preview is the test mode (skinning-§10)
- skin: /tc skin opens the library's picker
- skin: a new profile's picker closed with no choice leaves WoW Forever worn (PF-RV-TC)
- skin: Ignore settings panel defaults to on, Ignore fonts to off (skinning-§3)
- skin setup: the round 3 tokens follow their library tokens, and the gloss tokens follow none
- skin setup: the orange skill band draws the game's difficulty orange under every Ka0s skin
- skin setup: the Gathered and Vendor source colors stand apart from the Have column's green and gold under every Ka0s skin
- skin setup: NS.SkinEscape wraps text in a token's color, clamped and rounded, and passes it through untinted
- skin setup: NS.SkinEscape answers the same bytes for every TradeCraft token, under every skin (TC-35)
- skin setup: NS.SkinEscape is the library's Skin.Escape when the facade carries it (TC-35)

### test_perf.lua (7)

- perf: the declared buckets are tree, bar, bags, known, rows, filter, badges, tooltip, tracker and shop
- perf: tree and bar are noted while a capture is on, and nothing is noted while off
- perf: a bracket puts back the parent it found, and on an error
- perf: the shopping list's bag reconcile and merchant pass sit in the shop bucket
- perf: a bracket names the bucket it ran inside, or top level, as the observed parent
- perf: tests/perf.lua runs the plan's scenarios
- perf: the perf window reads TradeCraft - Perf (owner ruling 7)

### test_surface_parity.lua (16)

- parity: the Core stub publishes every NS member core/CoreSetup.lua publishes live
- parity: the DebugLog stub carries the whole live surface
- parity: the Options stub carries every helper the degraded build can reach
- parity: the Slash stub carries every dispatcher member the addon calls
- parity: the Launcher stub carries the whole live surface
- parity: the Lifecycle stub carries the whole live surface
- parity: the Bus stub carries the library's whole surface
- parity: the Schema stub carries the library's lib-level surface, and its instance a live one's
- parity: the Perf and Widgets stubs carry every member the addon reaches
- parity: the ForeverDB stub carries the library's whole surface (review F-002)
- parity: both Forever stubs answer what the library documents for them (LibKa0s#144)
- parity: a chance still reads without the library, in whole percents, and never 0%
- parity: the Recipes stub carries the library's whole surface, with its empty answers
- parity: the ForeverDB stub answers the data core's members as the library's Degradation section does
- parity: the degraded load completes: options, slash, launcher, the window and the bar answer
- retirement: no source file, TOC line, constant or locale key names the Mats tree

### test_vendor_sync.lua (3)

- libs/LibKa0s is the LibKa0s release CLAUDE.md says this addon bundles
- tests/_kit is the test kit that shipped with that release
- the automated-test runner is recorded executable (100755)

### test_lintconfig.lua (2)

- lintconfig: .luacheckrc carries no top-level ignore and no ignore wider than one file
- lintconfig: the check is falsifiable, a planted top-level ignore or directory stanza fails

### test_docs.lua (15)

- docs: the module map lists every file the TOC loads, in load order
- docs: the smoke index's ID ranges match the checks the page defines
- docs: the pending sign-off owes every smoke check the window redo changed
- docs: the pending sign-off owes every smoke check round 3 added or rewrote
- docs: the pending sign-off owes every unsigned smoke check a dated review added
- docs: no live smoke check sends the tester to the Mats tree
- docs: the hub links every design spec and plan under docs/superpowers
- docs: the README tells where the shopping list opens and how to keep, hide or move a mat
- docs: the README tells where the Mats tree went and how the details pane folds
- docs: message-bus.md holds a row per catalog message; the hub summarizes and links once
- docs: message-bus.md's Subscribers cell names every module that registers for the message
- docs: the hub's prose never says the tracker is MEDIUM or not toplevel (its register row rules)
- docs: .pkgmeta ignores the root .superpowers agent-tooling directory (packaging)
- docs: .pkgmeta ignores the root CLAUDE.md and DEPENDENCIES.md developer docs (packaging)
- docs: scope.md keeps bank and alt counts in scope through the two data addons' APIs

### test_disabled.lua (12)

- disabled 1: the enabled addon registers something to stand down from
- disabled 2-3: writing `enabled` through the seam leaves NOTHING registered
- disabled 4: no timer is left armed
- disabled 5: every frame that was on screen is hidden, and Show refuses
- disabled 6: firing every baseline event writes nothing, says nothing, shows nothing
- disabled 7: every live verb answers, and each feature verb refuses on one line
- disabled 7b: under the perf hold alone every feature verb refuses on the capture line, writing nothing
- disabled 8: the launcher's clicks and the key bindings while disabled
- disabled 9: re-enabling restores the registration set from current state
- disabled 10: releasing ONE hold does not resurrect an addon the other holds down
- disabled 11: every surface since the scaffold stands down, and no handler of theirs fires
- disabled 12: a login or a profile change while disabled leaves EllesmereUI's option alone, and enabling applies the profile's choice once

### test_diagnostics.lua (16)

- diagnostics: the report carries this addon's sections and raises in none
- diagnostics: stood down, the state section says so and reads nothing else
- diagnostics: the data section reads ForeverDB's state without loading it
- diagnostics: each ForeverDB load's time and memory, and this addon's idle wish (performance-§14)
- diagnostics sections
- diagnostics: the caches and the recipe table are read, never built
- diagnostics: an index another module built reads count=unknown, never 'not built'
- diagnostics: the report reconciles no shopping entry, hooks no Holdings source and arms no timer
- debug console: titled TradeCraft - Debug (owner ruling 7); the report's markers keep the full brand
- diagnostics: the tree, shopping list and tracker opens write TIMING lines and the timing section counts them
- diagnostics: a long report fills a step a frame and the stand-down stops it
- diagnostics: /tc diagnostics fills a step a frame on this stepReports console (LibKa0s#154)
- diagnostics: a failed ForeverDB_Full load reads failed, with why and that it will not be asked again (LibKa0s#155)
- diagnostics: the shopping entries, the tracked recipes, each profession and the row painter are listed
- diagnostics: a list is cut at 40 entries, and the cut is said
- diagnostics: the probe is one line that names the missing functions alone

### test_debug_trace.lua (25)

- debug trace: no debug call builds its text before the gate
- debug trace: a handler of a shared event that raises is named with its error
- debug trace: the learned recipes say how many changed, or why nothing was recorded
- debug trace: a ForeverDB ask, its wait, its answer and its withdrawal pair up
- debug trace: a ForeverDB that cannot be had writes one line for 100 asks
- debug trace: the bank-and-alts source, held from login, and each error of it once
- debug trace: the recipe list's marks are one line per change, or why the rows stay plain
- debug trace: the marks' line comes after the window opens, when the client has laid its rows
- debug trace: the Have mats count is written on a change alone, and a refusal says why
- debug trace: a recipe's source tags are one line, naming the reagents with no source
- debug trace: the window question and the skin picker say what holds them back
- debug trace: what the login found is held until logging is on, each line once
- debug trace: the Recipe tree says why it opened, or stayed closed, with the Professions window
- debug trace: a pinned Recipe tree says once that it does not follow the list
- debug trace: a tree build is one line: its rows, the items with no source and the names loading
- debug trace: the refusals chat shows have a log line with the id
- debug trace: an add to the shopping list has one line for each way it can end
- debug trace: an add that waits for ForeverDB is queued, then replayed, dropped or refused
- debug trace: an entry leaving the shopping list says what took it off
- debug trace: a vendor visit says why the shopping window opened, or did not
- debug trace: a Buy click says what it asked for, and why it asked for less or nothing
- debug trace: a tracked recipe is followed from its add to its message and its removal
- debug trace: the mats bar says what it shows, or what hides it, on a change alone
- debug trace: a written list or color shows its value, never a table address
- debug trace: with logging off a session writes nothing and builds no list

### test_diagnostics_contract.lua (9)

- diagnostics contract: both forms run the report
- diagnostics contract: the debug word is matched in any case
- diagnostics contract: both markers carry the brand and the end counts the report
- diagnostics contract: the report appends after what the console already holds
- diagnostics contract: the report lands with logging off and turns it on for the session
- diagnostics contract: an addon that opts out lands the report and leaves logging off (skipped: this addon keeps the default (Kit.diagnostics.enablesLogging is not false), so its report turns logging on; the case above holds it)
- diagnostics contract: with logging already on, the report writes no second enable line
- diagnostics contract: both forms run while the addon is disabled
- diagnostics contract: no other name runs the report

### test_eol.lua (2)

- eol: every tracked file carries the terminator .gitattributes declares for it
- eol: .gitattributes is line-endings-§5's canonical body for this repo kind

### test_prose.lua (16)

- prose: no authored file carries a British spelling from localization-§5's published list
- prose: the gate carries localization-§5's two lists whole, and nothing of its own
- prose self-test: the carve-out suppresses the named generated folder, and only it
- prose self-test: a path the carve-out does not name is not covered by one that looks like it
- prose self-test: a carve-out that is not a set of path strings is a failure, not a silence
- prose self-test: a TOC's file lines are read as paths, and its directives and comments are not
- prose self-test: a .pkgmeta's ignore block is read, and the keys around it are not
- prose self-test: an ignore entry covers a path exactly, by folder, and by wildcard
- prose self-test: the carve-out admits a generated dump and refuses a file the TOC loads
- prose self-test: a waiver-file exclusion meets the same two refusals as the carve-out
- prose self-test: each list is refused on the matching rule its own scan uses
- prose self-test: the scan and the refusals read the added exclusions through one reader
- prose self-test: a narrowing is refused by what it suppresses, not by how it is written
- prose self-test: the disclosure names what each entry suppressed, and says when it is bounded
- prose self-test: the seed-research, test-sim and settings-rework bundles are skipped, docs/testing.md is not
- prose self-test: a malformed waived is a failure, not a silence

### test_layout_cap.lua (13)

- layoutcap: every authored file over the 1500-line cap is named in the census
- layoutcap: no census row outlives the breach it records
- layoutcap: every over-cap census row carries one of layout-§1's three terminal states
- layoutcap: the census and the exempt set agree about which paths were exempted
- layoutcap: an empty census is written as a result rather than left standing empty
- layoutcap self-test: the parser reads the census nested under the register, and stops there
- layoutcap self-test: a census outside its register, or at the wrong level, is not read
- layoutcap self-test: an over-cap file missing from the census is reported, and an exempt one is not
- layoutcap self-test: a census row that outlives its breach is reported
- layoutcap self-test: an over-cap row that names no terminal state is reported
- layoutcap self-test: the census and the exempt set are held to naming the same paths
- layoutcap self-test: a census that states nothing is told apart from one that states none
- layoutcap self-test: the exempt set takes folders as well as paths

### test_lizard_sighted.lua (9)

- lizard sighted: every hazard lizard loses a function over is neutralized
- lizard sighted: fields, strings, comments and look-alike names come through unchanged
- lizard sighted: a method definition is rewritten to its dot form with self
- lizard sighted: no line is added or removed, CRLF included
- lizard sighted: a multi-line loop header keeps its line count
- lizard sighted: countFunctions counts the keyword, not strings, comments or longer names
- lizard sighted: listedCounts reads the per-file table, once per file
- lizard sighted: parity names every file whose counts differ, and only those
- lizard sighted: lizard lists every function of a hazard fixture once it is sanitized

### test_skin_values.lua (3)

- skin values: every host row carries its file, substring, why and a cause id or kit row category
- skin values: no typed value outside the kit's categories and the host's rows
- skin values: the check is falsifiable, a planted value of each shape is reported

### test_skin_switch.lua (16)

- skin switch: the check is falsifiable, a surface that redraws a literal is reported
- skin switch: the check is falsifiable, a bar whose texture never moves is reported
- skin switch: the Recipe tree window changes
- skin switch: the Recipe tree window changes with the Scope ignored
- skin switch: the Recipe tree window in test mode changes
- skin switch: the Recipe tree window in test mode changes with the Scope ignored
- skin switch: the mats bar in test mode changes
- skin switch: the mats bar in test mode changes with the Scope ignored
- skin switch: the profession window chooser changes
- skin switch: the profession window chooser changes with the Scope ignored
- skin switch: the shopping window changes
- skin switch: the shopping window changes with the Scope ignored
- skin switch: the tracker changes
- skin switch: the tracker changes with the Scope ignored
- skin switch: the debug console changes
- skin switch: the debug console changes with the Scope ignored

### test_client_globals.lua (3)

- client globals: no call of a global a client lacks
- client globals: every allowlist row has a reason and a finding to excuse
- client globals: the check is falsifiable, a planted bare call is flagged for both clients

### test_toc_paths.lua (2)

- toc paths: every core/modules/settings path a TOC comment names exists
- toc paths: the check is falsifiable, a planted stale path fails and a live one passes

### test_foreverdb_loads.lua (3)

- foreverdb loads: no addon code loads ForeverDB, ForeverDB_Full or ForeverDB_Locales itself
- foreverdb loads: every allowlist row has a path, a reason and a load to excuse
- foreverdb loads: the check is falsifiable, a planted load is flagged and a comment is not

## Totals

| Suite | Cases |
|-------|------:|
| test_loadorder.lua | 9 |
| test_schema.lua | 13 |
| test_settings_words.lua | 7 |
| test_locale.lua | 9 |
| test_database.lua | 11 |
| test_bus.lua | 5 |
| test_counts.lua | 7 |
| test_holdings.lua | 26 |
| test_known.lua | 9 |
| test_recipe_facts.lua | 8 |
| test_craftability.lua | 20 |
| test_classify.lua | 38 |
| test_matcats.lua | 7 |
| test_recipe_list.lua | 42 |
| test_recipe_list_tip.lua | 15 |
| test_profession_choice.lua | 13 |
| test_reagent_badges.lua | 31 |
| test_tree_model.lua | 21 |
| test_tree_view.lua | 22 |
| test_slash.lua | 8 |
| test_recipe_tree.lua | 42 |
| test_tree_reopen.lua | 27 |
| test_tree_chrome.lua | 18 |
| test_tree_fold.lua | 9 |
| test_tree_nav.lua | 23 |
| test_recipe_card.lua | 28 |
| test_recipe_card_layout.lua | 25 |
| test_recipe_taught.lua | 15 |
| test_recipe_card_taught.lua | 13 |
| test_reagent_card.lua | 17 |
| test_prices.lua | 6 |
| test_matsbar.lua | 49 |
| test_matsbar_layout.lua | 20 |
| test_matsbar_look.lua | 39 |
| test_matsbar_items.lua | 23 |
| test_save_boxes.lua | 8 |
| test_matsbar_header.lua | 23 |
| test_icon_crop.lua | 6 |
| test_waypoint.lua | 20 |
| test_tooltip.lua | 28 |
| test_shopping.lua | 37 |
| test_shopping_window.lua | 28 |
| test_tracker.lua | 32 |
| test_tracker_toast.lua | 11 |
| test_minimize.lua | 21 |
| test_window_scale.lua | 7 |
| test_fade.lua | 16 |
| test_probe.lua | 8 |
| test_test_mode.lua | 36 |
| test_announce.lua | 8 |
| test_launcher.lua | 5 |
| test_keybinds.lua | 5 |
| test_skinsetup.lua | 12 |
| test_perf.lua | 7 |
| test_surface_parity.lua | 16 |
| test_vendor_sync.lua | 3 |
| test_lintconfig.lua | 2 |
| test_docs.lua | 15 |
| test_disabled.lua | 12 |
| test_diagnostics.lua | 16 |
| test_debug_trace.lua | 25 |
| test_diagnostics_contract.lua | 8 |
| test_eol.lua | 2 |
| test_prose.lua | 16 |
| test_layout_cap.lua | 13 |
| test_lizard_sighted.lua | 9 |
| test_skin_values.lua | 3 |
| test_skin_switch.lua | 16 |
| test_client_globals.lua | 3 |
| test_toc_paths.lua | 2 |
| test_foreverdb_loads.lua | 3 |
| Skipped | 1 |
| **Total** | **1157** |
