# Smoke tests — Ka0s TradeCraft

The in-client checks the headless suite cannot make, run on **WoW Forever** (the only client the
addon ships on). Run them after a clean `/reload`, with debug logging off unless a check says to turn
it on. Record each result on its check's `Result:` line (the date, the client version and build, and
pass or what you saw); an agent never marks one passed. IDs are stable: a new check takes the next
free number in its theme, and a retired number is never reused.

## Index

| ID range | Theme | What it covers |
|---|---|---|
| INSTALL-1..3 | Install | Load on Forever, absent on Retail, the first-run skin picker |
| SLASH-1..2 | Slash | `/tc` and `/tradecraft`, help, the bare command |
| TREE-1..38 | Recipe tree | Toggle, the key binding, the item opener, the title-bar marks (TREE-5, the collapse tab, retired); beside other addons' side tabs, nodes and sources, the footer, the first-open ForeverDB_Full load and combat, Alt+click, uncached items and disable, the window's strata; the button and opening with every Professions window, drag to float and the dock mark, docked clear of side tabs and pushed panels, the binding with Professions closed and the lock mark, Escape with both windows open; the Ka0s chrome: the title band and marks, the column header and rows, the row tooltips, the Footer; a reagent row's game item tooltip (TREE-22); the window redo: one width, the header bands, the shop mark (TREE-23..25); the reopen tab (TREE-26); round 3: 820 px with the separated right pane, the fold mark (TREE-27, TREE-28); round 4: the right pane on the window's fill, the rows' hover and selection (TREE-29, TREE-30); round 5: the side tab in the host's art (TREE-26), the tracker mark (TREE-32); the bank and alt chip and Fetch (TREE-33); minimize while floating, Hide details / Show details (TREE-34); round 9: the Add to buttons' names and widths (TREE-35); its own scale, floating, docked and minimized (TREE-38) |
| MATS-1..5 | Mats tree (retired) | All five retired in round 3 R4 with the window; CARD-12 and BAR-27 cover its job |
| NAV-1..7 | A row's moves | Ctrl-click shows where it's used, Shift-click links, the row menu, Show in Professions then a craft with no taint (NAV-1 and NAV-7, the ↗, retired in round 4; NAV-5 retired) |
| CARD-1..27 | Recipe card | The probe's recipe-info fields, the sections and the skill bar, the skill-up chance in its band color, no Use section (round 5c), a gathered reagent's line, the cost table in coins with and without Auctionator, the reagent card's header, Sources and Used in tabs and waypoint, the bar against ItemTree's; round 3: the card beside ItemTree's, the icon header on both cards, the Sources tab, the Used in tab; round 4: the card's bands and stripes, the icon's tooltip, the slim pin (CARD-13..15); round 5d: the tooltips (CARD-16), the list's scroll bar (CARD-17); round 8: the Cost rows' AH source (CARD-18), the reagent header's two lines (CARD-19) and its rise (CARD-20); one row a kind of node (CARD-21); a node's required skill from ForeverDB (CARD-22); Taught by for a trainer, a pattern, a known recipe, none recorded, and its waypoint (CARD-23..27) |
| BAR-1..56 | Mats bar | The switch, unlock and drag, visibility, scale and opacity; the bag scan, the flyout, the grid, the three clicks, the category order, the hidden mats, uncached items and combat, and where a slot's tooltip opens; the macro-bar look in two skins, the rows-of-four flyout, the slot's game item tooltip and the drag strip's title; the page's five tabs, grow and wrap, the flyout's settings, the backdrop, border and slot colors, and the Visibility block; Always show, Never show's add box, category moves and your own categories, the right-click menus; a slot click opens the Recipe tree's mat view (BAR-27); the Order tab note's gap (BAR-28); the page's Defaults asking first (BAR-29); Use class color on the backdrop and border (BAR-30); the account-wide mats bar: two numbers per slot, away dimmed, the priority order, the Locations list, the switch off, without Loot History, an alt's mail and auctions, the total's corner (BAR-33..40); the look settings: the total in the count's color, the counters' Font blocks and places, the shared slot border and background, the flyout's own backdrop and border, a skin switch (BAR-41..46); the stacked counters, the count over "/total" (BAR-47); the header and its Character and Account switch: both layouts, a narrow bar, unlocked and Show header, the skins, the data addon, combat and a reload (BAR-48..53); the New category name save box, unsaved text through a redraw and a profile switch (BAR-54); the header's tooltips above their icons (BAR-55); the numbers and names on their own tab (BAR-56) |
| PROBE-1, PROBE-YIELD | Probe | `/tc probe`'s facts; the recipe yield check |
| DATA-1..3 | Data core | The learned-recipe cache, a linked view left alone, the bag-update events |
| ROWS-1..24 | Recipe list | The mats pips, their repaint, the Have mats chip and dim, a linked view, disable, beside SkillUpForever, the row's reagent tooltip (ROWS-7), the pip's difficulty color (ROWS-8); round 5b: the name's color and a pip on every row (ROWS-9), the tooltip everywhere, its skill bar and its side (ROWS-10), the profit on the row and in the one-width tooltip (ROWS-11); the bank and alt counts (ROWS-12); no client `[N]` after the name (ROWS-13), one pip size (ROWS-14), the tooltip clear of the side tabs (ROWS-15); the bank and alts row naming its source on hover (ROWS-16); a click selecting the recipe under the hover poll (ROWS-17); the X/Y prefix showing the row's tooltip and selecting on click (ROWS-18); every name in its color with no hover (ROWS-19); round 9: Add to shopping list and Add to tracker on the row's right-click menu (ROWS-20), and where it must not act (ROWS-21); stepping aside for EllesmereUI's profession restyle (ROWS-22) and the layout without it (ROWS-23); the profit and the name colors each on its own switch (ROWS-24) |
| CHOOSE-1..10 | Profession window chooser | Beside EllesmereUI's profession restyle (R9-TC4): asked at the window's first open, × until the next session, Use TradeCraft and its reload, Use EllesmereUI and TradeCraft's bare rows, combat, the settings row, per profile written back, without EllesmereUI; the PREVIEW strip over the sample cards (CHOOSE-9); EllesmereUI's option left alone while disabled (CHOOSE-10) |
| BADGES-1..11 | Reagent badges | The badge per kind, the first-use ForeverDB load and combat, beside Auctionator and ItemTree, the buttons, disable, a herb sold in limited stock, prices in coins and a gathered mat's auction value (BADGES-7), marked AH (BADGES-8); a mat sold in stacks is an unlimited vendor (BADGES-9, PL-TC-146); mining veins (BADGES-10); the badges on their own switch (BADGES-11) |
| PANEL-1..6 | Panel | The landing page and the seven pages, General's tabs, the Minimap button row; each feature page's tab name (PANEL-3); General's Window tab (PANEL-4); the pages' names and words (PANEL-6) |
| PROFILE-1 | Profile | A profile switch re-applies the bar |
| STATE-1 | State | Disable and enable |
| COMBAT-1 | Combat | Combat ends test mode |
| TEST-1..13 | Test mode | The mockup's samples on the bar, the tree, the tracker and a tooltip; the shopping window's sample (TEST-2); the waypoint arrow's (TEST-3); Reset all settings ending it (TEST-4); nothing in test mode names you (TEST-5); a folded window's marker (TEST-6); the reagent badges' sample prices (TEST-7); round 8's surfaces in test mode (TEST-8); the account-wide mats bar's sample (TEST-9); the sample following the Locations list (TEST-10); the header's switch and Taught by in test mode (TEST-11); the sample recipe not learned in Used in too (TEST-12); the toast dragged to its place (TEST-13) |
| DIAG-1..11 | Diagnostics | The report and the console's title, the perf workflow and the panel's title, the verbs refused during a capture, a capture's client and Forever identity (DIAG-4), the console's fold (DIAG-5), the trace of the Professions window, the shopping list, the tracker and the mats bar (DIAG-8..10), the report's lists (DIAG-11) |
| DEGRADED-1 | Degraded | A library-absent install |
| LOC-1 | Non-English client | What the addon reads that a translation could break |
| TOOLTIP-1..8 | Item tooltip | The block's two lines (none on our own surfaces), Shift for every source, before ForeverDB loads and in combat, beside other tooltip addons, a gathered item's AH price (TOOLTIP-5), small chances (TOOLTIP-7); each line on its own switch (TOOLTIP-8) |
| SHOP-1..20 | Shopping list | Adding from the badges and the tree, the window beside a merchant, Buy, "not sold here", auto-open, a shared held stack, a bundle vendor and short gold, the window's strata, the Ka0s chrome (title band, column header, striped rows, row tooltip) and its Footer and action bar; round 5: drag and open-on-add (SHOP-11), the row controls (SHOP-12); round 5b: the controls' size (SHOP-13); what the bank holds is not left to buy (SHOP-14); the bank and alts hide an entry, only the bags remove it (SHOP-15); the settings mark (SHOP-16); minimize (SHOP-17); Shift-click a row at the auction house (SHOP-18); prices in coins here, in the item tooltip and in the Recipe tree (SHOP-19); its own scale (SHOP-20) |
| TRACK-1..17 | Tracker | Add to tracker ×N, progress bars, the one toast, lock and drag, the Ka0s HUD look, folding bands; round 5: the remembered close (TRACK-7), the band controls (TRACK-8); round 5b: over the Recipe tree (TRACK-9); minimize (TRACK-10); the Ready to craft card (TRACK-11), its click and hover (TRACK-12), Shift-click at the auction house (TRACK-13); its own scale (TRACK-14); its opacity (TRACK-15); hiding in combat (TRACK-16); how long the toast stays (TRACK-17) |
| WAY-1..8 | Waypoints | A source line's arrow, another continent and no spot, the arrow row off (WAY-3, retired by R8-TC3's pick: WAY-6 covers Chat only); round 8: TomTom (WAY-4), the arrow without TomTom and the chat line (WAY-5), Show waypoints with and the old setting's migration (WAY-6); a merged vein's nearest spawn (WAY-8) |
| FADE-1..11 | Fade | The shopping list, the tracker, the Recipe tree (floating and docked) and the mats bar fade in and out, a second press mid-fade reverses; 0 s and the switch off; the library's debug console follows the tab (FF-2, LibKa0s#98); test mode's shows and hides (FADE-7); Tool window scale (FADE-8); a composed row's tooltip says its default (FADE-9); the windows Tool window scale's tooltip names (FADE-10); the profession window chooser (FADE-11) |
| PERF-1..10 | Perf and loads | The perf-loads run (2026-12-20, PL-R-TradeCraft): ForeverDB's idle load and its diagnostics line, a first open before it, combat, the shopping list's queued add, the TIMING lines and the timing section, the tracker's in-place repaint, the recipe index's idle warm, the long-frame watch; the load-time indexing notice in chat and its setting (PERF-10, LN-AD-TradeCraft) |

The TOOLTIP, SHOP, TRACK and WAY themes arrived with the plan's M7; MATS and NAV with the v0.2.0
plan's M4, and CARD with its M5.

## Before you start

- A WoW Forever client (1.60.x) with only Ka0s TradeCraft enabled, on a character whose
  `TradeCraftDB` is deleted (a fresh install), unless a check says otherwise.
- For INSTALL-2, a Retail client with the same addon folder installed.

## Install

- **INSTALL-1. Loads on Forever.** Log in on Forever and open the AddOns list → Ka0s TradeCraft is
  listed with its logo; no Lua error at login. Result:
- **INSTALL-2. Absent on Retail.** On a Retail client open the AddOns list → Ka0s TradeCraft is
  **not listed** (the `ExcludeLoadGameType: standard` gate, clients-§9). Failure: it is listed.
  Result:
- **INSTALL-3. First-run skin picker.** On a fresh profile the skin picker opens once, the mats bar
  and the Recipe tree in test mode behind it; Apply keeps the pick, and it does not open again after a
  `/reload`. Result:

## Slash

- **SLASH-1. Help.** `/tc help` and `/tradecraft help` → the same list, each line under the cyan
  `[TC]` tag. Result:
- **SLASH-2. Bare command.** `/tc` → the settings panel opens on the landing page. Result:

## Recipe tree

- **TREE-1. Toggle.** With the Professions window closed, `/tc toggle`, then the minimap menu's Show
  window → the window opens floating and closes; Escape closes it; it can be dragged by its title bar
  and opens where it was left after a `/reload`. With the Professions window open and Dock beside the
  Professions window on, the same toggles open and close it docked.
  Result:
- **TREE-2. Key binding.** Bind Toggle Recipe tree under Options → Keybindings → Ka0s TradeCraft, and
  again on General → Keybindings → one press opens it, the next closes it. Result:
- **TREE-3. Item opener.** `/tc tree 2589` → the window opens. Result:
- **TREE-4. Title-bar marks.** Hover the settings and close marks → each tooltip opens above the
  mark; the settings mark opens the panel, the close mark closes the window. Result:
- **TREE-5.** Retired in v0.2.0 (the docked panel's collapse tab is gone; TREE-13 covers opening and
  closing the docked tree). The number is never reused.
- **TREE-6. Beside other addons' side tabs.** With ForeverCore and WhatsTraining enabled, open a
  profession → the docked Recipe tree sits past their right-edge side tabs and covers none of them;
  close and reopen the window → still past them. After a fresh login, `/reload` and open a
  profession first thing → still past their tabs. Record the offset `/tc diagnostics` reports
  (`tree attached=... offset=`) and whether any side tab is overlapped. Result:
- **TREE-7. Nodes and sources.** Each row has a chevron (folds and unfolds it) and, beside it, the
  row's name area (selects it); clicking one never triggers the other. Select a reagent → the right
  pane lists its makers, then Vendors (unlimited and nearest first), Drops, Nodes, Skinning and
  Containers, each by chance with the best first; without ForeverDB_Full loaded the rates carry `~`.
  A sub-recipe you have not learned says "not learned". Result:
- **TREE-8. Action bar and roll-up.** In the action bar above the Footer, click + twice → the counts
  scale to three crafts and the button reads Add to tracker ×3; click - down to 1 → it stops at 1. Click
  Add to tracker ×N → the tracker opens on the recipe (TRACK-1); Add to shopping list → one chat line and the vendor mats
  on the list (SHOP-1). The Footer's left line reads what is left to gather and to buy (with the
  vendor cost); the crafts now and after sub-crafts lead the right pane while no reagent is selected.
  Result:
- **TREE-9. First open, ForeverDB_Full and combat** (reworded by the perf-loads run, PL-R-TradeCraft
  SCHED). With ForeverDB_Full installed and Load the full ForeverDB set to When the Recipe tree first
  opens, `/reload`, open a profession and select a recipe → the tree opens with no hitch in its own
  frame; ForeverDB_Full loads a moment later, and the tree repaints with drop rates. `/tc diagnostics`
  then reads `foreverDB: ... full=loaded` and a `ForeverDB load:` line with `Full <ms> ms +<MB> MB
  (use)`. `/reload`, start a fight within two seconds (before the idle load) and open the tree → no
  load, reagents with no source read `Loading sources…`, and `loadPending=true`. Or, after the idle
  load, start a fight and open the tree on a recipe for the first time → no load, and
  `loadPending=true` while Full waits for the fight's end (reagents keep their base sources). End the fight → the load runs a moment after, not in the fight's
  last frame, and the tree repaints. Set it to Never → the full data never loads. Result: owner reported pass (2026-12-25)
- **TREE-10. Alt+click.** Alt+click an item link in chat or a bag item → the standalone window opens
  on that item. Shift+click the link with the chat box open → it is inserted into chat and no window
  opens; Shift+Alt+click → the same; Ctrl+click → the dressing room only. At a merchant, Alt+click
  one of the merchant's items → it buys as usual and no tree opens; Alt+click a bag item there → the
  tree opens. `/tc tree` with an item link → the window opens on it; `/tc tree linen` → a usage line
  and the window is unchanged. Turn Alt+click opens the Recipe tree off → nothing opens. Result: owner reported pass (2026-12-25)
- **TREE-11. Uncached items and disable.** After a fresh login, open the tree on a recipe with rare
  reagents → any reagent the client has not cached reads "Loading item <id>" with a question mark,
  then its name within a moment. `/tc disable` → the Recipe tree goes, docked or floating;
  selecting a recipe or Alt+clicking a link opens nothing; `/tc enable` → they come back. Result: owner reported pass (2026-12-25)
- **TREE-12. Strata.** Open the standalone window (`/tc tree 2589`) with the Professions window,
  your bags and the Blizzard Settings panel open → the tree window draws over the Professions window
  and the bags; clicking the Settings panel or the tree window brings that one to the front (both
  are HIGH). Float it with its title bar first if it opened docked. Docked, the Recipe tree keeps the
  Professions window's strata: it never draws over a window the Professions window sits under.
  Result: owner reported pass (2026-12-25)
- **TREE-13. The button and opening with every Professions window** (round 5). Open a profession
  and select a recipe → the Recipe tree is docked on the window's right edge on that recipe. Click
  `Recipe tree ›` under the reagents → the tree closes; click it again → it opens on the selected
  recipe. Close it, change any setting → it stays closed; close the Professions window and open it
  again → it stays closed (round 5d), and after `/reload` too. Open it (the button, the side tab or
  `/tc show`), close the Professions window and open it again → the tree is back. Press Escape with
  both open → both close, and the next open brings the tree back. Turn off Open with the Professions
  window (Recipe Tree page) → the next open leaves it closed, and the button or
  the side tab still opens it. Pin it on an item (`/tc tree 2589`), then click the button → it shows
  the selected recipe instead of closing. Result: pass (owner, WoW Forever, 2026-12-07).
- **TREE-14. Drag to float, the dock mark.** With the tree docked, drag its title bar → it tears off
  and floats where you drop it; Dock beside the Professions window is now off on the Recipe Tree page.
  Click the dock mark (the `external-link` icon, turned over while floating) → it docks again beside the window; click it again → it floats where it
  was. Hover the mark → its tooltip says Undock while docked and Dock beside the Professions window
  while floating; floating with Dock beside the Professions window off, close and open the
  Professions window → the tooltip reads Docks beside the Professions window when it opens, then Dock
  beside the Professions window. `/reload` with it floating, then docked → the placement survives each
  time. On a narrow screen (or with the Professions window moved right) the docked tree (820 px wide,
  as floating: TREE-23) runs off the edge rather than sliding over the window (known-limitations.md;
  note how much of the card pane is cut at the default UI scale, for the owner's fallback ruling).
  Float it and press Alt+Z twice, then close and reopen the Professions window with the dock on → it
  still comes back. Result: owner reported pass (2026-12-25)
- **TREE-15. Docked clear of side tabs and pushed panels.** With ForeverCore and WhatsTraining
  enabled, open a profession → the docked tree sits past their side tabs and there is no ‹ tab beside it
  (the tree's own side tab stands in that column: TREE-26). Open
  the character pane (C) with the Professions window open → the pushed panel and the side tabs are
  not covered by the docked tree. Result: owner reported pass (2026-12-25)
- **TREE-16. The binding with Professions closed, and the lock mark.** With the Professions window
  closed and Dock beside the Professions window on, press the Toggle Recipe tree binding → the tree
  opens floating; open a profession → it docks beside it. Click the lock mark → its face shows the
  closed lock; drag the docked title bar → nothing moves; float it with the dock mark, then drag →
  it does not move; the dock mark still docks and undocks it. `/reload` → still locked; click the
  lock mark again → both drags work. Result: owner reported pass (2026-12-25)
- **TREE-17. The title band and its marks.** Docked and floating, the title band reads
  `TradeCraft - Recipe Tree` (never "Ka0s", no other title in either placement), centered, in the
  skin's title font. Its marks, left to right (round 3 R2: no swap mark): shop (the `cart` icon:
  TREE-25), fold (the `chevron-left` icon, `chevron-right` while folded), dock, lock, settings and
  close. Hover each → its tooltip opens above it (Show or hide the shopping list, Hide the details
  pane or Show the details pane, Undock or Dock beside the Professions window, Lock or unlock the
  window, Open the settings panel, Close). Fold it, then press the Recipe Tree page's Defaults
  button → the window unfolds at once; one click on the fold mark folds it again (round 3 R2
  review). In test mode with the tree folded → the sample window shows whole, with its card, and
  its fold mark does nothing; end test mode and open the tree → it is folded again. Result: owner reported pass (2026-12-25)
- **TREE-18. The column header and the rows, in two skins.** Under Ka0s Default, then a second skin
  (WoW Forever), open the tree on a recipe → a darker header band reads Reagent / Source / Have over
  the left pane only (round 3 R2: the right pane's darker fill, its black divider and gold hairline
  run up beside the band to the title bar), the Source and Have labels over their cells; folded, the
  band spans the whole window; every other row is striped; the
  pointer over a row washes it; the selected row carries the selection wash and outline; the Source
  cell reads Crafted, Gathered, Vendor or Unknown in its badge color and Have reads have/need.
  Switching the skin repaints the band, the stripes and the washes with no `/reload`. Result: owner reported pass (2026-12-25)
- **TREE-19. Row tooltips.** Hover each row of a recipe's tree, docked and floating → a tooltip opens
  beside the window (right when it fits, else left), never over the rows; the recipe row's is titled
  with the recipe's name (white-gold title) and lists its note, Source (the kind word in its badge
  color, the same color as the row's Source cell), Have and the click hint, and a reagent row's is
  the game's item tooltip (TREE-22); it closes when the pointer leaves.
  Docked with no room on the right (a narrow UI scale, or the window dragged near the right edge
  before docking), the tooltip opens left of the Professions window, never over it. With the
  pointer still on a row, scroll the wheel → the tooltip follows the node now under the pointer.
  A long name (Elixir of Greater Agility) docked, at depth 3 → it ends in an ellipsis before the
  Source column, never under it; the Reagent label sits over the names, not the icons. Result: owner reported pass (2026-12-25)
- **TREE-20. The Footer.** Docked and floating, along the window's bottom: a one-pixel hairline, the
  roll-up on the left, `v<version>` on the right (`v2.2.0` in this release), no fill under it; the
  action bar sits above it and the rows end above the action bar. Docked, `/tc diagnostics` and
  `/fstack` show nothing of ours on ProfessionsFrame (TC-07 retired: the Footer's pixel watch
  stops at our window, LibKa0s#132). After `/console uiscale` to another value and back, the hairline
  is still one pixel, docked and floating. Result: owner reported pass (2026-12-25)

- **TREE-21. Escape with both windows open.** Open a profession with the tree docked and press
  Escape → both the Professions window and the tree close. Open the profession again → the tree
  comes back docked. Repeat, pressing Escape twice quickly → the same. Result: owner reported pass (2026-12-25)
- **TREE-22. A reagent row is the game's item tooltip** (v0.2.0's M7, owner ruling 8). Hover a
  reagent row in the Recipe tree, then the mat's band in the mat view (click a mat on the mats bar) → the game's own item
  tooltip opens beside the window: the item's name, quality color and stats, Auctionator's price when
  it is loaded, then `Need N · Have N` in gold (the mat row: `Held: N`) and one gray hint line
  (`Ctrl-click: where it's used · Shift-click: link · Right-click: menu`, on one line, never wrapped),
  and no TradeCraft block (the window redo's spec 6). Under `/tc test` the same hover shows the need
  line alone (no hint line: those clicks do nothing in test mode). Turning Add TradeCraft to item tooltips off or on changes nothing here.
  The recipe band keeps the TradeCraft tooltip (name, note, Source, click hints). Result: owner reported pass (2026-12-25)
- **TREE-23. One width in both placements** (the window redo's decision 1). Open a profession with
  the tree docked → the window is 820 px wide (round 3 R2; a little less than the Professions
  window's width at the default scale) and takes the Professions window's height; the tree pane on
  the left is 330 px and the card takes the rest (490 px with its margins). Float it with the dock mark → the same width and the same
  split, its own height. Dock it again → unchanged. At the default UI scale on a 16:9 screen, note
  whether the docked window's right edge (the card pane) runs past the screen (known-limitations.md).
  Under either placement a reagent row's name never runs under the Source column, and no row carries
  gray text under or beside its name. Select a reagent whose sub-recipe is not learned → the card
  shows "not learned" in muted text under its name, and its tooltip carries the same note. Point at
  a row from the card pane's side (the last column first) → its hover and its tooltip show at
  once. Result: owner reported pass (2026-12-25)
- **TREE-24. Header bands like Character Ledger's** (the window redo's decision 2). Open a recipe
  with a crafted reagent that has its own mats (a bar from ore, a thread from cloth) → the recipe row
  and the crafted reagent draw as dark bands (the same fill as Character Ledger's block headers),
  with a chevron at the left, the name in gold a size up from a reagent's and the count at the right;
  the crafted reagent's band is indented under the recipe's. Click anywhere on the crafted reagent's
  band → it folds and its card shows on the right, and the band shows the selection (a gold wash with
  a gold edge at its left, round 4); click again → it unfolds. Select a reagent
  row, then click the recipe's band → the recipe card is back and the tree stays open (the root band
  only selects; its chevron folds it). Double-click the recipe's band → the tree folds to the band and
  the recipe card stays; double-click it again → it unfolds (round 4). Double-click a crafted
  reagent's band → it folds (or unfolds) once, as a single click does, and does not spring back. Ctrl-click a band → its card opens on `Used in`; right-click →
  the row menu; Shift-click → the link; none of these folds it. No row shows a ↗ (round 4). Switch the skin with the tree open → the
  bands repaint with no `/reload`. Result: owner reported pass (2026-12-25)
- **TREE-25. The shop mark** (the window redo's decision 10). Click the Recipe tree's shop mark (the
  cart icon, the first mark, left of the fold mark since round 3 R2) with no vendor open → the shopping list opens; click it again →
  it closes. Open a vendor that sells something on the list → the list opens beside the vendor; the
  shop mark then closes it and opens it again beside the vendor. Result: owner reported pass (2026-12-25)
- **TREE-26. The side tab** (a slim reopen tab until round 4; round 5: the host's own side-tab art).
  Open a profession → the tree docks and a side tab with the wrench icon (`Ability_Repair`) stands in
  the column of side tabs on the Professions window's right edge (the profession tabs and, with
  SkillUpForever installed, SkillUp's button), drawn exactly like them (same frame, same size, the
  icon filling it) and lit (checked) while the tree is open, in the first free slot under them: it
  overlaps none of them, nor any other addon's frame on that edge, and ForeverCore's tabs stack under
  it. Its left edge sits flush on the window's edge, level with the other tabs' left edges, never a
  few pixels inside the window (2026-12-13 TC-36). Note which addons were installed (EllesmereUI
  included) and where the tab stood. Hover it with the tree
  open → its tooltip reads Close the Recipe Tree; with the tree closed → Open the Recipe Tree. Click it → the tree closes, the tab stays, unlit; click again →
  the tree docks on the selected recipe, lit. Close the tree with Escape (the tree alone) and with
  `/tc hide` → the tab stays, unlit. Close the Professions window → the tab goes with it; open it
  again → the tab is back in the same slot and the tree with it. With no side tabs at all (disable
  ForeverCore's and SkillUp's), it stands past the window's edge, level with the tree's title bar,
  and the docked tree stands past it from the first frame, never under the tab. Float the tree → the tab stays, lit; close it → unlit; click it
  → the tree opens floating. `/tc disable` → the tab goes; `/tc enable` → it is back. Result: owner reported pass (2026-12-25)
- **TREE-27. 820 px and the separated right pane** (Recipe Tree round 3, spec 1; the split as round 4
  left it). Open a profession with the tree docked → the window is 820 px wide; the tree pane on the
  left is 330 px and the right pane takes the rest. One 1 px line, as thin and the same color as the
  window's border, splits the panes with an equal gap either side; it runs from the column header's
  top beside the band down past the action bar to the footer; the column header band spans the tree
  pane alone. Float the tree → the same width and the same split. Switch to a second skin with the
  tree open → the line takes that skin's border color with no `/reload`; switch back. At the default UI
  scale on a 16:9 screen, note how far the docked window runs past the right edge of the screen, if
  at all (known-limitations.md: the docked tree is not clamped). Result: owner reported pass (2026-12-25)
- **TREE-28. The fold mark** (Recipe Tree round 3, spec 5). Click the fold mark (the left chevron,
  between the shop and dock marks) → the right pane folds away and the window is 342 px wide, its
  left edge where it was (docked: still against the Professions window; floating: not moved); the
  mark turns to a right chevron and its tooltip reads `Show the details pane`. Folded, the title
  `TradeCraft - Recipe Tree` sits at the left and is cut short with an ellipsis before the marks,
  never under them, and the shopping button reads `Add to list`. Click a reagent row while folded → it is
  selected and the pane stays folded. Click the fold mark again → 820 px, the title centered, `Add to
  shopping list` back, and the card shows the reagent you selected. Fold it, `/reload` and open the
  tree → it is still folded. Log in a second character → its tree opens unfolded (the fold is kept
  per character); switch, copy or reset the profile on the first character → its fold is unchanged.
  Result: owner reported pass (2026-12-25)
- **TREE-29. The right pane matches the tree pane** (Recipe Tree round 4). Open a recipe → the card
  pane on the right sits on the same fill as the tree pane on the left (no darker block), split from
  it by the one border-width line only (TREE-27). Switch to two other skins → both panes take the
  skin's window fill together. Result: owner reported pass (2026-12-25)
- **TREE-30. Hover and selection read apart** (Recipe Tree round 4). Select a reagent row → it shows
  a gold wash with a solid gold edge at its left. Point at another row → it shows a light, neutral
  (not gold) wash and no edge; point at the selected row → both show. Select a crafted reagent's
  band → the gold wash and edge start at the band's indent. Repeat under two other skins → the hover
  and the selection still read apart (the edge marks the selection). Select the recipe's band → a
  gold wash and no edge (round 4: a band takes no edge). Result: owner reported pass (2026-12-25)
- **TREE-31. No qty stepper** (Recipe Tree round 4). Open a recipe → the action bar at the bottom
  holds `Add to tracker ×1` and `Add to shopping list` at the right and nothing at its left (no `-`, count or `+`).
  Click Add to tracker → the tracker takes one craft; `Add to shopping list` → the list takes one craft and opens
  (round 5). Result: owner reported pass (2026-12-25)
- **TREE-32. The tracker mark** (round 5). Track a recipe, close the tracker with its close mark →
  the tracker mark (a checklist icon) on the Recipe tree's title bar, right of the shop mark, reads
  Show or hide the tracker on hover; click it → the tracker opens; click again → it closes. Result: owner reported pass (2026-12-25)
- **TREE-33. The bank and alt chip and Fetch** (issues #1 and #3). With Ka0s Loot History and a reagent
  the bags fall short on but the bank holds → its Have cell reads `<box> N` in pale blue before
  held/needed, uncut (the column is wider); the footer leads with `Fetch: N` and To gather or To buy
  no longer counts what the bank or an alt covers. Without Loot History or Syndicator → the column,
  the cell and the footer read as before. Result: pass (owner, WoW Forever, 2026-12-07).
- **TREE-34. Minimize while floating; Hide details / Show details** (MIN-TC, the M6 minimize rollout,
  rulings D2 and D6). Open the Professions window with the tree docked → its title bar shows shop,
  tracker, details fold, dock, lock, settings and close, and no minimize mark. Undock it (the dock
  mark) → a minimize mark (a dash) appears between the lock and the gear, the same size as the
  others; hover it → "Minimize window". Click it → the window folds to its title bar where it stands
  (the title bar does not move) and the mark turns to a plus ("Expand window"); the panes, the
  column header, Add to tracker and Add to shopping list and the Footer are gone. Drag the folded window and
  `/reload` → it comes back folded where you left it. Expand it → it is its full height again, its
  top where the folded bar was. Fold it, then dock it → it docks at full height with no minimize
  mark; undock → it folds again. Hover the details fold chevron → "Hide details"; click it → the
  details pane folds and the tooltip reads "Show details". Switch to another profile → the floating
  tree expands; back → it folds. No Lua error. Result: pass (owner-marked 2026-12-16)
- **TREE-35. The Add to buttons** (owner feedback round 9, R9-TC2). Select a recipe → under the
  reagents the buttons read `Recipe tree ›` and `Add to shopping list`; open the Recipe tree on it →
  its action bar reads `Add to tracker ×1` and `Add to shopping list` → every face is whole, with no
  ellipsis and no letter under the button's edge. Fold the right pane → the shopping button reads `Add to list`, whole. Right-click a recipe
  row in the tree → the menu's last two rows read `Add to shopping list` and `Add to tracker`. With
  an empty shopping list open it with `/tc shop` → it says `The shopping list is empty. Use Add to
  shopping list on a recipe to add its mats.` Try a second skin → still whole. Result: pass (owner-marked 2026-12-16)
- **TREE-36. Icon art cropped 0.08** (IR-R-TradeCraft, LibKa0s v1.138.0's `ICON_CROP`). Open the
  Recipe tree on a recipe → every row icon, the recipe card's and reagent card's header icons, the
  Sources and Used in rows' icons and the shopping list's rows show item art with its baked-in border
  trimmed: no gray or black rim at any edge, nothing cut into the art itself. Point at a reagent held on
  the bank or an alt → the bank and alt marks are trimmed the same. Track a recipe and finish a craft →
  the toast's icon is trimmed. With EllesmereUI's profession restyle installed, the chooser's card
  icons are trimmed. The Recipe tree's side tab on the Professions window keeps the client's tab frame,
  and its Ability_Repair art is trimmed too (the owner's R10: all game icon art; review fix). Try a
  second skin → still trimmed. Result: owner reported pass (2026-12-25)
- **TREE-37. Titles whole on every window** (IR-R-TradeCraft; LibKa0s#140 bounds a title between its
  bar's controls). Open the Recipe tree, the shopping list and the tracker → each title reads whole,
  centered, with no ellipsis and nothing under a mark. Fold the Recipe tree's right pane → its title
  starts at the left and shortens with an ellipsis only if it must, before the leftmost mark. `/tc test`
  and minimize the floating Recipe tree and the shopping list → the `TEST` word sits at the title bar's
  left and the title follows it, neither cut nor overlapping a mark. End test mode → the titles are back
  as they were. Try a second skin. Result: owner reported pass (2026-12-25)
- **TREE-38. Recipe tree scale** (the 2026-12-30 settings review, D-1). With the Recipe tree floating at the
  side of the screen, drag Recipe Tree > Window > Recipe tree scale to 1.5 → the whole window grows from the
  spot where it stands, its text, icons and marks with it, and the mats bar and the other windows do not. Drag
  the window to another spot, close it and open it → it is where you dropped it. Set 0.6 → it shrinks, still
  readable. Dock it beside the Professions window → it starts just right of it with the same small gap as at
  1, and stands as tall. Minimize it while floating → the title bar stays at the window's top edge. Defaults
  on the page → 1. **Fail:** a window that jumps, a gap or an overlap beside the Professions window, or a cut
  row at the bottom. Result:

## Mats bar

- **BAR-1. Switch.** `/tc bar` and the minimap menu's Mats bar entry → the bar's switch flips, the
  menu's tick follows, and `/tc get bar.enabled` agrees. Result: owner reported pass (2026-12-25)
- **BAR-2. Unlock and drag.** `/tc unlock` → the bar shows with its drag handle (its `?`, settings and
  close marks); drag it, `/tc lock`, `/reload` → it is where you left it. The handle's close mark
  turns the bar off and says how to bring it back. Result: owner reported pass (2026-12-25)
- **BAR-3. Visibility.** Unlocked, set General → When the mats bar shows to In combat → the bar hides
  out of combat and shows the moment a fight starts (not only after the next bag change); set it to
  Out of combat → it hides the moment a fight starts. Never hides it. Result: owner reported pass (2026-12-25)
- **BAR-4. Scale and opacity.** Move General's Scale and Opacity sliders → the bar follows at once.
  Result: owner reported pass (2026-12-25)
- **BAR-5. Bag scan.** Carry herbs, ore, cloth and a weapon, two stacks of one herb among them → one
  button per category you hold, in Herb, Ore, Bar, Stone, Cloth, ... order, each with its most-held
  mat's icon, the category's total (both herb stacks summed) and its name under it; no button for the
  weapon or for a category you hold nothing of. At the smallest Icon size (px) each label stays on one line
  and never runs into its neighbor's. Loot or sell a mat → the bar follows within a moment.
  Check whether the reagent bag's mats count (`/tc probe` → `Enum.BagIndex.ReagentBag`). Result: pass (owner-marked 2026-12-10)
- **BAR-6. Flyout.** Point at a category → the flyout opens over it, with no header and no hint
  line: every herb you hold in one column (rows of four past six, BAR-15), the biggest stack next to
  the button; it opens upward with the bar low on the screen and downward with the bar dragged to
  the top; leaving it closes it a moment later, moving into it keeps it open. In combat pointing
  opens nothing (a flyout already open stays while the pointer is on it or on its own category;
  pointing at another category lets it close a moment later). Set Mats bar → Open a category to On click → pointing opens
  nothing, a click opens it, and a second click on it, a click on the bar's body, a plain click on
  a mat or a click anywhere else on screen closes it (moving away and Escape leave it open). A click
  inside the flyout's empty space keeps it open. With the Recipe tree window or the Settings panel open
  over the bar, the flyout draws above the bar, not under the window's edge. A right-click on a
  category or a mat does nothing. Result: owner reported pass (2026-12-25)
- **BAR-7. Grid.** Set Layout to Grid → one row per category, its name on the left, its items after
  it, most held first; Sort the grid → By name reorders each row. Growth direction Down turns the
  rows into columns, each name clipped to its column. Switch back and forth a few times → no stray button is left on screen. Result: owner reported pass (2026-12-25)
- **BAR-8. Clicks** (rewritten in round 3 R4). Click a mat → the Recipe tree opens on its mat view
  (the mat alone as one band, the card on `Used in`: the recipes using it, the ones you know first;
  its Footer reads "Used in N recipes · K known"); no other window opens. Open the Professions
  window and pick a recipe in its list → the tree leaves the mat view and shows that recipe (the
  slot click never holds the tree against the list). Shift+click
  with the chat box open → the mat's link is inserted; with it closed → chat says to open it. Alt+click → the mat leaves the bar and chat says where to bring it back. Result: owner reported pass (2026-12-25)
- **BAR-9. Category order.** Mats bar → Order → each category is a boxed row with the
  move handle at its left; pointing at the handle says "Drag to reorder". Drag Cloth above Herb → a
  line shows where it will land, and on release both the bar and the grid list Cloth first; `/reload`
  keeps it; the page's Defaults restores the default order. Switch to another tab and back a few
  times → no handle or box turns up on any other row of the panel. Result: owner reported pass (2026-12-25)
- **BAR-10. Hidden mats.** On the Items tab the mat Alt+clicked in BAR-8 is listed under Never show; Remove → it is
  back on the bar. Add a mat by id or link → it leaves the bar. Result: owner reported pass (2026-12-25)
- **BAR-11. Uncached items.** After clearing the cache (log in fresh), the bar's first draw may show a
  question mark on a mat → it turns into the mat's icon a moment later with no error. Result: owner reported pass (2026-12-25)
- **BAR-12. Combat and skins.** Open a category's flyout, start a fight and click a mat in it (or in
  the grid) → the Recipe tree's mat view opens, no taint or blocked-action message; pointing at another category
  in combat opens no flyout (BAR-6). Switch skins → the bar and its flyout follow. Test
  mode → the bar shows its sample mats under its strip. Result: owner reported pass (2026-12-25)
- **BAR-13. Tooltip placement.** In the grid layout, point at a mat → its tooltip (the game's item
  tooltip, BAR-16) opens beside the whole bar (right of it when there is room, else left), level with
  the mat, covering no slot of the bar. In the bar layout, open a category's flyout and point at a mat in it → the tooltip opens beside
  the bar and the flyout together, covering neither. Drag the bar to the screen's right edge → the
  tooltip flips to the left. Result: owner reported pass (2026-12-25)
- **BAR-14. The macro-bar look, in two skins** (v0.2.0's M7). Put ConsumableMaster's macro bar next to
  the mats bar under Ka0s Default, then under a second skin (Obsidian) → the mats bar reads as the
  same family: square icons with a thin black edge (the second skin's own icon edge), the count at
  each slot's bottom right in the HUD face and color, the category name under each slot in the HUD
  label color (gold under Ka0s Default), the count never cut by the icon's edge even at the smallest
  Icon size, on the bar's dark backdrop with a thin edge; the flyout wears the same backdrop. Under
  WoW Default the bar's and the flyout's edge is the skin's own bar border (the tooltip-style edge),
  as ConsumableMaster's bar draws it, and one crisp pixel under Ka0s Default. Switch skins with the bar up → every slot, label and the backdrop follow
  without a `/reload`. Result: owner reported pass (2026-12-25)
- **BAR-15. A long category becomes rows of four.** Carry seven or more kinds of herb → the Herb flyout lays rows of four, the biggest stack
  in the row next to the button (the bottom row opening upward, the top row opening downward); with
  six it is one column. Drag the bar near the screen's top with a long category → the flyout opens
  downward and stays on screen. Set Growth direction Down, with the bar at the screen's left and then
  its right → the flyout opens to the right, then the left, turned sideways: six mats are one row
  running away from the bar, seven or more columns of four, the biggest stack next to the button.
  Result: owner reported pass (2026-12-25)
- **BAR-16. The slot tooltip is the game's item tooltip** (owner ruling 8, the window redo's spec 6).
  Point at a mat in the flyout and in the grid → the game's own item tooltip: the name in its quality
  color, Auctionator's price when it is loaded, then one gold line, `Shopping list: need N more` when
  the mat is on the shopping list with more to buy, else `Held: N`, and last one gray hint line,
  `Click: where it's used · Shift-click: link · Alt-click: hide · Right-click: menu`, with no TradeCraft
  block. Turning Add TradeCraft to item tooltips off or on changes nothing here. In combat the tooltip still opens. With
  a fresh cache, the first hover may read `Loading item N` → it fills in a moment while the pointer
  stays. Keep the pointer on a mat while you loot or sell something (or while Auctionator or the
  client refreshes the tooltip) → the need line and the hint line stay, still last, and no block
  appears. Result: owner reported pass (2026-12-25)
- **BAR-17. The drag strip's title.** `/tc unlock` → the bar's drag strip reads `TradeCraft - Mats
  bar` (no "Ka0s"), and pointing at the strip shows the same title over "Drag to move the mats bar.";
  `/tc lock` hides it. Result: owner reported pass (2026-12-25)
- **BAR-18. The Mats Bar page's six tabs** (the window redo's R5; rewritten by the settings rework,
  2026-12-09, and the settings review of 2026-12-30; five tabs passed on 2026-12-24). Open Mats Bar →
  the tabs read General, Layout, Look, Counts and names, Items and Order. General shows
  Show the mats bar alone at the top with no heading over it, then a Visibility block (When the bar
  shows, Combat opacity (%), Faded opacity (%) beside it on the next line, then Opacity). Layout shows a
  Bar block (Bar layout, Growth direction, Buttons before wrap (0 = never), Wrap growth direction, Icon size (px), Spacing
  (px), Padding (px), Sort the grid, Scale) and a Flyout block (Opens on, Flyout growth direction, Maximum items in
  one column, Items per row after that, Sort the flyout, Flyout scale (%), Flyout spacing (px), Close delay (seconds)); Look
  shows Backdrop and border (Show bar backdrop alone, Backdrop color beside its own Use class color with its
  Use the skin's color on the next line, Show bar border alone, Border color beside its own Use class color
  with its Use the skin's color on the next line, Border thickness (px, 0 = the skin's)), Flyout (Use
  its own backdrop and border, then the same block for the flyout), Slots (Slot border
  color, the Border block, the Background color pair, Icon zoom (%)). Counts and names shows Show counts and Gray
  a 0 held only elsewhere with no heading, then Bags count and Account total (each a Font block, then its
  position and X and Y offset), then Category names (the switch, the label rows, Category accents last). Moving Scale or Opacity here moves General's Master
  controls slider too. Turn Show the mats bar off → every other row on every tab dims, and pointing at
  one on Layout says Needs Show the mats bar (Mats Bar > General). Point at Defaults → its first
  sentence names Always show, Never show, the moved mats, My categories and the category order.
  Bar layout Grid → Buttons before wrap, Wrap growth direction and the whole Flyout block (its heading too) are gone,
  Sort the grid appears, and Scale is still drawn once, last on the tab; Bar layout Bar → they are back,
  Sort the grid is gone, and Scale sits right after Padding (px); under Grid, Look's Flyout
  block shows one line saying its settings are hidden and where Bar layout is picked. Result:
- **BAR-19. Grow and wrap.** With five or more categories held: Growth direction Left → the first category
  is at the right end; Up and Down → one column, the first at the bottom or the top. Set Buttons
  before wrap (0 = never) to 2 → the bar breaks into lines of two, the next line below (Wrap growth direction Down) or above
  (Up); with Growth direction Down, Wrap growth direction offers Right and Left only and shows one of them (never
  blank). Padding (px) 12 → the icons sit further
  in from the backdrop's edge. Reopen the page with a profile last saved by v0.2.0 with Orientation
  Vertical → Growth direction reads Down and Wrap growth direction Right, and the bar is still a column. Result: pass (owner-marked 2026-12-10)
- **BAR-20. The flyout's settings.** Flyout growth direction Left (and Up, Down, Right) → every flyout opens that
  way wherever the bar sits; Away from the screen edge → the v0.2.0 rule. Maximum items in one column 3, Items
  per row after that 2 → four herbs open as two rows of two. Sort the flyout By name, then By quality → the first slot next
  to the button follows. Flyout scale (%) 150% → the flyout is larger than the bar; Flyout spacing (px) 12 → it stands off, the same distance at Flyout scale 50% and 200% (a downward flyout still
  clears the category name); Close delay (seconds) 1.5 → a hover flyout lingers that long.
  Result: pass (owner-marked 2026-12-10)
- **BAR-21. Backdrop, border and slot colors, through a skin switch.** Both Use the skin's color
  boxes are ticked and the bar wears the skin's backdrop and border. Pick a red backdrop and a green
  border → nothing changes while the boxes are ticked; untick both → the bar and its flyout take red
  and green; switch skins → both stay red and green while the icons and labels follow the new skin;
  tick Use the skin's color again → that color is back on the skin, with the Never show list and the
  category order untouched. Open a swatch and cancel → nothing changes. Show bar backdrop off → no fill,
  the edge stays; under Ka0s Default Show bar border off → no edge; Border thickness (px, 0 = the skin's) 3 → a thicker flat
  edge. Under WoW Default with thickness 0 → its tooltip border draws and Show bar border reads ticked and
  dimmed. `/tc probe` lists `C_Item.GetItemQualityByID` and `C_Item.GetItemQualityColor`. Slot border color Item quality → each slot edged in its
  item's quality color; Category → in its category's accent (herbs green, cloth tan), the same hue
  under every skin (metal and parts stay apart); Icon zoom (%) 0 → the icons' dark rims show, 20 → they crop tighter. Count position
  Top left, Label position Above the slot, Label font size 14, Label text Short name (Elem., Ench., Leath.)
  and Category accents each show at once. Result: pass (owner-marked 2026-12-10)
- **BAR-22. Visibility** (rewritten by the settings rework, 2026-12-09: the rows moved to Mats Bar >
  General > Visibility). Faded opacity (%) 40% → the bar dims until the pointer is over it, a slot or
  the open flyout, and comes back on leaving; moving from a category into its flyout, and through the
  close delay after leaving it, the bar does not flicker out. When the bar shows On hover → it is
  unseen until pointed at (still there to point at), and `/tc unlock` shows it in full to be placed.
  Combat opacity (%) 30% → it dims as a fight starts and comes back after. Out of combat only → it
  hides the moment a fight starts, with no taint or blocked-action message, and returns after. Point
  at Faded opacity (%) → its tooltip ends Multiplied by Master opacity on the General page > Master
  controls. Result: pass (owner-marked 2026-12-10)
- **BAR-23. Always show and Bar shows** (the window redo's R6, spec 9). Mats bar → Items: the tab
  reads Which items (Bar shows), Always show, Never show, Category for an item and My categories.
  Type the name of a mat in your bags into Always show's box and press Enter → it is listed with its
  category; add one by id and one by Shift-clicking its link into the box; type a name nothing has →
  an orange line under the box says no item has that name, and nothing is added; type `123456789` →
  one chat line says the game knows no item with that id, and nothing is added. Add a mat you hold
  none of (by id) → it stands on the bar at 0, desaturated, in its category's flyout or grid row;
  loot one → it takes its color and its count. Bar shows Only my Always show list → only those mats
  remain; remove them all → the bar stays on screen with one line, `Always show is empty. Add mats
  on Mats Bar > Items.`, nothing cut or overlapping. Back to Every mat I hold → the
  bar is as before. Turn Show the mats bar off → every editor on the Items tab is grayed out. Result: pass (owner-marked 2026-12-10)
- **BAR-24. Never show with its add box.** Type a mat's name into Never show's box → it leaves the
  bar and, if it was on Always show, leaves that list. Hide an item that is not a mat (a sword) →
  listed with `Other` beside it. Alt+click a mat on Always show → it moves to
  Never show. Remove it from Never show → it is back. In combat a change on either list is refused
  with one gray line. Result: owner reported pass (2026-12-25)
- **BAR-25. Categories: overrides and your own** (the name box reworded for SB-TC-02). Under My categories type
  `Alchemy supplies` in New category name and press Enter → listed with 0 items; adding `alchemy SUPPLIES` again or
  `Herb` → one chat line says the name is taken, and the name stays in the box. Under Category for an
  item pick Move it to Alchemy supplies and add a vial → it leaves its
  category on the bar for a new Alchemy supplies button (its name under it, its accent the Other
  family's), and the list shows it with 1 item. Pick Move it to Herb and add a herb → one chat line
  says it is already in Herb, and nothing is listed. Type `Kräuter und Öle für Tränke` as a category name → the box
  stops at 24 letters and the Add inside it takes what it holds, with no chat line (accented letters count once). In combat
  the name box and Remove under My categories change nothing, and a name typed before the fight is still there after it. On
  the Order tab Alchemy supplies is a row like the
  others: drag it to the top → the bar lays it first. Remove the category → the vial is back in its
  own category, the Order tab has one row fewer and still drags. Result:
- **BAR-26. The right-click menus** (spec 9, 10). Right-click a mat in a flyout or the grid → a Ka0s
  menu at the pointer: Move to category ▸ (every category, its own ticked; your own ones too), Always
  show (ticked when on), Never show, Open the shopping list. Pick another category → the mat moves.
  Open the shopping list → the shopping window toggles. Right-click a category button → Open the
  shopping list and Mats bar settings (opens this page). In combat the menu still opens and its
  picks work, with no taint or blocked-action message, and Mats bar settings is grayed out with a
  tooltip saying the settings open out of combat; with the menu still open, leave combat → it is
  live again. Result: owner reported pass (2026-12-25)
- **BAR-27. A slot click opens the mat view** (Recipe Tree round 3, spec 7). With the Professions
  window closed, click a mat on the mats bar → the Recipe tree opens floating on the mat alone, one
  band with its icon and `Held: N`, and the card on `Used in` listing the recipes that use it, the
  ones you know first, with the Footer reading `Used in N recipes · K known`. Open a profession and
  click another mat → the tree is docked and shows that mat. Fold the details pane, then click a mat
  → the pane unfolds on its `Used in` tab. Click a recipe in the list → its full tree opens. Enter
  combat (a training dummy) and click a mat → the mat view opens with no taint or blocked-action
  message. `/tc disable`, then click where the bar was → nothing; `/tc enable`. The slot's hint line
  reads `Click: where it's used · Shift-click: link · Alt-click: hide · Right-click: menu`. Result: owner reported pass (2026-12-25)
- **BAR-28. The Order tab's note has room under it** (LibKa0s#127, LibKa0s v1.129.0). Open the Mats
  Bar page's Order tab → an 8 px gap, the same as under a settings row, separates the note (`Both
  layouts list the categories in this order. ...`) from the first drag row; the note no longer
  touches it. Result: owner reported pass (2026-12-25)
- **BAR-29. The Mats Bar page's Defaults asks first** (options-ui-§13, LibKa0s v1.130.0's
  `O.RefuseInCombat`). Put a mat on Always show and move another to a different category, then press
  the Mats Bar page's Defaults → a Yes / No popup names the page and Always show, Never show, the moved
  mats, My categories and the category order, and nothing has changed yet. No → both entries stay.
  Defaults again, Yes → both are gone and every Mats Bar setting is back to its default. Press Defaults,
  leave the popup open, enter combat, press Yes → a gray line says it changes out of combat and nothing
  resets. Every other page's Defaults still resets on the click. Result: pass (owner-marked 2026-12-10)
- **BAR-30. Use class color on the backdrop and border** (LibKa0s#135 S-2). Mats Bar > Look >
  Backdrop and border: Use class color sits right of Backdrop color and of Border color, both unticked;
  Use the skin's color sits on the line below each. Pick a half-transparent red backdrop and tick its
  Use class color → the bar and its flyouts fill in your class's color at the red swatch's opacity,
  with Use the skin's color still ticked; untick Use the skin's color → still the class color. Tick the
  border's Use class color → the edge draws in your class's color. Point at Backdrop color → its tooltip
  says it is not read while Use class color is on, except for its opacity; the swatch is never grayed
  by it. Switch skins → the class colors stay. Untick both → the colors go back to what the skin's
  boxes and the swatches say. Result: pass (owner-marked 2026-12-16)
- **BAR-31. Icon zoom starts at 8%** (IR-R-TradeCraft, the library's 0.08 crop). Mats Bar > Look >
  Slots: Icon zoom (%) reads 8 on a fresh profile; the slider runs 8 to 25 and will not go below 8; its
  tooltip says 8% is the least. The slot icons show no rim at 8. Drag it to 20 → the art zooms in;
  back to 8 → the rim stays trimmed. On a profile saved with a zoom of 7 or less before the update, the
  slots draw at 8 and the slider reads 8. Result: owner reported pass (2026-12-25)
- **BAR-32. The category order on the library's pooled list** (IR-R-TradeCraft, LibKa0s#161). Mats Bar
  > Order → one row per category, each with its handle and row box, `1. ` to the last. Drag Cloth above
  Herb → the line shows where it lands, the ghost names it, the drop renumbers the rows and the bar
  re-lays in the new order. Switch to Items and back to Order several times → the rows are the same, no
  doubled or missing row, no handle left floating. Add a category of your own on Items → Order shows one
  row more, and dragging it works; remove it → the row goes. Start a drag and close the settings panel
  mid-drag → no row stays stuck to the pointer and nothing is written. Switch skins with the tab open →
  the boxes and handles follow. No Lua error. Result: owner reported pass (2026-12-25)
- **BAR-33. Two numbers on every slot** (the account-wide mats bar, MA-07; 2026-12-24 design). With Ka0s Loot History enabled, on a character
  holding some Linen Cloth in its bags and more in its bank (and an alt holding some too, captured by
  Loot History), `/reload` → Linen Cloth's slot shows the bags count near its usual corner (bottom right)
  and, under it, smaller and in the same color as the bags count, the account total as `/N` (bags + bank + mail + auctions of this character and every
  alt) on the bottom edge (Total position Under the count, the default, BAR-47). The total matches Loot History's Holdings tooltip summed over those places.
  The Cloth button on the bar layout shows the category's bags total and its account total the same
  way. Switch to the grid → the same two numbers on every slot. Turn Show counts off → both go. Result: pass (owner, WoW Forever, 2026-12-24).
- **BAR-34. A mat held only elsewhere is dimmed** (the account-wide mats bar, MA-07; 2026-12-24 design). With a mat that sits only in the bank
  or on an alt (none in your bags) → it is on the bar, its icon darker but still in color (not gray),
  its bags count `0` in the count's own color (white under Ka0s Default, not gray; Gray a 0 held only
  elsewhere, off by default, brings the gray back, BAR-47) and its total in the count's color. Put one in your bags → the slot is at full
  brightness, the count in its normal color, without the bar re-laying. Put an Always show mat that no
  character holds on the list → its slot is fully gray (desaturated), `0`, no total, as before.
  Result: pass (owner, WoW Forever, 2026-12-24).
- **BAR-35. The priority order** (the account-wide mats bar, MA-07; 2026-12-24 design). Open a flyout (or a grid row) holding bag mats, a
  bank-only mat and an alt-only mat → the bag mats come first, then the bank-only mat, then the
  alt-only one, whatever their counts. Within the bag mats, the order still follows Sort the flyout (biggest
  stack first, by name, by quality). Result: pass (owner, WoW Forever, 2026-12-24).
- **BAR-36. The Locations list: drag and tick** (the account-wide mats bar, MA-07; 2026-12-24 design). Mats Bar > Items → the tab opens with a
  Locations section: Count the whole account (ticked), a one-line help, then eight rows with a handle
  and a box each, all ticked, in this order: Bags, Bank, Mail, Auctions, Alts' bags, Alts' banks, Alts'
  mail, Alts' auctions. Point at a row → its hint (Mail and Auctions say they count as of the last
  mailbox or auction house visit). Drag Alts' bags above Bank → the rows take the new order and the
  alt-only mat now comes before the bank-only mat in its flyout. Untick Bank → the bank-only mat leaves the bar and every total drops by
  what the bank held. Untick Bags → bag mats stay, their bags count unchanged, and rank after the
  other locations. Switch to Order and back → the rows are the same. In combat a drag or a box prints
  the gray combat line and changes nothing. `/reload` → the order and ticks are kept. Result: pass (owner, WoW Forever, 2026-12-24).
- **BAR-37. Count the whole account off** (the account-wide mats bar, MA-07; 2026-12-24 design). Untick Count the whole account → the bar is
  exactly the bags-only bar: one number per slot, alone in its corner (no `/N` line), no totals, no dimmed mats, mats held only
  elsewhere gone, and the Locations rows dimmed, their tooltip ending "Needs Count the whole account,
  and Loot History or Syndicator." Tick it again → the totals come back. Turn the mats bar off
  (Mats Bar > General) → the Locations rows dim and say they need Show the mats bar. Result: pass (owner, WoW Forever, 2026-12-24).
- **BAR-38. Without Loot History** (the account-wide mats bar, MA-07; 2026-12-24 design). Disable Ka0s Loot History (and have no Syndicator),
  `/reload` → the bar is the bags-only bar (one number, no dimming), Count the whole account still
  ticked, the Locations rows dimmed with the tooltip naming Loot History or Syndicator. No Lua error.
  With Syndicator alone installed, `/reload` → record whether the totals show (they need a Syndicator
  build offering `GetAllCharacters` and `GetByCharacterFullName`; without them the bar stays bags-only).
  Re-enable Loot History. Result: pass (owner, WoW Forever, 2026-12-24).
- **BAR-39. An alt's mail and auctions after a visit** (the account-wide mats bar, MA-07; 2026-12-24 design). On an alt, post a stack of Linen
  Cloth on the auction house and mail another to the main; log onto the main → Linen's total counts
  the alt's auction (Loot History recorded it at the alt's visit). Record whether the mail on its way
  counts before the main opens a mailbox. Open the mailbox → the mail counts (in Mail, this
  character's). Take it → the total stays the same and the bags count rises, with no `/reload` (the
  bar follows Loot History's holdings change). Result: pass (owner, WoW Forever, 2026-12-24).
- **BAR-40. The total's corner follows Count position** (the account-wide mats bar, MA-07; 2026-12-24 design). Mats Bar > Counts and names > Bags count > Count
  position (with Account total > Total position set to Opposite the count, the old default): Bottom right → the total at top right; Bottom left → top left; Top right → bottom
  right; Top left → bottom left; Center → the total along the top edge, centered. The two numbers never
  overlap, at Icon size 24 and at 64. Switch skins → the total stays in the count's color (the new skin's
  HUD text color) and the away `0` stays in the count's color (gray only with Gray a 0 held only
  elsewhere on). Result: pass (owner, WoW Forever, 2026-12-24).
- **BAR-41. The total in the count's color** (the look design, ML-01; 2026-12-24 design). On a fresh
  profile with Count the whole account on and Loot History enabled → every slot's account total draws
  in the same color as its bags count (the skin's HUD text color, white under Ka0s Default), no gold
  anywhere; the total is smaller (10 against the count's 12). The away `0` draws in the count's color
  too (not gray). Switch to every
  shipped skin → the two numbers change color together and always match. Result: pass (owner, WoW Forever, 2026-12-24).
- **BAR-42. The counters' Font blocks** (the look design, ML-01). Mats Bar > Counts and names > Bags count: Font,
  Font size, Font color beside Use class color, Font flags, Font shadow, then Use the skin's font, Use
  the skin's color and Use the skin's shadow (all three ticked); then Count position and X offset (px)
  and Y offset (px). Account total has the same block, then Total position and its offsets. Untick
  Bags count's Use the skin's font and pick another Ka0s font → only the bags counts change face; Font
  size 16 → only they grow. Untick its Use the skin's color and pick red → only the bags counts turn
  red; tick Use class color → your class's color at the swatch's opacity. Font flags Thick outline,
  then untick Use the skin's shadow and tick Font shadow → the outline and the shadow show on the
  bags counts only. Do the same on Account total → only the totals change. Each shows on the bar's
  category buttons, the flyout's slots and the grid alike, and in test mode (`/tc test`). Switch skins
  → a picked face, size and color stay; the rows still on the skin follow it. Result: pass (owner, WoW Forever, 2026-12-24).
- **BAR-43. The counters' places** (the look design, ML-01). Bags count > X offset (px) 5 → every bags
  count moves 5 px right (under the default Under the count its `/N` line moves with it, BAR-47); Y
  offset (px) -5 → 5 px down; back to 0 → its old place. Account total >
  Total position Opposite the count with Count position Bottom right → the total at top right (BAR-40);
  Total position Bottom left → the total at bottom left whatever Count position says; Top, Bottom and
  Center place it along that edge or in the middle; its X and Y offset move it from there. At Icon
  size 24 and 64 the numbers stay on their icon. Turn Show counts off → both blocks dim and both
  numbers go. Untick Count the whole account (or run without Loot History and Syndicator) → the
  Account total rows dim and no total draws; the Bags count rows
  stay live. Result: pass (owner, WoW Forever, 2026-12-24).
- **BAR-44. The shared slot border and background** (the look design, ML-02). Mats Bar > Look > Slots:
  Slot border color (The border color below), then Border style, Border thickness (px, 0 = the skin's),
  Border color beside Use class color, Use the skin's border and Use the skin's color (both ticked),
  then Background color beside Use class color and Use the skin's color (ticked). On a fresh profile the
  slots look exactly as before: the skin's 1 px edge, no fill behind the icons. Untick Use the skin's
  border, Border thickness 3 → a thick flat edge on every category button, flyout slot and grid slot,
  drawn under the counts and totals (no edge cuts a number's outline in the corner); pick a
  LibSharedMedia style → it draws; None → only the skin's 1 px edge remains. Untick Use the
  skin's color and pick green → the edges turn green; tick Use class color → your class's color. Slot
  border color Item quality → the edges take each item's quality color while the style and thickness
  stay, and the three color rows dim; Category → the category accents, the same. Untick the
  background's Use the skin's color → each icon shrinks by 2 px on every side and a half-black frame
  shows around it, on every category button, flyout slot and grid slot (ML-05); with the thick edge
  above still set the icon sits inside the edge too, so the frame shows between edge and icon; at Icon
  size 24 with Border thickness 16 the icon still keeps half its slot; pick blue → a blue frame; Use
  class color → your class's color at the swatch's opacity; drag the swatch's opacity to 0 → the frame
  goes and the icon fills its slot again.
  Switch skins → the picked edge and fill stay, the rows still on the skin follow it. Result: pass (owner, WoW Forever, 2026-12-24).
- **BAR-45. The flyout's own backdrop and border** (the look design, ML-03). Mats Bar > Look > Flyout
  on the bar layout: Use its own backdrop and border (unticked), then Show flyout backdrop,
  Backdrop color with its Use class color and Use the skin's color, Show flyout border, Border color with its
  two, Border thickness, all dimmed. Open a flyout → it wears the bar's backdrop and border. Tick the
  switch → nothing changes yet and the rows wake. Untick the flyout's Use the skin's color and pick a
  dark red backdrop, Border thickness 3, a gold border → only the flyout changes; the bar keeps its own
  look. Untick Show flyout backdrop → the flyout has no fill while the bar keeps its. Untick the switch →
  the flyout is back on the bar's look, the flyout's rows kept for next time. Bar layout Grid → the Look
  tab's flyout rows are gone. With the switch on, under WoW Default with the flyout's thickness 0 → its tooltip border
  draws and Show flyout border reads ticked and dimmed, as Show bar border does. Result: pass (owner, WoW Forever, 2026-12-24).
- **BAR-46. The look through a skin switch and a reload** (the look design, ML-01 to ML-03). With a
  picked counter face and color, a custom slot edge and fill, and the flyout's own look on, switch
  through every shipped skin with a flyout open → the counters, the slot edges and fills, and the
  flyout's backdrop all repaint at once, picked values kept, the rows on the skin following it, no
  stale color left on any slot. `/reload` → everything as left. Press the Mats Bar page's Defaults and
  accept → the counters, the slots and the flyout are back to the fresh-profile look (BAR-41, BAR-44).
  No Lua error throughout. Result: pass (owner, WoW Forever, 2026-12-24).
- **BAR-47. The stacked counters** (the stacked counters, MS-01; [the design](superpowers/specs/2026-12-24-matsbar-stack-design.md)).
  On a fresh profile with Count the whole account on and Loot History enabled → every slot shows its
  bags count over `/total` at the bottom right: the total (`/26`) on the icon's bottom edge, the count
  just above it in the larger font (12 against 10), both white under Ka0s Default. A mat held only
  elsewhere → its `0` is white too, its icon still darker (not gray). A mat whose bags hold all you own
  → `9` over `/9`, the second line still shown. The category buttons, the flyout and the grid all draw
  the pair. Mats Bar > Counts and names > Account total > Total position reads Under the count; pick Opposite the
  count → the total moves to the top right as a bare number (no `/`); pick Bottom left → it sits there,
  bare; back to Under the count → the stack returns. Bags count > Count position Top right → the count
  in the top corner with `/total` under it; Center → the pair in the middle, the count over the total;
  Bottom left → the stack at bottom left, both left-aligned. At Icon size 24 and 64 the two lines stay
  on their icon and never overlap. Bags count X offset (px) 5 → the whole pair moves 5 px right;
  Account total Y offset (px) -3 → only the `/total` line moves down, the count staying where it was.
  Untick Count the whole account → each count sits alone in its corner, no `/` line; tick it again →
  the stack returns without a `/reload`. Gray a 0 held only elsewhere, at the top of the tab (unticked, dimmed
  while the account mode is off) → tick it → the away `0`s turn gray, their icons unchanged; untick →
  white again. `/reload` → as left. No Lua error. Result: pass (owner, WoW Forever, 2026-12-24).
- **BAR-48. The header in both layouts** (TradeCraft#7; [the design](superpowers/specs/2026-12-30-matsbar-header-trainers-design.md)).
  With Loot History enabled and mats in your bags and bank → a thin strip sits on top of the bar, `Mats` at its left
  and a person icon (Character) and a group icon (Account) at its right, Account lit. Click Character → the counts drop to your bags alone, no
  `/total`, and Character lights; Mats Bar > Items > Count the whole account is unticked. Click Account → the
  totals return and the box is ticked. Click the lit side → nothing moves. Point at each side → a tooltip titled with its
  word. Bar layout Grid → the same strip over the rows. Growth direction Up, Left and Down → the strip stays on top.
  **Fail:** a slot under the strip, a word in place of an icon, icons away from the right end, or a Lua error. Result: pass (owner-marked 2026-12-30)
- **BAR-49. One icon wide** (TradeCraft#7). Mats Bar > Layout: Growth direction Down, Icon size 24, Spacing and Padding
  at their least → `Mats` goes and the person and group icons stay, side by side at the right inside the bar's
  edge. Click each → the bar switches. Point at each → the tooltip's title is Character or Account. Raise Icon
  size and set Growth direction Right a step at a time → `Mats` comes back, and the icons stay at the right. Put the settings back.
  **Fail:** an icon past the bar's edge, or a side that cannot be clicked. Result: pass (owner-marked 2026-12-30)
- **BAR-50. Unlocked, and Show header** (TradeCraft#7). `/tc unlock` → the drag strip docks above the bar and the header
  stays inside it. Drag by the header, beside the switch → the bar moves; `/tc lock`, drag there again → it does not. Mats Bar >
  Look > Show header off → the strip goes and the bar is as it was before the header, 24 px shorter; on → back. Set the bar to
  fade → the header fades with it, and pointing at the switch brings the bar back. Result: pass (owner-marked 2026-12-30)
- **BAR-51. Every skin** (TradeCraft#7). `/tc skin`, hover each skin in turn → the strip takes the skin's title bar
  color with a line under it, the lit side is easy to tell from the other, and both icons read clearly inside the bar's
  border. Close the picker without Apply. Tick Ignore fonts on the General page → `Mats` changes face with the counts. Untick it again. Result: pass (owner-marked 2026-12-30)
- **BAR-52. With and without a data addon** (TradeCraft#7). With Account lit, disable Loot History and Syndicator and
  `/reload` → Character is lit, Account is grayed out, and its tooltip names both addons; clicking it does nothing. Enable
  one again and `/reload` → Account is lit without a click. Pick Character with no mats in your bags (all of them in the
  bank) → the header stays up alone; click Account → the mats come back. Result: pass (owner-marked 2026-12-30)
- **BAR-53. In combat, and across a reload** (TradeCraft#7). Bar locked, Opens on Click, click a category to open its flyout,
  then start a fight → click Character, then Account → the bar and the open flyout follow each time, the flyout does not
  close, and there is no error or blocked-action message. After the fight pick Character, `/reload` → Character is still
  lit. With the bar low on the screen, open the flyout of the category under the switch → it stands above the header, and the
  switch can be clicked. Set Opens on Hover and Close delay to 0, point at that category and move straight up → the
  flyout is still open when the pointer reaches it. Result: pass (owner-marked 2026-12-30)
- **BAR-54. New category name is a save box** (SB-TC-02, LibKa0s v1.151.0). Mats Bar > Items > My categories → the box has
  a plain edge and a muted **Add** inside its right end, and no Add button beside it. Type `Potions` → orange edge, lit
  **Add**. Click elsewhere, change Bar shows on the same tab, click the Order tab and back, close and open the settings
  window → no category is made, and `Potions` is still there, still orange. Press Escape → empty, plain edge. Type it
  again and press Enter → the category is listed, and the box is empty with a green edge, a check mark and **Saved** for two
  seconds, then the muted **Add** again. Add `Scrolls` with the **Add** inside the box → the same. Type `potions` and
  press Enter → one chat line says the name is taken, and the name stays, still orange. This addon has no text row the
  library draws by itself, so the profile is checked here: with that name still in the box switch to another profile on the
  Profiles page, and back → the box is empty both times and neither profile gained a category. Type again and
  `/reload` → it is gone. Turn Show the mats bar off → the box and its Add are grayed out and a click on Add does nothing.
  Switch to another skin and look again → the edge and the button take its colors. **Fail:** a category made by clicking away, a
  name lost by a redraw or carried into another profile, an edge and a word that disagree, or a Lua error. Result:
- **BAR-55. The header's tooltips sit above their icons** (TC-32). Point at the person icon, then the group icon on
  the mats bar's header → each tooltip opens centered just above its icon, not beside the bar. With the bar at the top of
  the screen it opens below the icon instead. **Fail:** a tooltip beside the bar or over the icon. Result:
- **BAR-56. The numbers and names on their own tab** (the 2026-12-30 settings review, D-8). Note a few
  settings on Mats Bar > Counts and names that you had changed before the update (a font size, a position,
  Label text) → each still shows your value, and the bar looks as it did. Change Font size under Bags count,
  then Label text under Category names → each shows on the bar at once. **Fail:** a value back at its default,
  a heading with nothing under it, or a Lua error. Result:

## Mats tree

The Mats tree window arrived with the v0.2.0 plan's M4 and retired with Recipe Tree round 3's R4: the
reagent card's Used in tab and the Recipe tree's mat view (a mats-bar slot's click) took its job.

- **MATS-1.** Retired in round 3 R4: the Mats tree window is gone; CARD-12 and BAR-27 cover its job. The number is never reused.
- **MATS-2.** Retired in round 3 R4: the Mats tree window is gone; CARD-12 and BAR-27 cover its job. The number is never reused.
- **MATS-3.** Retired in round 3 R4: the Mats tree window is gone; CARD-12 and BAR-27 cover its job. The number is never reused.
- **MATS-4.** Retired in round 3 R4: the Mats tree window is gone; CARD-12 and BAR-27 cover its job. The number is never reused.
- **MATS-5.** Retired in round 3 R4: the Mats tree window is gone; CARD-12 and BAR-27 cover its job. The number is never reused.

## Moving between the trees

A Recipe tree row's moves arrived with the v0.2.0 plan's M4, between two trees; since round 3 R4 the
Recipe tree is the only tree and every move shows where a row's item is used in it.

- **NAV-1.** Retired in round 4: the row's ↗ mark and its go column are gone (the owner's feedback); NAV-2 (Ctrl-click) and NAV-3 (the row menu) cover its job. The number is never reused.
- **NAV-2. Ctrl-click** (rewritten in round 3 R4). Ctrl-click a reagent in the Recipe tree → it is
  selected and its card opens on `Used in`, and no other window opens; Ctrl-click the recipe band →
  the made item alone as the tree's one band, the card on `Used in`, and the tree stops following the
  Professions window's selection until you click `Recipe tree ›` or pick another recipe there. A
  row's tooltip hint reads `Ctrl-click: where it's used · Shift-click: link · Right-click: menu`.
  Ctrl-click an enchant's band → nothing happens, and its tooltip hint reads only
  `Right-click: menu`. Result:
- **NAV-3. Shift-click links.** With the chat box open, Shift-click a row in the Recipe tree → the item's
  link is inserted and no window opens or changes. Result:
- **NAV-4. The row menu** (rewritten in round 3 R4). Right-click a row → a skinned menu at the
  pointer: Show where it's used (as Ctrl-click; on an enchant's band disabled, with the tooltip `This
  row has no item`), Show in Professions (only on a recipe you know), Link to chat, and on a recipe
  row Add to shopping list and Add to tracker (also on a Recipe
  tree item root, `/tc tree <item>`, live only while its maker is learned). Each does what it says;
  the menu closes on a pick or a click outside. With the menu open, press Escape (or `/tc hide`, or
  close the Professions window under the docked tree) → the menu closes with the window. In test
  mode a right-click opens no menu. Result:
- **NAV-5.** Retired in round 3 R4: the swap mark went with the Recipe tree's in R2 and with the Mats
  tree window in R4; NAV-2 and NAV-4 cover what remains. The number is never reused.
- **NAV-6. Show in Professions, then craft.** With the profession open, right-click a known recipe's
  row → Show in Professions → the Professions window selects that recipe. Craft it at once → it
  crafts with no "blocked action" or taint error (`/console taintLog 1`, then check the log). In
  combat the menu has no such row, and a pick made just before combat says it waits. If the client
  lacks `C_TradeSkillUI.OpenRecipe` (`/tc probe`), the row never appears, nor while the Professions
  window shows another player's linked or the guild's profession. Record what the client did in
  docs/forever-quirks.md. Result:
- **NAV-7.** Retired in round 4 with the ↗ mark it checked; TREE-30 checks the rows' hover and selection. The number is never reused.
- **CARD-1. The recipe-info fields.** Open a profession, select a recipe, then `/tc probe` → the
  `Recipe info fields` row lists every field of that recipe's info as `name=type`, and `Profession
  skill` reads your skill (or `unreadable`). Record whether any field carries the skill thresholds
  (the orange, yellow, green and gray levels); if so, note the four names here and in
  docs/forever-quirks.md (filling `C.SKILL_THRESHOLD_FIELDS` is the follow-up). Also record whether
  `C_TradeSkillUI.GetProfessionInfoByRecipeID`, `C_Item.GetItemSpell`, `C_Spell.GetSpellDescription`,
  `Spell.CreateFromSpellID`, `ContinueOnSpellLoad` and `Auctionator.API.v1` read as present. Result:
- **CARD-2. The sections and the skill bar.** Select a recipe of the open profession → at the top a
  fixed header: the crafted item's 44 px icon, and right of it the recipe's name in gold, a size up,
  with the craft counts muted under it, the two lines centered on the icon's height (round 3 R1); then the sections `Skill`, `Skill-up chance`,
  `Gathered`, `Cost` and `Profit / Loss` (no `Use` since round 5c), each head in gold with a clear gap above it, scrolling under the
  header. Under `Skill`: `Skill range starts at N` (muted) only when the recipe's orange level is a
  real learn rank, then the bar across the pane's full width: four bands, orange, yellow, green and
  gray, each as wide as its range, a crisp 1 px dark line between two bands, each band lit at the top
  and shaded at the bottom with its middle its own clean color (not grayed), a dark border and a thin
  bronze edge round the bar, and a thin white needle with a dark outline at your skill, standing out
  above and below the bar with a small triangle at each end and a glow that fades out a few pixels
  either side (not a bright bar round it); under the bar the four levels at their places and `You: N` under the needle. No text sits
  inside the bar. The levels come from the client's fields or, failing them, from LibKa0s-Recipes,
  whose orange level is 1 for nearly every recipe: then the orange band is about as wide as
  yellow..gray, its first number reads `<N`, and there is no range line. Pick a high recipe (yellow
  around 275) → the four numbers sit apart and none is drawn over another; where two levels are close
  one of them is left out, never overlapped. Result:
- **CARD-3. The skill-up chance.** For a recipe between yellow and gray, check the value at the right
  of `Skill-up chance` against (gray - skill) / (gray - yellow), in the color of the band you are in:
  orange up to yellow reads 100% in orange, yellow and green read in their colors, gray or above
  reads 0% in gray; a recipe you cannot learn yet (skill below orange) shows the bar but no chance. A
  recipe of another profession (open it from a reagent card's Used in list) shows no bar or chance.
  The profit always reads per craft (round 5c). Result:
- **CARD-4. No Use section; a linked view** (round 5c took the Use section off). Select a potion
  recipe (Minor Healing Potion) → no `Use` section and no effect text anywhere on the card. Open
  a guild or linked profession view and select one of its recipes → no `Skill` section, bar or
  chance. Result:
- **CARD-5. A gathered reagent's line.** With ForeverDB loaded, select Minor Rejuvenation Potion (or
  any recipe that takes a herb or an ore) → under `Gathered`, one line per gathered mat: its name,
  then at the right, small and gray, where it comes from (`Herb node · Herbalism 50 · <zone>`), never
  the mat's name twice (v0.2.0 read `Mageroyal: Mageroyal`); a long one is cut before the mat's name
  is. The zone is one on your continent; a mat found only on another continent shows no zone. Click
  it → the waypoint arrow points at it. Vendor and crafted mats have no line here. Result:
- **CARD-6. The cost table, with and without Auctionator.** With Auctionator loaded and the auction
  house scanned, select a recipe → each mat reads `<item> ×N` (just `<item>` for one), its price
  source (`vendor` or `Auctionator`) small and gray
  before the price, and the price right-aligned with the game's gold, silver and copper coin icons.
  Under them `Total` in gold (round 5c: was `Reagents`). Round 5b: under it a `Profit / Loss`
  section, `Vendor sell price` on one row and `Vendor profit` (gold) on the next, then `Auction price`
  (the auction price less 5%, with no note) and `Auction profit`, each profit per craft and a loss in
  red; no caption under them (round 5c). A mat with no price reads `no price` in gray (and so does a
  missing vendor sell price), the total says `(partial)` and no profit rows show. Disable Auctionator and `/reload` → `No auction
  data`, and mats only a vendor sells still priced. Nothing new appears in the SavedVariables.
  Result:
- **CARD-7. The reagent card.** Click a reagent row → its card in the same style: the header with
  the reagent's icon, its name in gold, `<kind> · held N · needed N` muted under it and the row's
  note (`Made by X`, `not learned`, …) on a second muted line, then two tabs, `Sources` (selected)
  and `Used in`, each with a muted count (round 3 R3; the old `Sources`, `Price` and `Recipes` line
  sections and the link to the second tree are gone). Under them the list's column header in the
  skin's list-header band, the rows striped, and a gray hint line at the bottom (the waypoint hint
  only when a row has a place; a crafted-only reagent reads `Shift-click a source to link`). A vendor
  priced at a gold or more shows its whole price in Chance / Price, not cut short. Click `Used in` → the
  recipes using it, `Can` in gold; click another reagent → its card opens on `Sources` again. Switch skins with
  the card open → the header, the tabs, the bands and the rows take the new colors. Click the
  recipe's own row → the recipe card returns with no tabs. Result:
- **CARD-8. The bar against ItemTree's.** With ItemTree's tooltip for the same recipe beside it,
  compare the skill bars: the same four bands in the same proportions with the same dark gaps, gloss
  and edge (the bands as saturated as ItemTree's in their middles), the needle at the same place, as
  thin, with its outline, triangles and fading glow, the levels and `You: N` under the bar. On a
  1 px separator that draws 0 or 2 px wide, or a blurred needle, note the UI scale. Note whether the needle's triangles drew as solid triangles or as small chevrons (the
  chevrons are the fallback where the client has no `SetVertexOffset`) here and in
  docs/forever-quirks.md, and any other difference for the owner. Result:
- **CARD-9. The round 3 card beside ItemTree's** (Recipe Tree round 3, spec 2). With ItemTree loaded,
  open the same recipe in both and set the cards side by side (the owner's screenshot 37 is the
  target): the skill bar 16 px tall with a thin bronze outer edge, a dark border, a 1 px dark gap
  between bands and each band glossed at the top, the needle taller than the bar with a triangle
  above and below. The icon header's icon is the same size as ItemTree's, and the name and the sub
  line sit beside it as ItemTree's do. Note any difference in the bar's colors, the needle's height
  or the header's spacing for the owner. Result:
- **CARD-10. The icon header on both cards** (Recipe Tree round 3, spec 3). Select a crafted recipe →
  a fixed header at the top of the card: the crafted item's 44 px icon with the skin's icon border,
  the recipe's name in gold beside it, `Craft now: N · after sub-crafts: +N` muted under it; scroll
  the card → the header stays and the sections scroll under it. Select an enchant recipe → the icon
  is the enchant's spell icon. Click a reagent row → the reagent's icon, its name, `<kind> · held N ·
  needed N` and, for a reagent with a note (`Made by X`, `not learned`), the note on a second line.
  Click a mat on the mats bar → the header reads `<kind> · held N`. Result:
- **CARD-11. The Sources tab** (Recipe Tree round 3, spec 6). Click a reagent with drops, a vendor
  and a node (Copper Ore, Linen Cloth, a herb) → the card opens on `Sources` with its count. The
  list has Source, Zone and Chance / Price columns under the skin's header band, rows 24 px high and
  striped, and a band per kind (Drops, Vendors, Gathering nodes, Crafted, Other) with its count, in
  that order, only the kinds present; drops read highest chance first. Click a band → its rows fold;
  again → they return. A vendor priced at a gold or more shows the whole price in Chance / Price. On a
  reagent with many drops (Linen Cloth), scroll with the wheel → the list scrolls inside the pane
  and stops at both ends. Hover a drop row → a tooltip with the creature's name, `<subname> · Level
  N · <zone>` where known, `Drops <item>: N%`, `Nearest: x, y (Zone)` on this continent, then the
  hint. Click a row with a known spot → the waypoint arrow points at it; Shift-click → the reagent's
  link in chat. A reagent with no source reads one line (`No source recorded`), and its tab still
  reads `Sources 0`. Disable ForeverDB in the AddOns list and `/reload` → a reagent that is not
  crafted (Copper Ore) reads one line on `Sources` (`Source needs ForeverDB`), its tab reads
  `Sources 0` and still opens; enable it and `/reload` → the bands return. Result:
- **CARD-12. The Used in tab** (Recipe Tree round 3, spec 6, 7). On a reagent's card click `Used in`
  → the recipes that use it, the ones you know first, with Recipe, Uses, Status and Can columns:
  `Known` in green, `Not learned` muted, Can `-` for a recipe you do not know and in gold otherwise;
  the hint reads `Used in N recipes · K known · click one to open it`. Hover a row → the crafted
  item's game tooltip with `Known · you can make N` (or `Not learned`), `Uses N <reagent>` and the
  click hint. Click a row → the Recipe tree opens that recipe's full tree, pinned: selecting another
  recipe in the Professions list leaves the tree where it is, and `Recipe tree ›` on a recipe makes
  it follow the list again; Shift-click → the crafted item's link. Loot or move a stack while on
  `Used in` → the tab and the scroll stay; fold and unfold the pane → still on `Used in`. Open a
  linked or guild profession, then a reagent's `Used in` tab → Status and Can reflect your own
  recipes, and clicking a row opens its tree with no taint. This and BAR-27 cover what v0.2.0's
  used-in window (MATS-1..5) did. Result:
- **CARD-13. The card's bands and stripes** (Recipe Tree round 4). Open a recipe with gathered
  reagents and a price → each section (Skill, Skill-up chance, Gathered, Cost, Profit / Loss) opens on a dark
  header band like the Sources list's `Drops` and `Vendors` bands, its title in gold; the Gathered
  and Cost rows alternate plain and striped as the Sources rows do, starting plain in each section;
  the skill bar is not striped. Text keeps a small margin from
  both edges of the pane. Result:
- **CARD-14. The icon's tooltip** (Recipe Tree round 4). Point at the big icon on a recipe card → the
  crafted item's game tooltip opens beside the window; on a reagent's card → the reagent's; on an
  enchant (no item) → a tooltip with the recipe's name. Move off → no tooltip is left. Result:
- **CARD-15. The slim skill pin** (Recipe Tree round 4). On a recipe card the player's skill shows as
  a thin light line through the bar, outlined dark, with one small caret above the bar pointing down
  at it: no caret under the bar and no glow. It reads on the yellow and green bands, and `You: N`
  still sits under it. Result:
- **CARD-16. Tooltips on the card** (round 5d). Point at each section head (Skill, Skill-up chance,
  Gathered, Cost, Profit / Loss), the skill bar, every row under them, the `Craft now` line under the
  title, Add to tracker and Add to shopping list, and on a reagent the Sources and Used in tabs → each shows a
  tooltip saying what it is; a cost row gives the unit price, the count and the price's source.
  Result: pass (owner, WoW Forever, 2026-12-07).
- **CARD-17. The list's scroll bar** (round 5d). Select a reagent with many sources (Earthroot) →
  a thin bar runs right of the list, its thumb at the top and shorter than the bar; the wheel moves
  it; drag the thumb or click low on the bar → the list follows. A reagent with a few sources → the
  bar still shows, its thumb filling it. The column labels line up with the rows. Result: pass (owner, WoW Forever, 2026-12-07).
- **CARD-18. The Cost rows' AH source** (owner feedback round 8, R8-TC1). With Auctionator enabled
  and scanned, open the Recipe tree on a recipe with a reagent no vendor sells (Elixir of Wisdom's
  Mageroyal) → its Cost row's small note before the price reads `AH`, not `Auctionator`; a vendor
  reagent's note still reads `vendor`. Hover the AH row → the tooltip's `Price from` reads `AH` and a
  line under it says the AH price is Auctionator's last scan. Result: pass (owner-marked 2026-12-16)
- **CARD-19. The reagent header's two lines** (owner feedback round 8, R8-TC2). With ForeverDB
  installed and Auctionator scanned, open the Recipe tree on Elixir of Wisdom and click Mageroyal →
  under its name, line 1 reads teal `Gathered · Herb · AH <coins>` (the whole line teal, the price in
  coin icons) and line 2 `held 0 · needed 1`, its words muted and the two numbers gold (green once you
  hold enough, as the Have column); `Gathered` appears once. Click Empty Vial → orchid
  `Vendor · <coins>`, no AH. Click a crafted reagent → blue `Made by X` (with `not learned` when it
  is); a mat-bar slot's mat view → line 2 `held N`. Switch the skin → the lines recolor. `/tc test`
  and click Copper Ore → `Gathered · Mining · AH <coins>` with the sample price. Hover the two lines →
  the tooltip says where it comes from and that AH is Auctionator's scan. Result: pass (owner-marked 2026-12-16)
- **CARD-20. The header sits up under the title bar** (owner feedback round 8, R8-TC2). Open the
  Recipe tree on any recipe → the right pane's icon and name sit level with the left pane's column
  header (`Reagent  Source  Have`), just under the title bar, with no empty band above them; the
  Sources and Used in tabs and the recipe card's first section follow straight under the icon, nothing
  overlaps, and the hairline between the panes is unchanged. Fold and unfold the details pane, and
  float and dock the window → the same. Result: pass (owner-marked 2026-12-16)
- **CARD-21. One row per kind of node** (LibKa0s#144). In the Recipe tree select a mat mined from a
  common vein → Gathering nodes lists each vein name once, not once per spawn type, with a chance such
  as 80% or 12.6%. The zone beside it is the nearest one with that vein. **Fail:** the same vein twice,
  a farther zone, or a Lua error. Result: pass (owner-marked 2026-12-29)
- **CARD-22. A node's required skill from ForeverDB** (R2-TC, LibKa0s#176). With ForeverDB loaded, select
  recipes that take an herb and an ore, a common one of each and one from a high-level zone → under
  `Gathered` each line reads its kind and skill (`Herb node · Herbalism 50 · <zone>`), and the skill is the one
  the game's own tooltip asks for on that node in the world. A node whose skill is not known reads its kind and zone
  alone. The mat's badge in the left pane says Gathered. **Fail:** `Herbalism 0` or `Mining 0`, a skill that differs
  from the game's, an herb or ore badged Vendor or unknown, or a Lua error. Result:
- **CARD-23. Taught by, a trainer** (TradeCraft#8; [the design](superpowers/specs/2026-12-30-matsbar-header-trainers-design.md)).
  With ForeverDB loaded, open a profession once, then select a recipe you have not learned that a trainer teaches →
  the card's sub-line starts `Not learned`, and its first section is `Taught by`: one row with the nearest
  trainer, its zone and `+N more` when there are more. Point at the row → the profession and the skill needed
  (such as `Engineering 105`), up to eight trainers with their zones, nearest first, then `and N more`. None is of the
  other faction. Leave the card open and travel to another zone → the row changes to the nearest from there. Open the card of a recipe with many trainers
  while on a continent that has none → a trainer is still named, with no stutter. Result: pass (owner-marked 2026-12-30)
- **CARD-24. Taught by, a pattern** (TradeCraft#8). Select an unlearned recipe that only an item teaches → the row names
  the item, then its best source and zone, a vendor before a drop. The tooltip says `vendor` or `drop` beside
  each zone, names no one twice, and has no vendor of the other faction. Recipe: Lesser Stoneshield Potion (Alchemy) → `Liquid
  Stone` and `quest`, and no waypoint on a click. A recipe that a trainer and an item both teach names the trainer, and its tooltip ends with `Also
  taught by` and the item. Result: pass (owner-marked 2026-12-30)
- **CARD-25. A known recipe, and learning one** (TradeCraft#8). Select a recipe you know → no `Taught by` and no `Not
  learned`. Keep an unlearned recipe's card open and learn it from a trainer or its item → with the profession open, both go
  without a reload. Result: pass (owner-marked 2026-12-30)
- **CARD-26. None recorded, and before ForeverDB loads** (TradeCraft#8). Select an unlearned recipe with no recorded trainer or item →
  `A trainer` and `none recorded`, and no waypoint on a click. With ForeverDB disabled, `/reload` and select an unlearned
  recipe → the pattern's name or `A trainer`, with `Source needs ForeverDB`. Enable it again. Result: pass (owner-marked 2026-12-30)
- **CARD-27. Its waypoint** (TradeCraft#8). Click a Taught by row → a waypoint to the trainer or source named, through the
  provider Show waypoints with picks, and one chat line. Follow it → the trainer is there and teaches the recipe. Result: pass (owner-marked 2026-12-30)

## Probe

- **PROBE-1. Facts.** `/tc probe` with the Professions window closed, then open → the debug console
  opens under a `/tc probe` header, chat shows exactly one pointer line, each fact line reads a type
  or `missing`, and the events line lists what fired (talk to a vendor first: `MERCHANT_SHOW` and
  `MERCHANT_CLOSED` are there). Copy the lines here. Result:
- **PROBE-YIELD. Recipe yield.** Craft Heavy Dynamite (spell 3946; LibKa0s-Recipes says madeMin 1,
  madeMax 5) several times and record the counts, or read the recipe's in-game yield text. This is
  the in-game check of the yield formula in LibKa0s `docs/validate-seeds.md`
  (round(base × (1 ± Variance/2))); report the result to LibKa0s if it disagrees. Result:

## Data core

- **DATA-1. Known recipes recorded.** Open a profession you know (Mining, say), then `/tc probe` →
  the console lists `TRADE_SKILL_LIST_UPDATE` among the events seen, and the data-core API paths
  (`C_Item.GetItemCount`, `C_Item.GetItemInfoInstant`, and `C_TradeSkillUI`'s
  `GetChildProfessionInfo`, `GetBaseProfessionInfo`, `GetAllRecipeIDs`, `GetRecipeInfo`,
  `IsTradeSkillReady`, `IsTradeSkillLinked`, `IsTradeSkillGuild`) read `function`; record what
  `GetProfessions` reads, and what the recipe list's facts read (`ScrollUtil.AddInitializedFrameCallback`,
  `EventUtil.ContinueOnAddOnLoaded`, `RecipeList.FilterDropdown`, `RecipeList.ScrollBox.GetDataProvider`). `/reload`, then open `WTF/Account/<account>/SavedVariables/TradeCraft.lua`
  → `TradeCraftDB.char["<Name> - <Realm>"].known` holds one table keyed by the profession's parent
  skill line (186 for Mining, 164 for Blacksmithing), listing only
  recipes you have learned. Record the key you see. Result:
- **DATA-2. A linked profession is left alone.** Click another player's profession link in chat (or
  open a guild member's), then `/reload` and read the same file and table → no new key and no recipe that is
  not yours was added. Result:
- **DATA-3. Bag updates.** Loot or move a stack, then `/tc probe` → `BAG_UPDATE_DELAYED` is counted
  among the events seen, and no Lua error appears. Result:

## Recipe list

- **ROWS-1. Pips.** With some mats in your bags, open a profession you know (Blacksmithing, say) → a
  recipe you can craft now shows a green `×N` pip left of its name, one you hold some of the mats for
  a yellow `satisfied/total` pip, one a known sub-recipe makes craftable (smelt the bars it needs) a
  blue `+N` pip, and one you hold nothing for no pip. Category headers carry none, and neither does a
  recipe you have not learned. The pip does not cover the name, the row's left edge or its expand
  arrow; on Retail's layout the skill-up difficulty icon sits just left of the name, so record
  whether the pip covers it (the owner rules on moving the pip from what you record). Clicking a recipe
  selects it and the Create button works as before. Result:
- **ROWS-2. Repaint.** With the window open, take a mat out of the bank or sell one → within a moment
  the pips on screen change; scroll the list → rows that come into view are right too. No Lua error.
  Result:
- **ROWS-3. Have mats chip.** Click the Have mats chip above Filter → its label lights, recipes with
  no pip dim (the name side; the right edge stays readable), and within a second the label reads
  `Have mats (N)`; click it again → nothing is dimmed. Set Recipe list → Have mats filter to Hide →
  rows still dim, not hide. No frame hitch when turning it on with a long list (`/tc perf` names the
  `rows` and `filter` buckets). Result:
- **ROWS-4. Beside SkillUpForever.** With SkillUpForever enabled, open the same profession → its
  numbers on each row's right edge stay readable with the pips drawn and with the Have mats dim on;
  the chip, above the Filter button with its right edge in line, covers neither the Filter button,
  the search box nor the recipe details to the list's right. Record where each sits. Result:
- **ROWS-5. A linked view.** With your own profession already open, click another player's
  profession link → no pips, no chip, nothing dimmed, with the Have mats filter off and with it on;
  back on your own profession they return. Close the window, loot a few items, reopen → the pips are
  right at once. Result:
- **ROWS-6. Disable.** `/tc disable` with the window open → every pip, dim and the chip go; scroll
  the list → nothing is drawn; `/tc enable` → they come back, and scrolling the list draws pips on
  the rows it lays out (the row initializer, unregistered by the disable, is registered again).
  Result:
- **ROWS-7. The recipe row's tooltip** (Recipe Tree round 4). Point anywhere on a recipe row with a
  pip (its name, the pip, the empty space right of the name) → the TradeCraft tooltip opens beside
  the Professions window, titled with the recipe's name and its pip (`Minor Healing Potion (1/2)`),
  then one line per reagent: a green check or a red cross, the reagent's name and, at the right, held
  / needed (`4/2` in green when held in full, `0/1` in gold when short), and no other text. A green
  `×N` row shows every reagent checked; a blue `+N` row the reagents it is short of crossed. A row
  with no pip shows only the client's own behavior. Click the row → the recipe is selected, as before;
  the client's own row hover still shows. `/tc disable` → no tooltip. 2026-12-13 TC-35 (the tooltip
  showed on some rows and not others): craft a few times and scroll the list up and down well past
  ten screens, then point at every visible recipe row in turn, including ones you have not pointed at
  since opening the window → the tooltip opens on every one, once, laid out once; the row under the
  pointer still shows the client's highlight, and its name keeps its difficulty color after the
  pointer leaves. A long name the client cuts short shows the TradeCraft tooltip, not the client's
  name tooltip. 2026-12-13 TC-37: `/tc probe` with the window open shows `Recipe row hover poll: armed`
  (ROWS-17 checks the click). Result: pass (owner-marked 2026-12-16)
- **ROWS-8. The pip's difficulty color** (round 5). On a profession with recipes across the skill
  bands, the pip's number reads in the recipe's band color at your skill (Mageweave Bandage yellow
  when it is yellow in the list): orange, yellow, green, gray, the same colors as the card's skill
  bar; the pip's backing keeps its state's tint. A recipe the game gives no skill range keeps the
  state's color. Switch the skin → the colors follow, except the orange band, which stays the game's
  orange (round 5b: not a skin's red) on the bar, the pip and the name in every Ka0s skin. Result:
- **ROWS-9. The name's color, a pip on every row** (round 5b). The same profession → every recipe's
  whole name reads in its band color (the pip's color), not the client's white; a recipe the game
  gives no skill range keeps the client's color. Point at a row and move off → its color stays. Every
  recipe with reagents carries a pip: one you hold none of reads `0/N`. `/tc disable` → the names
  take the client's colors back. Result:
- **ROWS-10. The tooltip everywhere, with its skill bar, on the left** (round 5b). Point at a recipe
  you hold no mats for → its tooltip opens, `<recipe> (0/N)`. Point at the pip, and at the skill-up
  arrow left of a name → the same tooltip, not the client's "Guaranteed chance of gaining 1 skill
  ups"; click there → the recipe is selected. Under the reagents a small skill bar: the four bands,
  the caret at your skill and the numbers under it, inside the tooltip and not past its edges. With
  the Recipe tree docked the tooltip opens LEFT of the Professions window, never over the tree; drag
  the Professions window to the screen's left edge → it opens right of the tree instead. Move off →
  the tooltip and its bar go; hover a bag item → no bar left in its tooltip. Result:
- **ROWS-11. Profit on the row and in the tooltip** (round 5b). With Auctionator's prices scanned →
  each recipe row shows its profit per craft right-aligned at the row's right edge (the auction
  house's, a loss in red); disable Auctionator → the vendor's. A recipe with an unpriced mat shows
  none. Point at a recipe → under the skill bar `Auction profit` (only while the auction house prices
  it) and `Vendor profit` (always; `no price` without one), never over the bar. Point at a short name
  and at Undermine Clam Chowder, then at a longer name → the tooltip is the same width each time; a
  name too long for it is cut with `…`, its `(0/N)` kept. Hover a bag item after → its tooltip is
  its own width again. In the Recipe tree, the recipe's band shows no `×1`. Round 5c: a small gap under
  the title, an even gap above and below the skill bar, and the bar runs from the text's left edge to
  its right edge, the same margin each side. In the Recipe tree's Source column `Gathered` reads teal
  and `Vendor` orchid, apart from the Have column's green and gold, under the WoW Forever skin too.
  Result:
- **ROWS-12. The bank and alt counts** (issues #1 and #3). With Ka0s Loot History installed and
  mats for a recipe in the bank and on an alt (not in the bags) → the recipe row's pip keeps its bags
  count and a pale blue `×N` follows the recipe's name one space on (round 5d; not at the row's right), led by a box icon (the bank, the same icon
  Loot History draws for it) and a group icon (the alts) as each holds some; both icons draw (the
  group icon is unconfirmed on WoW Forever: a green square or nothing means it is missing). Point at
  the row → each reagent the bank or an alt holds reads `<box> N · <group> N ·` before its held/needed,
  and a last line `With <icons>` reads `×N`. Take the mats out of the bank → within a moment the hint
  and the tooltip follow. Turn off Count the bank and alts (Recipe List page) → the hint and the
  counts go. Disable Loot History and enable Syndicator → the same, from Syndicator. Neither → the
  setting is grayed and every row reads as before. Result: pass (owner, WoW Forever, 2026-12-07).
- **ROWS-13. No client count after the name** (round 5d). With the pips on → no recipe name is
  followed by the client's `[N]` (Linen Bandage reads `Linen Bandage`, its pip `×16`), and the
  bank/alts hint sits one space after the name. Turn Show mats pips off → the `[N]` comes back; on →
  gone again. `/tc disable` → back. Result: pass (owner, WoW Forever, 2026-12-07).
- **ROWS-14. One pip size** (round 5d). A recipe you can craft (`×8`) and one you hold some mats
  for (`1/3`) → both pips' numbers are the same size, the `×N` size; under the WoW Forever skin too.
  If both now read too small or too large, the size is `C.RECIPE_LIST.PIP_FONT_SIZE`. Result: pass (owner, WoW Forever, 2026-12-07).
- **ROWS-15. The tooltip clears the side tabs** (round 5d). Move the Professions window to the
  screen's left edge so a recipe's tooltip opens on the right, with the Recipe tree closed → the
  tooltip starts past the profession icons hanging off the window's right edge, not over them.
  Result: pass (owner, WoW Forever, 2026-12-07).
- **ROWS-16. Count the bank and alts names its source** (LibKa0s#133, LibKa0s v1.129.0). Open the
  Recipe List page and point at Count the bank and alts: with Ka0s Loot History enabled → the tooltip
  ends `Counting through Ka0s Loot History.`; with Loot History disabled and Syndicator enabled →
  `Counting through Syndicator.` (with both, Loot History). Log in with Syndicator only and hover
  before it finishes its first scan, then again after → the second hover names Syndicator with no
  `/reload`. With neither the row is grayed and shows no tooltip (a disabled check box runs no
  hover). Result:
- **ROWS-17. Click selects the recipe; tooltip on every row incl. the prefix; highlight shows**
  (2026-12-13 TC-37, the owner: after TC-35 a click on a recipe row no longer selected it). Open a
  profession and click several recipe rows, on the name, on the pip / prefix and on the empty space
  right of the name → each click selects that recipe (the schematic on the right changes to it), as
  with TradeCraft disabled; click a category header → it folds and unfolds. Point at every recipe
  row, on the prefix too → the TradeCraft tooltip opens within a moment on each one (the client's
  SkillUps tooltip over the prefix gives way to ours), the row's own highlight shows under the
  pointer, and moving from row to row switches the tooltip; off the list it closes. The name keeps
  its difficulty color after the pointer leaves. Close the Professions window → `/tc probe` shows
  `Recipe row hover poll: stopped`. `/tc disable` with the window open → no tooltip, clicks still
  select. Open the list's Filter menu so it hangs over the rows and point at its entries → no
  TradeCraft row tooltip under the menu, and an entry's own tooltip (if any) stays put. Result: passed (owner, 2026-12-13)
- **ROWS-18. The X/Y prefix shows TradeCraft's tooltip and selects on click** (2026-12-13 TC-38, the
  owner: the prefix still showed the client's "High chance of gaining skill" tooltip). Open a
  profession and hover the X/Y prefix at a recipe row's left (the client's skill-up mark) → the
  TradeCraft row tooltip opens, the same as on the rest of the row, never the client's "chance of
  gaining skill" tooltip; the mark still draws. Click the prefix → the recipe is selected (the
  schematic on the right changes to it). `/tc disable` with the window open (the stand-down), then
  hover the prefix → the client's own skill-up tooltip is back; `/tc enable` → ours again. Result: passed (owner, 2026-12-13)
- **ROWS-19. Every name in its color without a hover** (2026-12-14 TC-39, the owner: Barbaric Harness,
  a green recipe, drew its name white until the pointer crossed it). Open Leatherworking (or any
  profession with green recipes) and keep the pointer off the list → within a moment of the list
  drawing, every recipe name is in its difficulty color (green names green, orange orange), the same
  color as its pip, with no hover needed. Scroll the list, switch the profession, and craft or loot a
  reagent so the list updates → the names stay in their colors. Hover a row → the client's hover color
  shows as before; move off → its color comes back. `/tc disable` → every name in the client's own
  color again. Result: passed (owner, 2026-12-14)
- **ROWS-20. Add to shopping list and Add to tracker on the row's right-click** (owner feedback round
  9, R9-TC1). Open a profession and right-click a recipe you know with a vendor mat you lack → the
  game's menu shows its own Set Favorite (or Unfavorite) first, then a divider, then **Add to shopping
  list** and **Add to tracker**, in the game's menu look. Click Add to shopping list → one chat line
  and the recipe's vendor mats on the list, which opens (SHOP-1, SHOP-11). Right-click it again, click
  Add to tracker → the tracker opens with the recipe at ×1 (TRACK-1). Set Favorite still works from
  the same menu. A left-click on the row still selects it and nothing else changes. `/tc probe` →
  `Recipe row menu: hooked, N menus seen` with N at least 2 (forever-probes P15). No Lua error, and
  `/console taintLog 1` then a craft logs no TradeCraft taint. Result: pass (owner, 2026-12-16: the menu, both clicks and `hooked, 2 menus seen`; the taint log was not reported)
- **ROWS-21. The row menu where it must not act** (R9-TC1). Right-click a recipe you have not learned
  → the game opens no menu (it offers one only on a learned recipe), or, if this client opens one,
  Add to shopping list and Add to tracker are gray and do nothing. Right-click a category header →
  no TradeCraft entries. Open a linked or guild profession and right-click a recipe → the game's
  menu alone, if any. `/tc disable`, right-click a known recipe → the game's Set Favorite alone;
  `/tc enable` → the two entries are back. Result: pass (owner-marked 2026-12-16)
- **ROWS-22. Beside EllesmereUI's profession restyle** (owner feedback round 9, R9-TC3, ruling B;
  since R9-TC4 the look while a profile has not answered the chooser, or until the reload after Use
  TradeCraft, CHOOSE-3). With EllesmereUI installed and its Professions card skinned, close the
  chooser with × and look at the rows → each recipe row
  shows EllesmereUI's recipe icon and, at its right, its difficulty dot and chance; TradeCraft draws
  **no profit** on the row, and its count box (`×N`, `a/b`) stands at the row's right just left of
  the dot, covering neither the game's skill-up mark on the row's left (it shows whole) nor
  EllesmereUI's icon nor its dot or chance. Point at a recipe → TradeCraft's row tooltip still lists
  `Auction profit` / `Vendor profit`. Look at a long name and at a recipe with a wide count (`×12`,
  `1/3`) → record any overlap with the name's end. `/tc probe` → `EllesmereUI profession restyle:
  on` (forever-probes P16). The SKILL UP panel under the recipe is EllesmereUI's. No Lua error.
  Result: pass (owner-marked 2026-12-16)
- **ROWS-23. Without EllesmereUI's restyle** (R9-TC3). Set EllesmereUI's Professions card to Blizz
  Default (it reloads), or disable EllesmereUI → the rows are TradeCraft's as before: the profit
  right-aligned at the row's right (ROWS-11) and the count box left of the name. `/tc probe` →
  `EllesmereUI profession restyle: off`. Result: pass (owner-marked 2026-12-16)
- **ROWS-24. The profit and the name colors, each on its own** (the 2026-12-30 settings review, D-4). With a
  profession open beside the settings, untick Recipe List > Recipe rows > Show profit per craft → the profits
  go from every row at once; the pips and the colored names stay. Tick it, untick Color names by difficulty →
  every name goes back to the game's own color, the hovered and the selected row too, and the pips keep their
  colored numbers. Scroll → the same on every row. Untick Show mats pips → both checkboxes dim and the rows
  are the game's own. **Fail:** a name left colored, or a row that brings either back when you scroll. Result:

## Profession window chooser

The owner's round 9 choice (R9-TC4): TradeCraft or EllesmereUI styles the recipe rows, per profile.
Each check starts with EllesmereUI installed, its Professions card skinned, and a profile that has
not answered (a fresh `TradeCraftDB`, or `profession.owner` at Ask on the Recipe List page).

- **CHOOSE-1. Asked at the first open, not at login.** Log in → no chooser (the skin picker may
  show, as INSTALL-3). Open a profession → the chooser opens over the window: title `TradeCraft`,
  the line on why it asks, two cards side by side, each with an `Elixirs` header and four sample
  rows, its three bullets and its button, and the footer line `Change it later: TradeCraft settings,
  Recipe list, "Profession window".` The TradeCraft card's rows wear its count boxes, difficulty
  colored names and profits in the current skin; the EllesmereUI card's rows show item icons,
  quality-colored names, a colored dot and a gray chance. Record the look. Result: pass (owner-marked 2026-12-16)
- **CHOOSE-2. × asks again next session, not on every open.** Close the chooser with × (or Escape)
  → it closes; any skin picker that was waiting shows now. Close and reopen the profession → no
  chooser. `/reload`, open a profession → it asks again. Result: pass (owner-marked 2026-12-16)
- **CHOOSE-3. Use TradeCraft.** Press **Use TradeCraft** → the chooser closes and a popup asks to
  reload (Reload / Later). Press **Later** → the rows stay as ROWS-22 (no profit, the count box at the
  right) for the session. `/tc probe` → `Profession window choice: tradecraft, rows aside,
  EllesmereUI available yes, Profession Tabs off`. `/reload` → EllesmereUI's recipe icons, chance,
  SKILL UP panel, profession tabs and side lists are gone; the rows are TradeCraft's (count box left
  of the name, difficulty colored name, profit at the right, as ROWS-23); `/tc probe` → `rows
  tradecraft`. Result: pass (owner, 2026-12-16: "working as expected"; screenshot after the reload shows TradeCraft's rows, no EllesmereUI icons, chance or SKILL UP panel; the Later step and the probe lines were not reported)
- **CHOOSE-4. Use EllesmereUI.** On a fresh profile press **Use EllesmereUI** → no reload popup; the
  rows are EllesmereUI's alone: no count box, no profit, the name in EllesmereUI's quality color with
  no flicker back to a difficulty color, no `×N` hint after the name. Point at a recipe → TradeCraft's
  row tooltip still shows (title with its count, Auction or Vendor profit, the reagents). The Have mats
  chip still dims rows; right-click a known recipe → Add to shopping list and Add to tracker still
  there; the reagent badges, the Recipe tree, the shopping list and the tracker work. `/tc probe` →
  `ellesmere, rows bare`. Result: pass (owner-marked 2026-12-16)
- **CHOOSE-5. Combat.** On an unanswered profile, open a profession in combat (a training dummy) →
  no chooser; leave combat → it opens. Result: pass (owner-marked 2026-12-16)
- **CHOOSE-6. The settings row.** TradeCraft settings → Recipe list → **Profession window**: Ask when
  the window opens / TradeCraft / EllesmereUI. Switch EllesmereUI → TradeCraft → the reload popup;
  TradeCraft → EllesmereUI → the reload popup again (Profession Tabs back on). Set EllesmereUI's
  Professions card to Blizz Default (it reloads) → the row is grayed and no chooser opens. Result: pass (owner-marked 2026-12-16)
- **CHOOSE-7. Per profile, written back.** Profile A at TradeCraft (reloaded), profile B at
  EllesmereUI. Switch to B → the reload popup; reload → EllesmereUI's restyle is back. Switch to A →
  the popup; reload → it is off again. Log in on a character whose profile is unanswered → asked at
  its first open. Result: pass (owner-marked 2026-12-16)
- **CHOOSE-8. Without EllesmereUI.** Disable EllesmereUI → no chooser ever, the Profession window row
  grayed, the rows TradeCraft's; `/tc probe` → `EllesmereUI available no`. Result: pass (owner-marked 2026-12-16)
- **CHOOSE-9. The chooser says its rows are samples** (the 2026-12-16 test-sim re-look's TS-1). Open a
  profession on an unanswered profile → under the chooser's title band an amber band reads
  `PREVIEW: the cards show sample recipes, not yours.`, full width, with the intro line, both cards and
  the footer below it and nothing covered. Right-click the band → no menu (it has no end mark; × closes
  the chooser). Under a second skin (pick it, `/reload`, set the Profession window row back to Ask)
  → the band takes that skin's test-strip color. Both cards' four rows read the client's
  item names and icons: Elixir of the Mongoose, Elixir of Giants, Elixir of Superior Defense, Elixir
  of Brute Force (no fallback potion icon on the EllesmereUI card). Result: pass (owner-marked 2026-12-17)
- **CHOOSE-10. Disabled, EllesmereUI's option is left alone** (TC-28). On a profile at TradeCraft
  (reloaded, Profession Tabs off), untick **Enabled** (or `/tc disable`). In EllesmereUI's options turn
  **Profession Tabs** on and reload, then `/reload` a second time → no TradeCraft reload popup at
  either login, and Profession Tabs is still on. Tick **Enabled** → TradeCraft's reload popup shows
  once, and Profession Tabs is off again. Result:

## Reagent badges

- **BADGES-1. Badge per kind.** With ForeverDB installed, open Blacksmithing (or any profession) and
  select a recipe → under each reagent's name a small tag reads teal `Gathered · <kind>` (Herb,
  Mining, Skinning, Fishing, Mob drop or Container), orchid `Vendor · <price>` or blue `Crafted`
  (round 5c: teal and orchid, never the Have column's green or gold, under every Ka0s skin); a
  reagent nothing places carries none. The tag stays inside the reagent's box and covers neither the
  icon nor the count; it overlaps the bottom of the name's box, so check a two-line and a three-line
  reagent name and record whether the text touches the tag. Hover a tag → its tooltip names the best source
  (a vendor and zone, a drop with its chance, a node, a skinned creature, a container, or the recipe
  that makes it). Change the recipe → the tags follow; change the allocation → they stay put
  and the buttons keep their place. Switch the skin → the tags recolor at once. Result:
- **BADGES-2. First-use load and combat** (reworded by the perf-loads run, PL-R-TradeCraft SCHED).
  `/reload` and open a profession within two seconds, before the idle load → selecting a recipe is no
  hitch; the tags show without vendor prices for a moment, then repaint with them. `/reload` again,
  start a fight within two seconds (before the idle load), open the profession and select a recipe →
  no hitch, `reagent badges: ...
  loadPending=true` in `/tc diagnostics`, and a tag's tooltip reads `Loading sources…`. End the fight
  → the load runs a moment after and the tags repaint. Hover tags before anything loaded it →
  nothing loads. Result: owner reported pass (2026-12-25)
- **BADGES-3. Beside Auctionator and ItemTree.** With Auctionator enabled, select a recipe → its To
  Craft / Profit lines sit under the reagents and the Recipe tree › and Add to shopping list buttons sit
  under them, overlapping nothing; with ItemTree enabled its View in ItemTree button is untouched.
  Without Auctionator the buttons sit right under the reagents. Record where each sits. Result: owner reported pass (2026-12-25)
- **BADGES-4. Buttons and taint.** Click Recipe tree › → the docked tree uncollapses on the recipe (the
  window with Dock off); Add to shopping list → one chat line and the recipe's vendor mats on the list. No
  Lua error, and `/tc debug on` shows no `[Badges]` error. Turn on taint logging (`/console taintLog 1`), change a reagent allocation
  (quality or optional reagent), then craft the recipe → the Create button works as before, no
  `ADDON_ACTION_BLOCKED`, and `Logs/taint.log` names no TradeCraft entry. Record `/tc probe`'s
  `secureexecuterange` line. Result: owner reported pass (2026-12-25)
- **BADGES-5. Disable.** `/tc disable` with a recipe selected → the tags and the two buttons go;
  select another recipe → nothing is drawn; `/tc enable` → they come back, and changing a reagent's
  quality allocation keeps the two buttons under the reagents (the `AllocationsModified` callback,
  unregistered by the disable, is registered again). Result: owner reported pass (2026-12-25)
- **BADGES-6. A herb sold in limited stock.** With ForeverDB installed, open Alchemy and select a
  recipe taking Peacebloom or Earthroot (Minor Healing Potion, Elixir of Lion's Strength) → the herb's
  tag reads teal `Gathered · Herb`, not `Vendor`, although a vendor sells it in limited stock.
  Select a recipe taking an unlimited vendor mat (Empty Vial, or Weak Flux in Blacksmithing) → that
  mat still reads orchid `Vendor · <price>`. Result: owner reported pass (2026-12-25)
- **BADGES-7. Prices in coins and a gathered mat's auction value (TC-5).** With ForeverDB installed
  and Auctionator enabled and scanned, open Cooking and select Herb Baked Egg → Mild Spices reads
  orchid `Vendor ·` and its price with the gold, silver and copper coin icons (as the To Craft and
  Profit lines draw them), not `10c`; Small Egg reads teal `Gathered · <kind> · <coins>`, its auction
  value. Pick a gathered mat Auctionator has never scanned (or disable Auctionator and `/reload`) →
  the tag reads `Gathered · <kind>` alone, with no placeholder. With a long kind (`Mob drop`) and a
  three-coin price, record whether the tag still fits inside the reagent's 180 px box and clears the
  name above it (BADGES-1's overlap check). Result: pass (owner-marked 2026-12-16)
- **BADGES-8. The AH mark** (owner feedback round 8, R8-TC1). With ForeverDB installed and
  Auctionator enabled and scanned, open Alchemy and select Elixir of Wisdom → Mageroyal and
  Briarthorn read teal `Gathered · Herb · AH <coins>`; Empty Vial still reads orchid `Vendor · <coins>`
  with no `AH`. A gathered mat Auctionator never scanned → `Gathered · Herb` alone. `/tc test` → each
  gathered tag reads `TEST · Gathered · <kind> · AH <coins>`, the vendor tag `TEST · Vendor · <coins>`.
  Record whether the longest tag (`Mob drop` with three coins) still fits the reagent's 180 px box.
  Result: pass (owner-marked 2026-12-16)
- **BADGES-9. A mat sold in stacks is an unlimited vendor** (PL-TC-146, LibKa0s#146, ForeverDB minor
  8). With ForeverDB installed, select a recipe taking a mat a vendor sells in stacks with no stock
  limit (an Engineering recipe's arrows or shot, or a Cooking recipe's Refreshing Spring Water) → its
  tag reads orchid `Vendor · <coins>`, not `Gathered · Mob drop`. In the Recipe tree that vendor shows
  no "N in stock" or "limited stock" line. A vendor that does carry a stock limit still shows "N in
  stock" (BADGES-6's limited herb). Result: owner reported pass (2026-12-25)
- **BADGES-10. Mining veins** (LibKa0s#144). With ForeverDB installed, open Blacksmithing or Engineering
  and look at the badges of ores, stones and gems → an ore from any vein reads as mined. Fish keep the
  badge they had. **Fail:** an ore badged as a drop, a fish badged as mined, or a Lua error. Result: pass (owner-marked 2026-12-29)
- **BADGES-11. Show source badges** (the 2026-12-30 settings review, D-5). With a recipe selected, untick
  Recipe List > Reagents > Show source badges → the Vendor, Gathered and Crafted lines leave every reagent at
  once; Recipe tree › and Add to shopping list stay under them and still work. Pick another recipe → still
  none. Tick it → they are back on the recipe you see. **Fail:** a badge left behind, or a button gone with
  them. Result:

## Panel

- **PANEL-1. Pages.** Open the panel → the landing page with the logo and the slash list, then
  General, Recipe List, Recipe Tree, Mats Bar, Tooltips, Shopping and Tracker, Profiles, in that order;
  General's tabs end Skin, Keybindings. Result: owner reported pass (2026-12-25)
- **PANEL-2. Minimap button row.** Untick Minimap button → the button goes; Reset all settings → it
  stays gone; tick it → it comes back. Result: owner reported pass (2026-12-25)
- **PANEL-3. Each feature page's tab** (LibKa0s#135 G-31-follow-up, options-ui-§13). Open each
  feature page → Recipe List's one tab reads Recipe list, Recipe Tree's reads Recipe tree (with Window,
  What it shows and Sources under it), Shopping and Tracker's reads Shopping and tracker (Shopping list,
  Tracker), and Mats Bar's and Tooltips' first tabs read General, each led by the page's switch. Every
  row is where it was. Result: pass (owner-marked 2026-12-16)
- **PANEL-4. General's Window tab** (FF-2, LibKa0s#98). Open General → its tabs read Master controls,
  Window, Skin, Keybindings. Window holds Fade windows and displays (ticked), Fade-in duration (s) and
  Fade-out duration (s) (both 0.2, a 0 to 1 slider in 0.05 steps), each with its tooltip. Untick the
  fade → both sliders gray out; tick it → they come back. Switch to another profile and back → each
  keeps its own values. Result: pass (owner-marked 2026-12-16)
- **PANEL-5. A first visit draws the top first** (IR-R-TradeCraft re-vendor, LibKa0s#160). Open the
  settings panel fresh after a `/reload` and click the Mats Bar page, then the Recipe Tree page → each
  draws its first screen at once and the rows below fill a moment later, with no hitch and no row out of
  place; scroll down → every row is there. Switch profiles with a page open → it redraws with the new
  values. Page titles and tab names read whole. Result: owner reported pass (2026-12-25)
- **PANEL-6. The settings pages' words** (the 2026-12-30 settings review, D-9 to D-14). The sidebar reads
  Recipe List, Recipe Tree, Mats Bar, Tooltips, Shopping and Tracker. Point at settings on every page → each
  tooltip says its default once, as the panel shows it (Default: on., Default: Dim., Default: 46 px., Default:
  the skin's color.), and a dimmed one says which switch wakes it. Point at each page's Defaults → Restore
  every ... setting on this profile to its default. No new label is cut: Open with the Professions window,
  Maximum items in one column, Use its own backdrop and border. Mats Bar > Layout: set Opens on to On click →
  Close delay (seconds) dims. Counts and names: untick Show category names → Category accents dims. General >
  Reset all settings → the question says configured or added; press No. **Fail:** two Default sentences in one
  tooltip, none, a wrong value, or a tooltip off the screen. Result:

## Profile

- **PROFILE-1. Switch.** On Profiles create a second profile with a different bar scale and switch
  between them → the bar follows each switch. Result: owner reported pass (2026-12-25)

## State

- **STATE-1. Disable and enable.** `/tc disable` → the window and the bar close, every verb but
  `enable`, `help` and the live ones answers the disabled line, the key binding answers it too;
  `/tc enable` → the bar comes back as configured. Result: owner reported pass (2026-12-25)

## Combat

- **COMBAT-1. Test mode ends.** `/tc test`, then start a fight → test mode ends and the window it
  opened closes, and the tracker's sample goes. `/tc test` in combat → refused with one line. Result: owner reported pass (2026-12-25)

## Test mode

- **TEST-1. The samples.** On a character with nothing tracked, `/tc test` → the bar shows thirteen
  categories (Herb 45 on Peacebloom, Cloth 1216, ...) under its strip; hover Herb → its flyout holds
  eight mats in rows of four, the last, Stranglekelp, at 0 and grayed (TS-4); Cloth's 1216 stays
  inside its button at the Mats Bar page's smallest *Icon size (px)* (TS-9); with *Slot border color* on
  *Item quality*, Enchant's flyout draws Lesser Magic Essence's edge in the uncommon color beside
  Strange Dust's (TS-10); move Cloth first on the Order tab, `/tc test` off and on → the sample bar
  leads with Cloth (TS-3), then move it back; the Recipe tree window opens on
  Bronze Tube ×3 (Bronze Bar 2/6 with Copper Bar and Tin Bar under it, Weak Flux 0/3 at 2c), its
  Footer reading To gather: 1 · To buy: 3 (6c) left and the version right; the
  tracker appears with a Bronze Tube ×3 band (Tin Ore 1 / 2, Weak Flux 0 / 3, Copper Ore's bar full in the done color) under an amber
  band on its top edge, and its close mark and `/tc track` leave it up and print nothing; with
  *Say when a tracked craft is ready* on, one toast reads "Test mode: sample data · Ready to craft:
  Bronze Tube ×3" and stays until closed (TS-7); point at
  Mild Spices in a bag → the tooltip's TradeCraft block reads "Test mode: sample data", then
  Vendor · 9c · 85 sellers · Nearest: Tharynn Bouden, Goldshire, then Used in 7 of your recipes;
  the bar's Spice slot shows the item tooltip with its need and hint lines and no block. Point at
  Copper Ore and Copper Bar (in a bag, or on an item link) → each block leads with the marker, then
  Gathered · Mining node · Mining 1 · Elwynn Forest · AH 1g 23s 45c (in coins; the 2026-12-16
  re-look's TS-3) in the gathered badge color, and Crafted · Made by Smelt Copper in the crafted
  badge color, each over a Used in line (TS-8).
  Click Tin Bar in the tree → its reagent card shows the header, the `Sources 1` and `Used in 1`
  tabs and Tin Bar's own sample lists (Smelt Tin under Crafted; Smelt Bronze under Used in) with no
  hint line. Unfold Copper Bar and click Copper Ore → `Sources 3` and `Used in 1` (a Kobold Tunneler
  under Drops, Copper Veins in Elwynn Forest and Dun Morogh under Gathering nodes; Smelt Copper under
  Used in). Click Copper Bar → Used in lists Smelt Bronze and Rough Copper Bomb, not learned. Click
  Weak Flux → its Sources tab reads No source recorded. Clicking or Shift-clicking a sample row does
  nothing (round 3 R3; the test-sim re-look's TS-1).
  `/tc test` again → the tracker hides, the toast goes, and the tooltip loses the sample lines and
  the marker.
  Result: pass (owner-marked 2026-12-17)
- **TEST-2. The shopping window** (the test-sim re-look's TS-5). With the shopping list closed and
  nothing on it, `/tc test` → the TradeCraft - Shopping List window opens where you last dropped it
  (the screen's center on a fresh install), under an amber band reading "Test mode: the shopping list
  shows a sample list, not yours.", on three rows: Weak Flux, 3, 6c, for Bronze Tube, ticked; Rune Thread, 24,
  12g 34s 56c in coin icons, for Runecloth Bag, ticked, its price whole in the Price column and clear of the
  24 (SHOP-19's width check; look at two skins); Coarse Thread, 4, grayed `not sold here` with no price and no
  tick. The Footer reads Total: 12g 34s 62c and the button `Buy 2 items`. At a vendor who sells Weak Flux it still opens there, not beside the vendor.
  Click Buy, Later, and a row's − + × → nothing is bought, the window stays and the rows are
  unchanged. Drag the window by its title → it moves. `/tc test` again → the window closes and
  `/tc shop` shows your own (empty) list. Open your own list first, then `/tc test` on and off → the
  sample replaces it under the band, and your list comes back with no band. (Reworded for the two new rows,
  the test-sim re-look's TS-1, docs/test-sim/2026-12-31/.) Result:
- **TEST-3. The waypoint arrow** (the test-sim re-look's TS-6; reworded for R8-TC3 by the 2026-12-16
  re-look's TS-4). With Recipe Tree > Recipe tree > Sources > Show waypoints with on TradeCraft's
  arrow (or on TomTom with TomTom disabled), `/tc test` → the waypoint arrow shows its sample (the arrow at a sample distance,
  labeled Waypoint) with one amber band on its edge (the arrow's own since LibKa0s v1.130.0) reading
  "Test mode: the waypoint arrow shows a sample target."; `/tc disable` → the arrow and its band go;
  `/tc enable`, `/tc test` → the band is back, still only one; drag it → it moves, unless its menu's lock is on; its right-click menu's Share in chat and Show on
  map are disabled, and Clear waypoint ends test mode (the bar's, tree's and tracker's samples go
  too). `/tc test` again, click a creature on a mat card's Sources tab (a real target), then `/tc test`
  → the sample covers it; `/tc test` off → the arrow points at the real target, with no band. Pick
  Chat only, or TomTom with TomTom enabled, then `/tc test` → no arrow and no band, even with an arrow
  already drawn earlier this session. Result: pass (owner-marked 2026-12-17)
- **TEST-4. Reset all settings ends test mode** (the test-sim re-look's TS-11). `/tc test`, then
  General > Reset all settings and confirm → the samples go, the Test mode box reads unticked, and the
  windows test mode opened close; the first-run skin picker then opens, its own preview showing the
  samples again, and closing it without applying leaves test mode off. Result: pass (owner-marked 2026-12-10)
- **TEST-5. Nothing in test mode names you** (LibKa0s#138, the v1.132.0 re-vendor). `/tc test`, then
  look over every surface it shows: the Recipe tree window and its Footer, a reagent card's Sources and
  Used in tabs, the mats bar and a flyout, the tracker, the shopping window, the *Ready to craft* toast,
  the waypoint arrow, and the TradeCraft block on Mild Spices', Copper Ore's and Copper Bar's tooltips
  → none of them shows your character's name or realm anywhere (a screenshot of test mode is safe to
  share). `/tc test` again. Result: pass (owner-marked 2026-12-16)
- **TEST-6. A folded window keeps its marker** (the 2026-12-14 test-sim re-look's TS-1; since FF-3
  the fold's own marker, LibKa0s WidgetsHeader 6). At a vendor, open the shopping list and fold it with
  its minimize mark, then `/tc test` → the folded list shows no amber band and its title bar reads
  `TEST` in amber at its left, then `TradeCraft - Shopping List`, the word whole (the title fitted
  left of the marks cuts the name, never `TEST`); expand it → the band is back under the title bar and
  the word is gone; fold it again and `/tc test` off → still folded, no word. Switch skin with the
  list folded in test mode → the word takes the new skin's test-strip color. Float the Recipe tree,
  fold it with its minimize mark, then `/tc test` → it stays folded with `TEST` before its title;
  `/tc test` off → still folded, no word. Fold the tracker with its minimize mark, then `/tc test` → the folded
  tracker keeps its amber band on its top edge and its title stays `TradeCraft - Tracker`, with no
  `TEST` (TS-3). `/tc test` off. Result: pass (owner-marked 2026-12-16)
- **TEST-7. The reagent badges in test mode** (the 2026-12-14 test-sim re-look's TS-2; reworded for
  R8-TC1's `AH` by the 2026-12-16 re-look's TS-6). With ForeverDB installed and Auctionator off (or
  never scanned), open Cooking, select Herb Baked Egg and `/tc test` → every reagent tag now leads with
  `TEST ·`: Small Egg reads teal `TEST · Gathered · <kind> · AH` and 1g 23s 45c in the gold, silver and
  copper coin icons; Mild Spices reads orchid `TEST · Vendor ·` and 2s 50c in coins, with no `AH` (a
  vendor tag never carries it); a crafted reagent (select a recipe taking a bar) reads blue
  `TEST · Crafted`. Pick a recipe with a `Mob drop` reagent → `TEST · Gathered · Mob drop · AH` and the
  three coins: record whether the tag stays inside the reagent's 180 px box and clears the name
  above it (BADGES-7's width check, about 30 px wider with the tag). Hover a tag → its tooltip still
  names the real source. `/tc test` off → the tags go back to their live text at once, with no
  `TEST`. Result: pass (owner-marked 2026-12-17)
- **TEST-8. Round 8's surfaces in test mode** (the 2026-12-16 test-sim re-look's TS-2). `/tc test` →
  in the Recipe tree click Weak Flux → its reagent card's header reads `Vendor · 2c` in coins, in the
  vendor color, matching its row's `2c` and the Footer's `To buy: 3 (6c)`, never `2s 50c`. Click
  Copper Ore → its header reads `Gathered · Mining · AH 1g 23s 45c` in coins (unchanged). Point at
  Copper Ore in a bag → the TradeCraft block's second line ends `· AH 1g 23s 45c` in the same coins,
  with Auctionator off or never scanned too (TS-3); the line wraps whole, nothing cut. `/tc test` off.
  Result: pass (owner-marked 2026-12-17)
- **TEST-9. The account-wide mats bar in test mode** (the account-wide mats bar, MA-07; 2026-12-24 design). With Count the whole account on
  and no Loot History or Syndicator, `/tc test` → the sample bar shows account totals, in the count's color, stacked
  under the bags counts as `/N` (Linen Cloth's `1208` over `/1350`, the Cloth button's too), and Herb's flyout lists Wild
  Steelbloom (bank only) and Kingsblood (alt only) with darker icons and white `0`s (not gray) after the bag mats, Wild
  Steelbloom first, then the grayed Stranglekelp last. Untick Count the whole account → the sample is
  the bags-only one: no totals, the two away mats gone. `/tc test` off. Result: pass (owner, WoW Forever, 2026-12-24).
- **TEST-10. The sample bar follows the Locations list** (the test-sim re-look's TS-1, docs/test-sim/2026-12-26/). With
  Count the whole account on, `/tc test`, then the Mats Bar page → Items → *Locations*: untick *Alts' bags* → Kingsblood
  leaves Herb's flyout and the Herb button's total drops by 3. Tick it again and drag *Alts' bags* above *Bank* →
  Kingsblood moves before Wild Steelbloom in Herb's flyout. Put the order back and untick *Bank* → Wild Steelbloom leaves
  and Peacebloom reads `14` over `/14`. Tick *Bank* again; the sample is back as TEST-9 shows it. `/tc test` off. No Lua
  error. Result: ruled passed (owner, 2026-12-26)
- **TEST-11. The header and Taught by in test mode** (TradeCraft#7, TradeCraft#8). `/tc test` → the sample bar has the header, and
  its switch flips the sample between bags and account counts, with no Loot History or Syndicator too. The sample recipe
  card reads `Not learned` and has a `Taught by` row, Lilliam Sparkspindle, Stormwind City, `+2 more`; its tooltip lists three trainers,
  and a click sets no waypoint. Put the switch back as it was (it is your own setting). `/tc test` off. Result: pass (owner-marked 2026-12-30)
- **TEST-12. The sample recipe is not learned everywhere** (the test-sim re-look's TS-1, docs/test-sim/2026-12-30/). `/tc test` →
  in the Recipe tree click Bronze Bar, then its `Used in` tab → Bronze Tube reads `Not learned` with `-` under Can, as the
  Bronze Tube card itself reads `Not learned`. Click Weak Flux → the same. Point at the row → its tooltip says Not learned and
  gives no number you can make. Click Copper Ore → Smelt Copper still reads `Known`. `/tc test` off. **Fail:** Bronze
  Tube reads `Known` anywhere, or a Lua error. Result:
- **TEST-13. The toast is placed in test mode** (the 2026-12-30 settings review, D-3). `/tc test` with Say
  when a tracked craft is ready on → drag the sample toast to a corner → it follows the pointer, opens nothing
  when you let go and stays there. End test mode and make a tracked recipe ready → the live toast shows in
  that corner. `/reload` → still there. General > Reset position → it does not move; Defaults on the Shopping
  and Tracker page → back under the top of the screen. **Fail:** a toast that will not drag, one that jumps
  when it next shows, or a click fired by the drop. Result:

## Diagnostics

- **DIAG-1. Report.** `/tc debug on`, `/tc diagnostics`, `/tc debug` → the console's title reads
  `TradeCraft - Debug` (no "Ka0s", no second "Debug"); the report sits after the trace, its markers
  naming `Ka0s TradeCraft`, with the identity, settings, state, data, caches, integrations, coexisting, skin and rejected
  sections; the data line names the recipe table's build and count, the coexisting line marks TomTom,
  Auctionator and the ForeverDB addons true where they are installed, and ForeverDB is not loaded by
  it. Result:
- **DIAG-2. Perf workflow.** `/tc perf` → the workflow text; the perf panel's title reads
  `TradeCraft - Perf` (no "Ka0s", no "Perf Run"); a short capture with the bar and window open names
  the `tree` and `bar` buckets. Result:
- **DIAG-3. Verbs during a capture** (LibKa0s-Slash-1.0 24, LibKa0s v1.129.0). Start a capture from
  `/tc perf`'s panel (Start perf run), then `/tc unlock`, `/tc lock`, `/tc shop` and `/tc probe` → each prints one line, `Not available during a
  performance capture.`, and nothing moves, opens or unlocks; `/tc perf` and `/tc help` still answer.
  Finish perf run, then `/tc unlock` works again. Result:
- **DIAG-4. A capture names its client** (LibKa0s-Perf-1.0 19, the v1.132.0 re-vendor). Run a short
  capture from `/tc perf`'s panel and finish it → the report leads with a `client:` line reading WoW
  Forever and the interface number (16001), and its `who:` line names your full name with your
  surname and the realm's ruleset in brackets (for example `who: Name Surname (PvP), level 48 ...`),
  not `Name-` with an empty realm. Result: pass (owner-marked 2026-12-16)
- **DIAG-5. The console folds** (LibKa0s v1.133.0's DebugLogWindow 6, LK-139, the RV133-TC re-vendor).
  `/tc debug` → the console's title bar reads Copy, Clear, a minimize mark, the gear and the close,
  the minimize mark drawn (not a bare dash glyph). Click it → the console folds to its title bar,
  which stays where it was; the log, the scrollbar, the footer and the resize grip are gone. Click
  again → it is back at the height it had. Close and reopen it in the same session → still folded;
  `/reload` → it opens expanded. No Lua error. Result: pass (owner-marked 2026-12-16)
- **DIAG-6. The diagnostics report in the console** (IR-R-TradeCraft, LibKa0s#154; shorter since
  docs/debug-coverage/2026-12-30/ DC-22). `/tc diagnostics` → the console opens with the whole report,
  some 60 lines, and chat says once how many were written, with no hitch. A report past 100 lines (long
  shopping and tracked lists) shows its head at once, chat adds `<m> to come`, and the rest fills over
  the next few frames. Result:
- **DIAG-7. A failed ForeverDB_Full load** (IR-R-TradeCraft, LibKa0s#155). With Load the full ForeverDB
  on When the Recipe tree first opens, disable ForeverDB (leave ForeverDB_Full enabled) or otherwise
  stop Full from loading, `/reload` and open the Recipe tree → no Lua error, and `/tc diagnostics` reads
  `full=failed` and the line `ForeverDB_Full failed to load this session (<reason>); the Recipe tree
  will not ask again`. Reopen the tree → it does not try again. Turn the addon off on General within two
  seconds of a `/reload` → no ForeverDB load lands afterwards (`/tc diagnostics` after turning it on
  again shows the load only then). Result: owner reported pass (2026-12-25)
- **DIAG-8. The Professions window's trace** (docs/debug-coverage/2026-12-30/, DC-3 to DC-7, DC-14).
  `/tc debug on`, open Professions, pick a recipe → `[Tree] opened with Professions (docked)`, one
  `[List] <n> rows: ...` line whose counts match the marks you see, one `[Badges] recipe <id>: ...` line
  whose tags match, and one `[Tree] recipe <id> x1: ...` line. Close the tree, close Professions and open
  it again → `[Tree] stays closed: closed by the player`. Turn Have mats on and loot or craft for a
  while → its count is written on a change alone. Open a linked profession and press Have mats →
  `[List] Have mats refused: a linked or guild view`. Result:
- **DIAG-9. The shopping list's trace** (DC-8 to DC-11). With logging on, add a recipe to the list →
  one `[Shop] add recipe <id> x<n>: ...` line naming each mat. Visit a vendor that sells one of them,
  then one that sells none → `[Shop] vendor: ...` says so each time, once. Buy → `[Shop] buy: ...` with
  the rows and the copper, then `[Shop] bags cover <id>: off the list`. Result:
- **DIAG-10. The tracker's and the mats bar's trace** (DC-12, DC-13). With logging on, track a recipe
  and gather its mats → `[Track] added ...`, then `[Track] <id> x<n> is craftable: message shown` as the
  message appears. Set the mats bar's Show the bar to Out of combat only and fight → `[Bar] hidden: in
  combat`, then `[Bar] shown: ...`; loot without a new kind of mat → no `[Bar]` line. Result:
- **DIAG-11. The report's lists** (DC-20, DC-22). With something on the shopping list and a tracked
  recipe, `/tc diagnostics` → `shopping:`, `tracked:` and `known:` lines with the right ids and counts,
  `rows drawn by ...`, and one `probe:` line; `/tc probe` still lists every function. Result:

## Degraded

- **DEGRADED-1. Library absent.** Rename `libs/LibKa0s/LibKa0s.xml` and `/reload` → one line says the
  library is missing; `/tc help` and `/tc toggle` still answer; no Lua error. Put the file back.
  Result: owner reported pass (2026-12-25)

## Non-English client

- **LOC-1. deDE / frFR client.** What a translation could break: the probe's fact names are API
  names, not text; the mat categories are looked up by their English key through `NS.L`. On a deDE
  or frFR client run TREE-1, BAR-2, PROBE-1 and DIAG-1 → no stray `%s` or `%d` and no error. Then
  TEST-1's tooltip: the block's three lines (the marker, the vendor line, Used in 7 of your recipes)
  show with no stray `%s` or `%d`, their words from the locale table; the vendor (Tharynn Bouden) and
  Goldshire stay English, by design (no client name read for an NPC by name, and Goldshire is a
  subzone with no uiMapID). And TEST-1's reagent cards: Copper Ore's zones (Elwynn Forest, Dun Morogh,
  uiMapIDs 1429 and 1426) and Tin Ore's (Redridge Mountains, 1433) read in the client's language; an
  English name there means the map id did not resolve on WoW Forever (the test-sim re-look's TS-2,
  TS-13).
  Result: pass (owner-marked 2026-12-10)

## Item tooltip

- **TOOLTIP-1. Lines** (the window redo's spec 6). Point at a mat you hold in the bags (Copper Ore)
  after opening the Recipe tree once → under the item's own lines, two lines at most: the source and
  best spot in its kind's color ("Gathered · Mining node · Mining 1 · Dun Morogh", or "Vendor ·
  <price> · N sellers · Nearest: <npc>, <zone>"), then "Used in N of your recipes". No "TradeCraft"
  line, no "Hold Shift" line, no recipe names, no held line. A mat no known recipe uses shows the
  first line alone. Point at a non-mat (a weapon) → no block. Point at the same mat on a mats-bar
  slot or a Recipe tree row → no block there (BAR-16, TREE-22). Result: owner reported pass (2026-12-25)
- **TOOLTIP-2. Shift.** Hold Shift over the same mat → the badge, then every source listed under it
  (vendors cheapest and nearest first, then drops and nodes by chance, "+N more" past twelve). Turn
  Shift detail off on the page → Shift changes nothing. Result: owner reported pass (2026-12-25)
- **TOOLTIP-3. Before ForeverDB and in combat** (reworded by the perf-loads run: ForeverDB now loads
  idle about five seconds after the loading screen). Right after `/reload`, within two seconds and
  without opening the tree or a recipe, point at a mat → "Sources: open the Recipe tree" and no hitch
  (`/tc diag` shows ForeverDB unloaded); ten seconds later it shows it loaded, with nothing opened.
  In combat → only "Crafted" (if crafted) and used-in; no error. Result: owner reported pass (2026-12-25)
- **TOOLTIP-4. Beside other addons and disable.** With Auctionator or another tooltip addon on,
  point at a mat in bags, the AH and a chat link → one TradeCraft block each time, never doubled,
  no error. Turn the tooltip off on the page, or `/tc disable` → no block. Result: owner reported pass (2026-12-25)
- **TOOLTIP-5. A gathered item's AH price** (owner feedback round 8, R8-TC1). With Auctionator
  enabled and scanned, point at Mageroyal in the bags after opening the Recipe tree once → the teal
  Gathered line ends in ` · AH <coins>`; a vendor good (Empty Vial) carries no AH part. Disable
  Auctionator and `/reload` → the Gathered line has no AH part and no placeholder. Result: pass (owner-marked 2026-12-16)
- **TOOLTIP-6. The block's line roles** (IR-R-TradeCraft, LibKa0s#142's TooltipBlock line roles).
  Point at a vendor reagent and at a gathered one → the badge line keeps its kind's color and the Used
  in line its own. Hold Shift on an item with many sources → each source line is indented under the
  badge in the row color, and `+N more` and `Sources: open the Recipe tree` read muted. Switch skins →
  the muted and row colors follow the skin; the badge colors do not change. `/tc test` and point at a
  sample → its mark line reads muted. Result: owner reported pass (2026-12-25)
- **TOOLTIP-7. Chances in one wording** (LibKa0s#144). Hold Shift over a mat with a rare drop → a small
  chance reads as a number such as 0.03%, not <0.1%, and none reads 0%. **Fail:** 0%, 5.0%, or a Lua
  error. Result: pass (owner-marked 2026-12-29)
- **TOOLTIP-8. Each line on its own switch** (the 2026-12-30 settings review, D-6). Hover a mat in your bags
  with ForeverDB loaded → two TradeCraft lines. Untick Tooltips > Show where it comes from and hover it again
  → only "Used in ... of your recipes"; holding Shift adds nothing, and Hold Shift for detail is dim. Tick it,
  untick Show recipes that use it → only the source line, and Shift lists every source. Untick both → no
  TradeCraft line at all; other addons' lines stay. **Fail:** a line that stays until you hover another item,
  or an empty line left in the tooltip. Result:

## Shopping list

- **SHOP-1. Adding.** On a recipe needing a vendor mat you lack (a vial, a thread), click "Add to
  shopping list" in the recipe details, then "Add to shopping list" in the Recipe tree footer at ×3 → chat says
  "Shopping list: +n for <recipe>." each time; the counts add up; a recipe with no vendor mats says
  "Nothing to buy from a vendor". Before ForeverDB is loaded (within two seconds of a `/reload`) the
  add says "Loading ForeverDB: the shopping list adds it next." and the +n line follows a moment
  later; in combat before the load it says it waits until combat ends and lands after the fight; with
  ForeverDB loaded an add in combat lands at once (reworded by the perf-loads run, PL-R-TradeCraft
  SCHED). Result: owner reported pass (2026-12-25)
- **SHOP-2. The window.** Visit a vendor selling a listed mat → "TradeCraft - Shopping List" opens
  beside the merchant window: one ticked row per sold item (the item and the recipes it is for, its
  Need and its Price), the rest grayed "not sold here", Later and "Buy N items" in the action bar above
  the footer, and the total on the footer's status line: muted text under a one-pixel rule, no filled
  band, no row or button under the rule, in every skin. Untick a row → the total and the button follow. Result: owner reported pass (2026-12-25)
- **SHOP-3. Buy.** Click Buy → each ticked row is bought once (gold drops by the total, bags gain the
  items), the bought rows leave the list once the bags show them, a limited-stock row buys only what
  the vendor has and stays listed for the rest. Buy is off for a moment after the click. No taint or
  blocked-action message. In combat Buy says it waits. With bags full, the vendor refuses and the
  rows stay listed. Result: owner reported pass (2026-12-25)
- **SHOP-4. Auto-open.** Visit a vendor selling nothing on the list → the window stays closed; turn
  Auto-open off and visit the vendor from SHOP-2 → closed; `/tc shop` opens it. Closing the merchant
  closes it; Later closes it. Result: owner reported pass (2026-12-25)
- **SHOP-5. Uncached items and skins.** On a fresh login the first rows may read "Loading item <id>" →
  they turn into names a moment later. Switch skins → the window follows. Result: owner reported pass (2026-12-25)
- **SHOP-6. A shared held stack.** Hold 3 of a vendor mat, add a recipe needing 3 (chat: the bags
  already hold them) and then one needing 1 more → the list asks for 1, not 0. At a vendor with a
  limited stock below what the list needs → the Need cell still reads the list's need, the row's
  tooltip adds "N in stock", and the Price cell and the total price only what is in stock. Result: owner reported pass (2026-12-25)
- **SHOP-7. Bundles and short gold.** At a vendor selling a mat in bundles (a stack count above 1, a
  limited one if you can find it), list fewer than a bundle and Buy → one whole bundle is bought, and
  the bags gain exactly the bundle (this confirms `BuyMerchantItem`'s quantity counts items on
  Forever; note what arrived in docs/forever-quirks.md). With less gold than the ticked total, Buy
  buys what the gold covers, one chat line says the rest stays listed, and nothing else leaves the
  list. Result: owner reported pass (2026-12-25)
- **SHOP-8. Strata.** With the shopping list open beside a merchant, open your bags and drag a bag
  over it → the shopping window stays on top (HIGH); open the Settings panel over it → clicking
  either brings it to the front. Result: owner reported pass (2026-12-25)
- **SHOP-9. The chrome.** With the shopping list open beside a merchant → the title band reads
  "TradeCraft - Shopping List" (no "Ka0s") with the settings and close marks (SHOP-16); the column
  header band reads Item / Need / Price over the cells (no label over the boxes); the rows stripe
  every other row and wash on hover (the box's hover too); each row's tooltip opens beside the
  window and never over the merchant window, and names the item, its need, its price each and in all
  (or "not sold here") and the recipes it is for (eight at most, then "+N more"). Hover a row and
  press Escape, then reopen with `/tc shop` → no row is washed and no tooltip shows until you hover
  one. A row priced at 10g or more reads in full (gold, silver and copper, no "…"). Switch skins with
  the window open → the last row still clears the action bar. Check two skins. Result: owner reported pass (2026-12-25)
- **SHOP-10. The Footer and the action bar.** The footer's left line is the total of the ticked rows
  (untick one: it follows) and its right line `v<version>`; above its rule the action bar reads "Buy
  missing mats" on the left, then Later and "Buy N items" on the right, none of them over the rule or
  cut off. Result: owner reported pass (2026-12-25)
- **SHOP-11. Dragging, and the buttons open it** (round 5). Away from a vendor click `Add to
  shopping list` under the reagents → the mats are added and the list opens. Drag it by its title bar (no
  lock stops it, Recipe tree locked or not) and close it; open it with `/tc shop` → it opens where it
  was dropped; `/reload` → still there. Drag it partly off the screen → it stays on screen. Visit a
  vendor selling something on it → it opens beside the vendor's window, not at the dropped spot. The
  Recipe tree's `Add to shopping list` and a row menu's Add to shopping list open it too. Close it; with the
  vendor mats already in your bags click `Add to shopping list` → a chat line says your bags hold them and
  the list stays closed. Click it in combat → it says it waits; when the fight ends the mats are added
  and the list opens. Result: owner reported pass (2026-12-25)
- **SHOP-12. The row controls** (round 5). Point at a row → `−`, `+` and `×` appear left of Need,
  each with a tooltip (Need one fewer, Need one more, Remove); move off the row → they go. Click `+`
  → Need goes up by one; `−` → down by one; `−` until what the bags already hold → the row leaves
  the list; `×` → the row goes at once. Result: owner reported pass (2026-12-25)
- **SHOP-13. The controls' size** (round 5b). Point at a shopping row and at a tracker band → `−`,
  `+` and `×` are small (about the height of the row's text), the same width each, evenly spaced,
  none heavier than the others; each is still easy to click. Result: owner reported pass (2026-12-25)
- **SHOP-14. What the bank holds is not left to buy** (issues #1 and #3). With Ka0s Loot History, add a
  recipe whose vendor mat the bank partly holds → its row asks for the rest only; one the bank or an
  alt covers whole does not appear. Result: pass (owner, WoW Forever, 2026-12-07).
- **SHOP-15. The bank and alts hide an entry; only the bags remove it** (2026-12-07 review C01).
  With Ka0s Loot History and Count the bank and alts on, add a recipe needing 6 of a vendor mat with
  2 in the bags and 3 in the bank → its row asks for 1. Withdraw the 3 from the bank → the row may
  vanish for a moment but comes back asking for 1 as soon as Loot History sees the withdraw; it is
  never gone for good. Buy 1 → the row leaves. Add it again with the bank covering the rest, then
  turn Count the bank and alts off → the row shows the bags' shortfall; on again → it hides; off →
  it is back. No Lua error.
  Result: pass (owner, WoW Forever, 2026-12-07).
- **SHOP-16. The settings mark** (2026-12-07 review C06). Open the shopping list beside a merchant
  and again away from one with `/tc shop` → its title band shows the gear left of the close, both the
  same size, and the title "TradeCraft - Shopping List" reads in full, not cut off and clear of both
  marks; check two skins. Hover the gear → its tooltip says it opens the settings panel. Click it →
  the settings panel opens on the Shopping and Tracker page, in front of the shopping list (click
  either to bring it forward, as SHOP-8). No Lua error. Result: pass (owner, WoW Forever, 2026-12-07).
- **SHOP-17. Minimize** (MIN-TC, the M6 minimize rollout). Open the shopping list beside a merchant →
  its title band shows a minimize mark (a dash) left of the gear and the close, all the same size,
  and the title "TradeCraft - Shopping List" sits at the left, in full, clear of the three marks;
  check two skins. Click the mark → the list folds to its title band beside the merchant (the band
  does not move), the rows, Later and Buy and the total gone, and the mark turns to a plus ("Expand
  window"). Close the merchant, talk to it again → it opens folded. Add a mat from the tree while
  folded → it stays folded. `/tc shop` away from a vendor → folded at your last drop, its title band
  where the full window's top would be. Expand → the rows, the total and Buy are back. Fold it in
  combat → it folds. Switch to another profile → it expands; back → it folds. Away from a vendor,
  folded, drag its band low on the screen and `/reload`, then `/tc shop` → it opens folded with its
  band where you dropped it; expand → the band stays put (TC-M6REV; the same holds for a folded tracker
  and a folded floating Recipe tree). No Lua error. Result: pass (owner-marked 2026-12-16)
- **SHOP-18. Shift-click a row** (owner feedback 2026-12-18). With the auction house open, Shift-click a
  shopping list row (`/tc shop`) → the item's name in the AH search box and the search runs. Away
  from the AH with chat open → its link goes to chat. A plain click on the row (not the box) does
  nothing; the checkbox still ticks. Result: pass (owner-marked 2026-12-18)
- **SHOP-19. Prices in coins everywhere** (TS-6 of the 2026-12-14 test-sim re-look). With ForeverDB loaded, put a vendor
  mat on the shopping list → its Price, the row tooltip's Each and Price and the Footer's Total show the game's coin icons,
  not `60c`. Raise the crafts until a row passes 10 gold → its gold, silver and copper all fit in the Price column, and
  the item's name still reads beside them. Point at a vendor mat in a bag → the TradeCraft line reads `Vendor ·` and coins; hold Shift
  → so does each vendor's line. Open the Recipe tree on a recipe that needs that mat → the Footer's `To buy` amount is in
  coins. `/tc test` → the samples are in coins too. **Fail:** a price in letters, a cut price, or a blank box
  where an icon should be. Result:
- **SHOP-20. Shopping list scale** (the 2026-12-30 settings review, D-1). `/tc shop`, then drag Shopping and
  Tracker > Shopping list > Shopping list scale to 1.5 and to 0.6 → only the shopping list changes size, from
  where you last dropped it. Drop it elsewhere, close and open it → it is there. Open it beside a merchant at
  1.5 → it stands just right of the merchant's window and Buy works. **Fail:** a window that jumps when it
  opens, or rows cut at the bottom. Result:

## Tracker

- **TRACK-1. Add to tracker ×N.** In the Recipe tree footer set ×2 and click "Add to tracker ×2" → the tracker opens:
  a header band "<recipe>" with "×2" at its right, and one row per leaf mat: its name, then a bar
  with "have / need" centered in it. Track it again at ×3 → the count becomes 3, no second entry.
  Fold its band, untrack it and track it again → it comes back open. Result:
- **TRACK-2. Progress.** Loot or buy a missing mat → its bar fills further and its count moves; a
  covered mat's bar is full and turns the done color (green under Ka0s Default). Result:
- **TRACK-3. The toast.** Gather the last mat → one toast says the recipe is ready to craft and the
  band reads "<recipe> · ready"; moving items around does not toast again; dropping below and back
  toasts once more. Turn the toast off on the page → none. Result:
- **TRACK-4. Lock, drag and close.** Drag the title band → the list moves and keeps its place over
  `/reload`; lock it (the lock mark; its tooltip says what a click does, and changes at once while
  the pointer stays on the mark) → it no longer moves. The
  close mark puts it away until `/tc track`, the tracker mark or a new Track (TRACK-7). `/tc disable`
  hides it. Result:
- **TRACK-5. The Ka0s HUD look.** The tracker reads like the mockup's: a title band
  "TradeCraft - Tracker" with the lock, settings and close marks (settings opens Shopping and
  tracker); under every skin the title does not touch the lock mark, each recipe on a header band like Character Ledger's (dark fill, chevron, gold name,
  count at the right), each mat's bar a dark trough with a blue fill while short. Switch the skin
  (General → Skin) with the tracker up → the bands and bars repaint in the new skin with no
  `/reload`. Track a recipe in combat and loot a mat → the bars move in combat, with no error.
  Result:
- **TRACK-6. Folding bands.** Track two recipes → two bands, each with its mats under it. Click the
  first band → its mats fold away and its chevron points right; the second stays open. Click it
  again → it opens. Shift-, Ctrl- or Alt-click a band → nothing folds. Result:
- **TRACK-7. The remembered close** (round 5). Track a recipe, close the tracker with its close mark,
  `/reload` → it stays closed. Open it with the Recipe tree's tracker mark, `/reload` → it is back.
  Close it and log another character → that character's tracker keeps its own state. Result:
- **TRACK-8. The band controls** (round 5). Point at a band → `−`, `+` and `×` appear left of its
  count (One craft fewer, One more craft, Stop tracking); move off → they go. `+` → ×2 and the bars'
  needs double; `−` → ×1; `−` at ×1 → stays ×1; `×` → the recipe leaves the tracker. A click on a
  control never folds the band. Result:
- **TRACK-9. Over the Recipe tree** (round 5b). Drag the tracker over the docked tree → the tracker
  shows on top. Float the tree and drag it under the tracker → the tracker stays on top; close and
  open the tree → still on top. Note whether the tracker also covers the game's Settings window when
  they overlap (the accepted cost). Result:
- **TRACK-10. Minimize** (MIN-TC, the M6 minimize rollout, ruling D8). Track two recipes → the title
  band shows lock, a minimize mark (a dash), settings and close, all the same size, and the title
  "TradeCraft - Tracker" sits at the left, in full, clear of the four marks; check two skins. Click
  the mark → the tracker folds to its title band (the band does not move), every recipe band and
  bar gone, and the mark turns to a plus. Track a third recipe, or loot a mat → it stays folded.
  `/reload` → it comes back folded, its band where the full list's top would be. Expand → the bands
  and bars are back. Lock it, fold and expand it → the lock holds. No Lua error. Result: pass (owner-marked 2026-12-16)
- **TRACK-11. The Ready to craft card** (owner feedback 2026-12-18, the mockup's variant A). Gather the
  last mat of a tracked recipe → the toast is a card: the made item's icon in an edge of its quality
  color, "Ready to craft" over the item's name in its quality color with ×N, a line "<Profession>
  <skill> · <Orange|Yellow|Green|Gray> · <N>% skill-up" (gray reads "no skill-up"; the difficulty
  word in its band color), and a muted "Click to open in <Profession>". Nothing overlaps the close
  mark, nothing is cut off; check two skins. Note whether WoW Forever reads the profession's name
  (if not, the line starts at the difficulty and the hint says "Professions"). `/tc test` → the
  preview card's eyebrow leads with "Test mode: sample data"; on a character without Engineering too, its line
  reads "<Engineering 120 ·> Yellow · 70% skill-up" with Yellow in its band color (the sample's skill, the
  test-sim re-look's TS-2, 2026-12-26; the profession part shows only where WoW Forever reads its name). Result: ruled passed (owner, 2026-12-26)
- **TRACK-12. The card's click and hover.** Point at the card → the made item's game tooltip shows
  and the card does not fade while the pointer is on it. Left-click it with the Professions window
  closed → the window opens on that profession with the recipe selected, and the card closes. Do it
  again with another profession's window open → it switches to the right profession. In combat →
  one line "Show in Professions waits until combat ends.", the card stays and its hint reads "Opens
  when combat ends". Right click or ✕ → it closes, nothing opens. In test mode a left drag moves the
  preview and opens nothing. No Lua error. Result: pass (owner-marked 2026-12-18)
- **TRACK-13. Shift-click at the auction house.** Open the auction house and Shift-click a mat row
  on the tracker → its name is in the AH's search box and the search runs; nothing goes to chat.
  The same from a Recipe tree row and a mats bar slot. With Auctionator's Shopping tab on top →
  Auctionator searches it (no "Open the chat box" line). Close the AH, open chat and Shift-click a
  tracker mat row → its link goes to chat. A plain click on a mat row does nothing. Note which AH
  window WoW Forever shows (the modern search bar or the old Browse tab). Result: pass (owner-marked 2026-12-18)
- **TRACK-14. Tracker scale** (the 2026-12-30 settings review, D-1). Track a recipe, then drag Shopping and
  Tracker > Tracker > Tracker scale to 1.5 and to 0.6 → only the tracker changes size, from where you last
  dropped it. Drop it elsewhere and `/reload` → it is there, at the same size. Minimize it → its title band
  stays at the top edge. **Fail:** a list that jumps, or a title under its marks. Result:
- **TRACK-15. Tracker opacity** (the 2026-12-30 settings review, D-2). With a recipe tracked, drag Shopping
  and Tracker > Tracker > Tracker opacity to 40% → the whole tracker turns see-through at once and nothing
  else does. `/tc track` twice → it fades out and comes back at 40%. `/reload` → still 40%. Drag to the left
  end → it stops at 10%, still visible. **Fail:** a flash to full on the way in, or a tracker you cannot see.
  Result:
- **TRACK-16. Hide in combat** (the 2026-12-30 settings review, D-2). Tick Shopping and Tracker > Tracker >
  Hide in combat, close the settings and start a fight → the tracker fades out as the fight starts, and back
  in when it ends. Loot a tracked mat in a fight → it stays away. Close the tracker with its close mark, fight
  again → it does not come back after. Untick the box → it stays up in combat, as before. No blocked-action
  message. **Fail:** a tracker still up in the fight, or one that stays away after it. Result:
- **TRACK-17. Toast duration and place** (the 2026-12-30 settings review, D-3). Set Shopping and Tracker >
  Tracker > Toast duration (seconds) to 3 and make a tracked recipe ready → the toast goes after about 3
  seconds; at 20 it stays about 20, and holding the pointer over it still stops the countdown. Untick Say when
  a tracked craft is ready → the slider dims. Outside test mode drag the toast → it does not move. **Fail:** a
  toast that closes at 8 seconds whatever the slider says. Result:

## Waypoints

- **WAY-1. A source's arrow.** In the Recipe tree select a vendor mat and click a vendor line → the
  arrow appears and points at the nearest of its spots on this continent, its distance falling as you
  walk; arriving says "You have reached <npc>." Result:
- **WAY-2. Far and nowhere.** Click a source only on another continent → chat says it is not on this
  continent and the arrow shows no distance; click a container line → chat says no map position is
  recorded. `/tc disable` hides the arrow. Result:
- **WAY-3. Arrow off.** Untick Recipe Tree > Recipe tree > Sources > Show the waypoint arrow → the arrow
  shown hides; click a vendor line → no arrow, one chat line "<npc>: <zone> (x, y)" whose numbers
  match the map's cursor coordinates at that npc. Tick it again → a click draws the arrow. Result: pass (owner-marked 2026-12-10)
- **WAY-4. TomTom** (owner feedback round 8, R8-TC3). With TomTom installed and Show waypoints with
  on TomTom (the default), open the Recipe tree, select a vendor mat and click a vendor line → TomTom's
  arrow and its map pin point at the vendor's nearest spot, titled with the vendor's name, and no
  TradeCraft arrow shows; chat says `Waypoint set: <npc> (<zone>, x, y), shown by TomTom.`, whose
  numbers match the map's cursor coordinates there. Click a source only on another continent → TomTom
  takes it, with no "not on this continent" line. Result: pass (owner-marked 2026-12-16)
- **WAY-5. TradeCraft's arrow and the set line** (R8-TC3). Disable TomTom and `/reload` (Show
  waypoints with still on TomTom) → a vendor line's click draws TradeCraft's arrow and chat says
  `Waypoint set: <npc> (<zone>, x, y), shown by TradeCraft's arrow.` With TomTom enabled again, pick
  TradeCraft's arrow → a click draws our arrow, not TomTom's, and names TradeCraft's arrow. `/tc test`
  with TomTom loaded and the pick on TomTom → no sample arrow; on TradeCraft's arrow → the sample arrow
  under its strip (TEST-3). Result: pass (owner-marked 2026-12-16)
- **WAY-6. Show waypoints with, and the old setting** (R8-TC3). Recipe Tree > Recipe tree > Sources
  shows **Show waypoints with** (TomTom, TradeCraft's arrow, Chat only) where Show the waypoint arrow
  was; hover it → the tooltip says TomTom when installed, otherwise TradeCraft's arrow. Pick Chat only
  with our arrow up → the arrow hides; a click writes one line `<npc>: <zone> (x, y)` and draws
  nothing. On a profile that had Show the waypoint arrow unticked before the update, the pick reads
  Chat only after it; on one that had it ticked, TomTom. The page's Defaults tooltip names Show
  waypoints with. Result: pass (owner-marked 2026-12-16)
- **WAY-7. The shared provider list** (IR-R-TradeCraft, LibKa0s#141). Recipe Tree > Recipe tree >
  Sources > Show waypoints with lists Automatic, TomTom, TradeCraft's arrow and Chat only; a fresh
  profile reads Automatic, and its tooltip says what each does. With TomTom loaded, Automatic and TomTom
  put the waypoint in TomTom; without TomTom (disable it, `/reload`) both draw TradeCraft's arrow.
  Every set writes one chat line `Waypoint set: <title> (<zone>, x, y), shown by <provider>.`, Chat only
  included, which draws nothing. On a profile that read TomTom before the update the pick still reads
  TomTom; one that read TradeCraft's arrow or Chat only keeps it. Item Search's provider pick shows the
  same four words. Result: owner reported pass (2026-12-25)
- **WAY-8. The nearest of all its spawns** (LibKa0s#144). Click a merged vein's arrow while standing near
  one → the waypoint leads to the nearest vein of that name. **Fail:** a farther one, or none. Result: pass (owner-marked 2026-12-29)

## Fade

The window fade (FF-2, LibKa0s#98; Ka0sAddonsCommonTasks `docs/2026-12-15-FADE_AND_FOLDED_MARKER`).
Defaults unless a check says otherwise: General > Window's fade on, 0.2 s in and out.

- **FADE-1. The shopping list.** Talk to a vendor with something on the list → the window fades in
  beside the merchant; close it with its close mark → it fades out. Close it and, while it fades, run
  `/tc shop` → it comes back from where it was, never blinking out. Escape closes it at once. Result: pass (owner-marked 2026-12-16)
- **FADE-2. The tracker.** Track a recipe → the tracker fades in. `/tc track` → it fades out;
  `/tc track` twice quickly → the second press brings it back mid-fade. Untrack the last recipe → it
  fades out. Result: pass (owner-marked 2026-12-16)
- **FADE-3. The Recipe tree.** Floating: `/tc toggle` → the tree fades in; again → it fades out;
  twice quickly → it comes back mid-fade. Close it with its close mark and open the Professions window
  again → it stays closed (the close is remembered). Docked: open the Professions window → the tree
  fades in beside it; close the Professions window → the tree goes with it. Close the docked tree's
  close mark and close the Professions window before the fade ends → next time the tree stays closed.
  No Lua error. Result: pass (owner-marked 2026-12-16)
- **FADE-4. The mats bar.** With mats in the bags, set Master controls' Opacity to 60% and unlock →
  the bar fades in to 60%, not to full; lock it with nothing to show → it fades out. With Faded opacity
  (%) below 100 on the Mats Bar page, point at the bar and away → its hover fade still works after a
  fade-in. Enter combat with Visibility *Out of combat* → it fades out. Result: pass (owner-marked 2026-12-16)
- **FADE-5. 0 s and the switch off.** Set Fade-in duration to 0 → every window above shows at once
  and still fades out; Fade-out to 0 → hides at once. Untick Fade windows and displays → every window
  and the bar show and hide at once. Result: pass (owner-marked 2026-12-16)
- **FADE-6. The library's windows.** `/tc debug` → the debug console fades in and out with the tab's
  durations; with the fade off it shows and hides at once. Result: pass (owner-marked 2026-12-16)
- **FADE-7. Test mode fades** (the 2026-12-16 test-sim re-look's TS-5). With the shopping list, the
  tracker and the Recipe tree closed, `/tc test` → the shopping window, the tracker, the mats bar and
  the Recipe tree each fade in, with their amber bands. `/tc test` off → the shopping window, the
  tracker and the mats bar fade out; the Recipe tree test mode opened goes at once, with no fade (its
  quiet hide), and opening the Professions window afterwards still opens the tree as before (the hide
  was not read as your close). No Lua error. Result: pass (owner-marked 2026-12-17)
- **FADE-8. Tool window scale (RV-TC, LibKa0s#167).** General → Window has a fourth row, **Tool window
  scale**, 0.5 to 2, at 1. Set it to 1.5 with the debug console open (`/tc debug`) → the console grows
  around its own center. Open the copy window (the console's **Copy**), the perf panel (`/tc perf`) and
  the skin picker (`/tc skin`) → all are larger, and each opens where it did before. The mats bar, the
  Recipe tree, the shopping list and the tracker do not change size. Fold the console → its title bar
  stays put. Set the row back to 1 → every open one returns to its size. **Fail:** a window that jumps
  or opens somewhere else, or a Lua error. Result: pass (owner-marked 2026-12-29)
- **FADE-9. A composed row's tooltip says its default (RV-TC, LibKa0s#168).** Hover General → Window →
  Fade-in duration and Tool window scale, and one row of the mats bar's Font block → each tooltip gives
  the default once ("Default: 0.2 seconds." and "Default: 1." on the first two), before any "Needs ..."
  line. **Fail:** no default, the default twice, or a Lua error. Result: pass (owner-marked 2026-12-29)
- **FADE-10. Tool window scale names this addon's windows (R2-TC, LibKa0s#179).** Hover General → Window →
  **Tool window scale** → "Scales this addon's debug console, copy, performance and skin picker windows.
  Separate from Master scale.", then "Default: 1." Open each: `/tc debug`, the console's **Copy**, `/tc perf`
  and `/tc skin`. **Fail:** an export, simulator or icon window named, one of the four missing, or a Lua
  error. Result:
- **FADE-11. The TradeCraft or EllesmereUI chooser fades (TC-30).** With EllesmereUI installed and
  Recipe list → **Profession window** at Ask, open a profession → the chooser fades in. Press a card's
  button → the choice is stored at once and the chooser fades out. Set the row back to Ask, `/reload`,
  open a profession and close the chooser with its close mark → it fades out. With **Fade windows and
  displays** off it appears and goes at once. Result:

## Perf and loads

The perf-loads run (Ka0sAddonsCommonTasks `docs/2026-12-19-PERF_LOADS_WINDOWS/`, PL-R-TradeCraft,
2026-12-20). The owner's budgets: a window's first open within 50 ms, a transition and any later frame
within 16 ms. ForeverDB loads idle after the loading screen, once a session, shared with every addon.

- **PERF-1. The idle load and its diagnostics line.** `/reload` and open nothing. Wait ten seconds,
  then `/tc diagnostics` → `foreverDB: present=true loaded=true` and a `ForeverDB load:` line reading
  `moment=idle (<n> hosts); base <ms> ms +<MB> MB (idle)` (ForeverDB_Full: `not loaded`). Note the
  ms and MB. There is no hitch when the loading screen ends; the one load hitch lands about five
  seconds later. Result: owner reported pass (2026-12-25)
- **PERF-2. A first open before the idle load.** `/reload` and open a profession within two seconds →
  the Professions window and the docked Recipe tree open with no hitch of their own. Reagents with no
  source read `Loading sources…` for a moment, then the tree and the badges repaint with sources. Then
  ForeverDB_Full loads on a later frame (with Load the full ForeverDB on When the Recipe tree first
  opens). `/tc diagnostics` shows `base ... (use)` and `Full ... (use)`. Result: owner reported pass (2026-12-25)
- **PERF-3. Combat.** `/reload`, start a fight within two seconds and open the Recipe tree on a recipe
  → no load in combat, and `Loading sources…` shows. End the fight → the base loads a moment after
  (not in the fight's last frame), and the tree repaints. No Lua error. Result: owner reported pass (2026-12-25)
- **PERF-4. The shopping list's queued add.** `/reload`, and within two seconds click Add to shopping
  list on a recipe needing a vendor mat → chat says "Loading ForeverDB: the shopping list adds it
  next.", then "Shopping list: +n for <recipe>." a moment later, and the list opens. Result: owner reported pass (2026-12-25)
- **PERF-5. The TIMING lines.** `/tc debug on`, then open the Recipe tree (`/tc toggle` on a recipe),
  visit a vendor with something on the shopping list, and track a recipe → the debug console shows
  `Recipe tree open (first): <ms> ms (…) heap <+MB> MB`, `Shopping list open (first): …` and
  `Tracker open (first): …`. Note each ms; none should say `over the 50 ms budget`. Close and reopen
  the tree → `Recipe tree open:` without `(first)`. Loot a mat with the tracker up → no `Tracker open`
  line. `/tc diagnostics` → its timing section lists each label with its count, first, last and
  largest ms. Result: owner reported pass (2026-12-25)
- **PERF-6. The tracker's in-place repaint.** Track five or more recipes that share mats. Loot, move
  and bank mats → each bar and its `have / need` follow the bags; the bands keep their order and
  place; a band fold and unfold, Track, the − + × controls and untracking the last recipe all still
  lay the list right. With logging on, no `long frame:` line appears while looting. Result: owner reported pass (2026-12-25)
- **PERF-7. The recipe index's idle warm.** `/reload`, wait ten seconds, start a fight and point at a
  mat used by a recipe → the tooltip's used-in line shows (the index was warmed idle). `/reload`,
  start a fight within two seconds and point at it → no used-in line yet, and no error (the combat
  fallback). Result: owner reported pass (2026-12-25)
- **PERF-8. The long-frame watch.** With `/tc debug on`, play normally for a few minutes: open and
  close the Professions window, the tree, the shopping list and the tracker. Any `long frame: <ms>
  ms (last work: …)` line names a frame over 100 ms. Note each one and the work it names; a line whose
  last work is TradeCraft's open is a finding. Result: owner reported pass (2026-12-25)
- **PERF-9. The recipe index builds in steps** (IR-R-TradeCraft, LibKa0s#158). `/tc debug on`,
  `/reload`, open nothing and wait ten seconds → no `long frame:` line names the recipe index, and the
  idle warm leaves no hitch. Point at a mat used by a known recipe → its Used in line shows. `/reload`
  and point at it within a second → no Used in line yet and no error; a few seconds later it shows. Start
  a fight right after a `/reload` → the build pauses in the fight and finishes after it. Result: owner reported pass (2026-12-25)
- **PERF-10. The load-time indexing notice** (LN-AD-TradeCraft, LibKa0s v1.140.1). `/reload` with
  Settings → General → Master controls → Announce load-time indexing in chat on → one
  `Indexing done: ...` line with times in chat and no `Indexing: ...` start line, under the TradeCraft
  prefix (or none if Item Search announced the shared work first; then switch the Item Search setting
  off and `/reload`: TradeCraft announces it). Switch the setting off and `/reload` → no lines.
  Result: owner reported pass (2026-12-25)

## Pending sign-off

Each row records why its checks were owed when they were added, or last changed. A check's own `Result:`
line says whether it has passed since; 65 of the 268 checks had none on 2026-12-30.

| ID | Origin | Why it is owed |
|---|---|---|
| Every check above | v0.1.0 (the plan's M1 to M8) | no client run has been recorded yet; the owner runs the suite on WoW Forever before the merge |
| Every v0.2.0 check | v0.2.0 (the plan's M0 to M7) | no client run has been recorded yet; the owner runs them on WoW Forever before the merge |
| NAV-1..4, NAV-6 | v0.2.0 (the plan's M4) | a row's moves have only the headless suite behind them (MATS-1..5 and NAV-5 retired in round 3 R4 with the window they checked); NAV-6's `OpenRecipe` is unverified on WoW Forever |
| CARD-1..7 | v0.2.0 (the plan's M5) | the recipe card has only the headless suite behind it; the threshold fields, `skillLevel`, `GetItemSpell` and Auctionator's API are unverified on WoW Forever |
| CARD-2..8 | the window redo (R2) | the card's sections, the four-band bar, the coin icons (`C_CurrencyInfo.GetCoinTextureString`) and the gathered lines' node skills and zones have only the headless suite behind them |
| BAR-14..17, TREE-22 | v0.2.0 (the plan's M7) | the macro-bar look, the flyout's shape and the game item tooltip on the slots and the reagent rows have only the headless suite behind them; `GET_ITEM_INFO_RECEIVED` and `SetItemByID` on WoW Forever are unverified |
| TRACK-1..6 | the window redo (R4) | the tracker's title band and marks, its folding bands and its bars (trough, fill, done color, centered count) and their skin repaint have only the headless suite behind them |
| BAR-18..22 | the window redo (R5) | the Mats Bar page's General, Layout and Look tabs, grow and wrap, the flyout's settings, the color rows through a skin switch, the quality and category edges, the fade and the combat rows, and the orientation migration have only the headless suite behind them; `C_Item.GetItemQualityByID` and `GetItemQualityColor` on WoW Forever are unverified |
| BAR-23..26, BAR-16 | the window redo (R6) | Always show at 0 grayed, the one-line hint, the add boxes' name, id and link resolution, the overrides, the player's own categories on the bar and the Order tab, and the slot and category right-click menus (in combat too) have only the headless suite behind them; `SetDesaturated` on the slot icon and the ContextMenu's submenu at the pointer on WoW Forever are unverified |
| TOOLTIP-1..3, BAR-16, TREE-22 | the window redo (R3) | the two-line block elsewhere and no block on the slots and the tree rows (the owner check in the post call) have only the headless suite behind them; a `TOOLTIP_DATA_UPDATE` refresh of our own tooltip on WoW Forever is unverified |
| TREE-14, TREE-17, TREE-22..25, NAV-1, CARD-2..8, TOOLTIP-1..3, BAR-7, BAR-9, BAR-10, BAR-15, BAR-16, BAR-18..26, TRACK-1..6, TEST-1 | the window redo round (R1 to R6, gathered at R7) | every check the round added or rewrote, in one list for the owner's pre-merge pass on WoW Forever: the Recipe tree's one width, bands, go column and shop mark, the card, the tooltips, the tracker HUD and the mats bar's settings, items and menus have only the headless suite behind them; the per-milestone rows above say what each leaves unverified |
| TREE-26, TREE-15 | the reopen tab (2026-12-05, branch `feat/2026-12-05-tree-reopen-tab`) | the tab's edge, size, look, hover and tooltip, and its show and hide around the tree and the Professions window, have only the headless suite (`test_tree_reopen`) behind them |
| BADGES-6 | v0.2.0 (the classification fix, aa633ce; the row added in the v0.2.0 plan's M1) | the herb-over-limited-vendor order has only the headless suite behind it |
| TREE-14, TREE-17, TREE-18, TREE-22..25, TREE-27, TREE-28, NAV-1..4, NAV-7, CARD-2, CARD-3, CARD-7..12, BAR-8, BAR-12, BAR-16, BAR-27, TEST-1 | Recipe Tree round 3 (R1 to R4, gathered at R5; branch `feat/2026-12-05-recipe-tree-round3`) | every check the round added or rewrote, in one list for the owner's pre-merge pass on WoW Forever: R1 the ItemTree skill bar, the icon header and the always-visible ↗ (CARD-2, CARD-8, CARD-9, CARD-10, NAV-1, NAV-7, TREE-24); R2 the 820 px window, the separated right pane and the fold mark (TREE-14, TREE-17, TREE-18, TREE-23, TREE-25, TREE-27, TREE-28); R3 the reagent card's Sources and Used in tabs (CARD-7, CARD-11, CARD-12, TEST-1); R4 the Mats tree retired, its job in the mat view (NAV-2..4, TREE-22, BAR-8, BAR-12, BAR-16, CARD-3, BAR-27; MATS-1..5 and NAV-5 retired). All have only the headless suite behind them; `SetVertexOffset` (the needle's triangles), the char-scope fold store across a `/reload` and ForeverDB's NPC `subname` and levels are unverified on WoW Forever |
| TREE-13, TREE-26, TREE-31, TREE-32, ROWS-7..10, SHOP-11..13, TRACK-4, TRACK-7..9 | Recipe Tree round 5 (branch `feat/2026-12-06-recipe-tree-round5`) | the owner's in-game review of round 4: the side tab from `LargeSideTabButtonTemplate` (its `Icon`, `SetFillToInterior`, its checked art and ForeverCore stacking under a ProfessionsFrame child of ours), the row tooltip's re-hook (the probe counter is the evidence), the shopping list's drag, remembered point and open-on-add, the − + × controls, the tracker mark and its remembered close, the tree opening with every Professions window and the pip's difficulty color have only the headless suite behind them; round 5b's name color (a color call on the client's Label, and whether the client's own OnEnter / OnLeave reset it), the prefix cover (whether `SetMouseClickEnabled(false)` passes the click through), the tooltip's skill bar (its room in three blank lines at 0.75 scale), the tooltip's left side, the tracker over the tree and the − + × size likewise; all unverified on WoW Forever |
| TREE-24, TREE-26, TREE-27, TREE-29..31, NAV-1, NAV-7, CARD-2, CARD-11, CARD-13..15, ROWS-7 | Recipe Tree round 4 (branch `feat/2026-12-06-recipe-tree-round4`) | the owner's feedback on round 3: the right pane on the window's fill, the rows' hover and selection, the ↗ gone (NAV-1, NAV-7 retired), the card's bands and stripes, its icon tooltip and slim pin, the Chance / Price column, the recipe row's reagent tooltip (a post-hook on the Blizzard row), the side button's slot among the side tabs (ForeverCore's, SkillUp's and whatever else is installed) and its tree icon, the border-width split to the footer, the stepper's removal and the root band's double-click have only the headless suite behind them; the side tabs' geometry reads and the row's `HookScript` are unverified on WoW Forever |
| TREE-20, ROWS-16, BAR-28, DIAG-3 | the 2026-12-08 collection sweep (LibKa0s v1.129.0 re-vendor, branch `feat/2026-12-08-collection-sweep`) | the Footer's pixel stop at our window (a UI scale change still re-lays the hairline) the bank and alts row naming its source on hover, the Order tab note's gap and the dispatcher's perf-hold gate have only the headless suite behind them |
| BAR-18, BAR-22, WAY-3 | the settings rework (2026-12-09, `docs/settings-rework/2026-12-09/`) | BAR-18 and BAR-22 were rewritten against the new layout (the Mats bar's General tab and its Visibility block, the unit labels, the dependent-row tails, the Defaults tooltip, and side finding S-1: each layout's own rows hidden under the other) and owe a new sign-off; WAY-3's path moved to Recipe Tree > General > Sources |
| TEST-1..4, LOC-1 | the test and sim mode re-look (2026-12-09, `docs/test-sim/2026-12-09/`) | TEST-2, TEST-3 and TEST-4 are new (the shopping window in test mode, TS-5; the waypoint arrow's sample under a host strip, TS-6; Reset all settings ending test mode, which it did not before TS-11's fix); TEST-1 was rewritten for each reagent row's own sample lists (TS-1) the bar's sample (the player's order, Herb's overflow and grayed mat, a four-digit count, two qualities: TS-3, TS-4, TS-9, TS-10) the *Ready to craft* toast's preview (TS-7) and the gathered and crafted tooltip samples (TS-8); LOC-1 for the tooltip sample's three lines (TS-2) and the reagent sample's zones read by uiMapID (TS-13), whose ids are unverified on WoW Forever; each owes a sign-off |
| BAR-29 | the LibKa0s v1.130.0 re-vendor (2026-12-09, `docs/revendor/2026-12-09-v1.130.0/`, G-26) | the popup in front of the Mats Bar page's Defaults and its combat refusal on the press and the accept have only the headless suite behind them; owes a sign-off |
| TEST-3 | the LibKa0s v1.130.0 re-vendor (2026-12-09, `docs/revendor/2026-12-09-v1.130.0/`, G-20) | the waypoint arrow's sample band is now the library's (`sampleStrip`), hidden by the arrow's own HideSample and Suspend; its look, its single band and its hide on `/tc disable` have only the headless suite behind them; owes a sign-off |
| ROWS-7 | the row tooltip on every row (2026-12-13 TC-35, branch `fix/2026-12-13-row-tooltip`) | the row hooks are gone: the cover over the whole row, the motion it passes on to the row for the client's highlight (`SetPropagateMouseMotion`, present on WoW Forever by the owner's `/run` read), its click-through over the name, and the next-frame check against the client's own row scripts have only the headless suite behind them |
| PANEL-3, WAY-3, TEST-3 | LibKa0s#135 G-31-follow-up (2026-12-13, RV-TC) | the three one-tab pages' tab renamed from General; WAY-3's and TEST-3's paths name the Recipe tree tab; owes a sign-off |
| BAR-30, BAR-18 | LibKa0s#135 S-2 (2026-12-13, RV-TC) | the class-color companions on the backdrop and border are new, and BAR-18's Look layout moved to place them; the class color's draw, its precedence over the skin and the swatch's kept opacity have only the headless suite behind them; each owes a sign-off |
| TEST-5, DIAG-4 | the LibKa0s v1.132.0 re-vendor (2026-12-13, `docs/revendor/2026-12-13-v1.132.0/`, RV-TC) | the real-name guard over test mode (LibKa0s#138) and Perf 19's `client:` and Forever `who:` lines have only the headless suite behind them; each owes a sign-off |
| BADGES-7, BADGES-1 | TC-5 (2026-12-13 issue batch, branch `feat/2026-12-13-issue-batch`) | the coin icons on the vendor tag, the gathered tag's auction value and the tag's width with three coins in the 180 px slot have only the headless suite behind them; Auctionator's `GetAuctionPriceByItemID` and `GetCoinTextureString` on WoW Forever are unverified; each owes a sign-off |
| TREE-26 | the side tab's x (2026-12-13 TC-36, branch `fix/2026-12-13-row-tooltip`) | the column's median x in place of its leftmost has only the headless suite behind it; which frame stood inside the edge in the owner's screenshot is unknown |
| TEST-6, TEST-7 | the test and sim mode re-look (2026-12-14, `docs/test-sim/2026-12-14/`, TS-1, TS-2) | the `TEST` word in a folded window's title in test mode and the title fitted left of the marks keeping the word whole (TEST-6), and the reagent badges' `TEST` tag and sample coins with the tag's width in the 180 px slot (TEST-7), have only the headless suite behind them; each owes a sign-off |
| TEST-6 | the fold's mode marker (2026-12-15, FF-3, branch `feat/2026-12-15-fade-fold-marker`) | the folded `TEST` word is now the library fold's own marker (its amber from the skin's strip.test, its place at the title bar's left with the title fitted after it, its repaint on a skin switch); it has only the headless suite behind it; owes a sign-off |
| PANEL-4, FADE-1..6 | the window fade (2026-12-15, FF-2, branch `feat/2026-12-15-fade-fold-marker`) | the General > Window tab and every window's and display's fade-in, fade-out and reversal (LibKa0s v1.134.0's WidgetsFade) have only the headless suite behind them; the fade's look and the docked tree closing with its host mid-fade are unverified on WoW Forever; each owes a sign-off |
| TREE-34, SHOP-17, TRACK-10, DIAG-5 | the M6 minimize rollout (2026-12-14, MIN-TC and RV133-TC, branch `feat/2026-12-13-issue-batch`) | the stock minimize mark and its fold on the floating Recipe tree, the shopping list and the tracker (the title fitted left of the marks on the two narrow windows), the details fold's new tooltips, and the debug console's fold from LibKa0s v1.133.0 have only the headless suite behind them; whether the minimize and expand art draw from the pruned icon set on WoW Forever is unverified; each owes a sign-off |
| BADGES-8, TOOLTIP-5, CARD-18 | owner feedback round 8 (2026-12-15, R8-TC1, branch `feat/2026-12-15-owner-feedback-r8`) | the `AH` mark on the gathered badge, the item tooltip's Gathered line and the Cost rows' note (one helper, NS.Prices.SourceText) have only the headless suite behind them; each owes a sign-off |
| ROWS-20, ROWS-21 | owner feedback round 9 (2026-12-16, R9-TC1, branch `feat/2026-12-16-owner-feedback-r9`) | the two entries added to the game's recipe row menu through `Menu.ModifyMenu` on the tag `MENU_PROFESSIONS_RECIPE_LIST_FAVORITE` (read from WoW Forever 1.60.1's UI source, never run) have only the headless suite behind them; whether the callback fires, its owner is the row, and the entries draw and act on WoW Forever are unverified (forever-probes P15); each owes a sign-off |
| ROWS-22, ROWS-23 | owner feedback round 9 (2026-12-16, R9-TC3, branch `feat/2026-12-16-owner-feedback-r9`) | the detection of EllesmereUI's profession restyle (its gates read from the installed file, never run), the hidden row profit and the pip at the row's right 51 px in, measured from EllesmereUI's `DecorateRow` source, have only the headless suite behind them; each owes a sign-off |
| CHOOSE-1..8 | owner feedback round 9 (2026-12-16, R9-TC4, branch `feat/2026-12-16-owner-feedback-r9`) | the chooser, its previews (EllesmereUI's an imitation of its `DecorateRow` from the installed file), the writes to EllesmereUI's Profession Tabs option and the reload, the bare rows under EllesmereUI's quality color and the write-back at login and on a profile change have only the headless suite behind them |
| TREE-35 | owner feedback round 9 (2026-12-16, R9-TC2, branch `feat/2026-12-16-owner-feedback-r9`) | the renamed buttons (Add to shopping list, Add to tracker ×N, Add to list folded) and their wider faces (C.TREE.TRACK_W 124, SHOP_W 136, SHOP_W_FOLDED 82; C.BADGES.SHOP_W 136) are sized by a 6 px-a-character rule, not measured on WoW Forever; owes a sign-off |
| CARD-19, CARD-20 | owner feedback round 8 (2026-12-15, R8-TC2, branch `feat/2026-12-15-owner-feedback-r8`) | the reagent header's source line in its kind's token with its price, the tinted need line and the header's rise into the column header strip (`paneRise`) have only the headless suite behind them; each owes a sign-off |
| WAY-4..6, TEST-3 | owner feedback round 8 (2026-12-15, R8-TC3, branch `feat/2026-12-15-owner-feedback-r8`) | the provider pick, TomTom's `AddWaypoint` from TradeCraft (its title and `from`), the arrow fallback, the set line in chat, the sample arrow only under the arrow provider and the schema 5 migration have only the headless suite behind them; TomTom on WoW Forever is unverified; each owes a sign-off |
| CHOOSE-9, TEST-1, TEST-3, TEST-7, TEST-8, FADE-7 | the test and sim mode re-look (2026-12-16, `docs/test-sim/2026-12-16/`, TS-1 to TS-6, branch `feat/2026-12-16-pre-release`) | CHOOSE-9 (the chooser's PREVIEW strip, TS-1), TEST-8 (the sample reagent header's vendor price and the gathered tooltip sample's `AH`, TS-2, TS-3) and FADE-7 (test mode's fades, TS-5) are new; TEST-1 (Copper Ore's tooltip line gains `· AH`, TS-3), TEST-3 (the provider pick in place of the retired arrow row, TS-4) and TEST-7 (`AH` on the gathered tags, TS-6) were reworded and their Results cleared; each has only the headless suite behind it and owes a sign-off |
| TRACK-11..13, SHOP-18 | the toast and AH Shift-click (2026-12-18, branch `feat/2026-12-18-toast-ah-search`) | the card's layout under the skins, `C_TradeSkillUI.OpenRecipe` opening a closed Professions window, `GetProfessionInfoByRecipeID`'s `professionName` and which auction house window WoW Forever ships (the modern SearchBar or the legacy BrowseName) have only the headless suite behind them; all unverified on WoW Forever |
| PERF-1..8, TREE-9, BADGES-2, SHOP-1, TOOLTIP-3 | the perf-loads run (2026-12-20, PL-R-TradeCraft SCHED, STEP + IDLE, CACHE and MEASURE; branch `feat/2026-12-19-perf-loads-windows`) | PERF-1..8 are new. TREE-9, BADGES-2, SHOP-1 and TOOLTIP-3 were reworded and their Results cleared. LibKa0s-ForeverDB-1.0's scheduler (the idle load, RequestLoad on the next safe frame, the base and Full in frames of their own), the shopping list's queued add, the recipe index's idle warm, the tracker's in-place repaint and the TIMING lines have only the headless suite behind them. The real load ms and MB, and whether any open goes over its budget in the client, are the owner's to read; each owes a sign-off |
| BADGES-9 | PL-TC-146 (2026-12-20, LibKa0s#146, branch `feat/2026-12-19-perf-loads-windows`) | ForeverDB minor 8's vendorInfo, which takes the limit from `vlim` alone and exposes the purchase stack, has only the kit's invented fixture and the headless suite behind it; which real vendors WoW Forever's ForeverDB lists with a `vlim` row is unverified; owes a sign-off |
| TREE-36, TREE-37, BAR-31, BAR-32, WAY-7, TOOLTIP-6, DIAG-6, DIAG-7, PANEL-5, PERF-9 | the Item Search redesign and LibKa0s #140+ run (2026-12-22, IR-R-TradeCraft on LibKa0s v1.138.0; Ka0sAddonsCommonTasks `docs/2026-12-21-IS_REDESIGN_LK140/`, branch `feat/2026-12-21-is-redesign-lk140`) | the 0.08 icon crop on every icon and the zoom floor, the title bounding (#140), the first-visit fill (#160), the shared waypoint provider list and its migration (#141), the tooltip line roles (#142), the stepped diagnostics (#154) and recipe index (#158), the Full failure and the withdrawn load (#155) and the pooled Order list (#161) have only the headless suite behind them |
| PERF-10 | the load-time indexing notice (2026-12-23, LN-AD-TradeCraft on LibKa0s v1.140.0; Ka0sAddonsCommonTasks `docs/2026-12-23-LOAD_NOTICES/`, branch `feat/2026-12-23-load-notices`) | the Announce host, its shared jobs and the General > Master controls setting have only the headless suite behind them; which addon prints the shared ForeverDB load and recipe index first is decided in the client; owes a sign-off |
| BAR-33..40, TEST-9 | the account-wide mats bar (2026-12-24, MA-01 to MA-07; the plan's smoke rows MA-S1..S9 numbered in their themes; [the design](superpowers/specs/2026-12-24-matsbar-account-design.md), branch `feat/2026-12-24-matsbar-account`) | the account read (Loot History's `Holders`, `HolderInfo` and `Holdings` walked whole; Syndicator's `GetAllCharacters` and `GetByCharacterFullName`, presence-guarded), the second number and its mirrored corner, the away shade, the rank order, the Locations drag list and its combat refusal, and the bar following `HOLDINGS_CHANGED` have only the headless suite behind them; whether Loot History records an alt's outgoing mail before the recipient opens a mailbox, and whether WoW Forever's Syndicator offers the enumeration, are unverified; each owes a sign-off |
| BAR-41..46, BAR-18 | the mats bar look settings (2026-12-24, ML-01 to ML-04; round 2 of the account-wide mats bar; [the design](superpowers/specs/2026-12-24-matsbar-look-design.md), branch `feat/2026-12-24-matsbar-account`) | the counters' Font blocks and places, the total drawn in the count's color (the gold token retired), the shared slot border and background (composed by `O.BorderGroup` and `O.ColorPair`) over the library's HUD edge, and the flyout's own backdrop and border have only the headless suite behind them; a LibSharedMedia border style on a 46 px icon and the faces under Thick outline on WoW Forever are unverified. BAR-18 was reworded for the Look tab's new blocks and its Result cleared; BAR-33, BAR-34, BAR-37, BAR-40 and TEST-9 (still unsigned) now expect the total in the count's color, not gold; BAR-21 and TEST-1 only follow the Slot border color label. Each owes a sign-off |
| BAR-47, BAR-33, BAR-34, BAR-37, BAR-40, BAR-41, BAR-43, TEST-9 | the stacked counters (2026-12-24, MS-01; [the design](superpowers/specs/2026-12-24-matsbar-stack-design.md), branch `feat/2026-12-24-matsbar-stack`) | BAR-47 is new: the count over `/total` in the count's corner (Total position Under the count, the new default), the anchors per corner and on a recount that brings or takes a total, and Gray a 0 held only elsewhere (`bar.awayGray`, off) have only the headless suite behind them. BAR-33, BAR-34, BAR-37, BAR-40, BAR-41, BAR-43 and TEST-9 were reworded for the stacked total and the white away `0`; all were unsigned, so no Result was cleared. Each owes a sign-off |
| TEST-10, TRACK-11 | the test-sim re-look (2026-12-26, TS-1 and TS-2; docs/test-sim/2026-12-26/, branch `feat/2026-12-26-release`) | TEST-10 is new: the sample bar weighed through the Locations list (`NS.MatsBar.Weigh`) has only the headless suite behind it. TRACK-11 gained the preview card's sample skill (Yellow, 70% skill-up on a character without Engineering), so its expectation changed and its Result was cleared. Each owes a sign-off |
| FADE-8, FADE-9 | RV-TC (2026-12-28, LibKa0s v1.148.0; `docs/revendor/2026-12-28-v1.148.0/`, Ka0sAddonsCommonTasks `docs/2026-12-28-ISSUE_BATCH/`) | FADE-8 (Tool window scale) and FADE-9 (the default a composed row's tooltip says) are new; each owes a sign-off |
| CARD-21, BADGES-10, WAY-8, TOOLTIP-7 | TC-144 (2026-12-28, LibKa0s#144, branch `feat/2026-12-28-issue-batch`) | the merged node rows, the vein names outside the curated list, the nearest spawn over every id and the shared chance words have only the kit's invented fixture and the headless suite behind them; each owes a sign-off |
| FADE-10, CARD-22 | R2-TC (2026-12-29, LibKa0s v1.149.0; `docs/revendor/2026-12-29-v1.149.0/`, Ka0sAddonsCommonTasks `docs/2026-12-29-ISSUE_BATCH_2/`) | FADE-10 (the windows Tool window scale's tooltip names) and CARD-22 (a node's kind and skill read from ForeverDB by its object id) are new; each owes a sign-off |
| BAR-48..53, CARD-23..27, TEST-11 | the mats bar's header and Taught by (2026-12-30, MH-01, TB-01 and TB-02; TradeCraft#7 and #8; [the design](superpowers/specs/2026-12-30-matsbar-header-trainers-design.md), branch `feat/2026-12-30-matsbar-header-trainers`) | all are new: the header's fit and look on the client's own fonts and skins, the switch in combat, `UnitFactionGroup`, ForeverDB's trainers and their positions, and the section going when a recipe is learned have only the headless suite behind them; each owes a sign-off |
| BAR-48, BAR-49, BAR-51 | the header's switch as icons at every width (2026-12-30, MH-02, branch `feat/2026-12-30-header-icons`) | reworded and their Results cleared: the owner ruled icons in place of the words, at the right end always; each owes a sign-off |
| TEST-12 | the test-sim re-look (2026-12-30, TS-1; docs/test-sim/2026-12-30/, branch `feat/2026-12-30-pre-release`) | new: the sample recipe's Used in rows read Not learned, with only the headless suite behind them; owes a sign-off |
| BAR-54, BAR-25 | the save box run (2026-12-31, SB-TC-01 and SB-TC-02 on LibKa0s v1.151.0; `docs/revendor/2026-12-31-v1.151.0/`, Ka0sAddonsCommonTasks `docs/2026-12-31-SAVE_BOXES/`) | BAR-54 is new: the edge, the button inside the box and its two words on the client's own edit box have only the headless suite behind them. BAR-25 was reworded for the Add inside the box and its Result cleared. Each owes a sign-off |
| CHOOSE-10 | TC-28 (2026-12-31, `docs/audits/2026-12-31/`, branch `feat/2026-12-30-pre-release`) | new: no write to EllesmereUI's Profession Tabs option at a login while disabled, and the choice applied on enable, have only the headless suite, with EllesmereUI faked, behind them; owes a sign-off |
| FADE-11 | TC-30 (2026-12-31, `docs/audits/2026-12-31/`, branch `feat/2026-12-30-pre-release`) | new: the chooser's fade-in and fade-out have only the headless suite behind them; owes a sign-off |
| BAR-55 | TC-32 (2026-12-31, `docs/audits/2026-12-31/`, branch `feat/2026-12-30-pre-release`) | new: the header icons' tooltips placed by the chrome rule have only the kit's fake screen behind them; owes a sign-off |
| SHOP-19 | TS-6 of the 2026-12-14 test-sim re-look (2026-12-31, `docs/test-sim/2026-12-30/`, branch `feat/2026-12-30-pre-release`) | new: the coin icons in the item tooltip, the Recipe tree and the shopping list, and the Price column at 92 px, sized by a 6 px-a-digit rule, have only the headless suite behind them; owes a sign-off |
| BAR-56, BAR-18 | the settings review (D-8; 2026-12-31, `docs/settings/2026-12-30/`, branch `feat/2026-12-30-pre-release`) | BAR-56 is new and BAR-18 was reworded for the sixth tab and the grid's note, its Result cleared: the page's layout has only the headless suite behind it; each owes a sign-off |
| TREE-38, SHOP-20, TRACK-14 | the settings review (D-1; 2026-12-31, `docs/settings/2026-12-30/`, branch `feat/2026-12-30-pre-release`) | new: a scaled window's place, its docked gap and its text have only the headless suite's frames behind them; each owes a sign-off |
| TRACK-15, TRACK-16 | the settings review (D-2; 2026-12-31, `docs/settings/2026-12-30/`, branch `feat/2026-12-30-pre-release`) | new: the opacity through a fade and the hide at the combat edge have only the headless suite behind them; each owes a sign-off |
| TRACK-17, TEST-13 | the settings review (D-3; 2026-12-31, `docs/settings/2026-12-30/`, branch `feat/2026-12-30-pre-release`) | new: the drag, the drop's click and the place kept over a reload have only the headless suite behind them; each owes a sign-off |
| ROWS-24 | the settings review (D-4; 2026-12-31, `docs/settings/2026-12-30/`, branch `feat/2026-12-30-pre-release`) | new: the game's own name color given back while its list is on screen has only the headless suite behind it |
| BADGES-11 | the settings review (D-5; 2026-12-31, `docs/settings/2026-12-30/`, branch `feat/2026-12-30-pre-release`) | new: the badges leaving and coming back on the game's own slots have only the headless suite behind them |
| TOOLTIP-8 | the settings review (D-6; 2026-12-31, `docs/settings/2026-12-30/`, branch `feat/2026-12-30-pre-release`) | new: the block with one line or none on the client's own tooltip has only the headless suite behind it |
| PANEL-6 | the settings review (D-9 to D-14; 2026-12-31, `docs/settings/2026-12-30/`, branch `feat/2026-12-30-pre-release`) | new: the words, the default lines and the labels' width have only the headless suite behind them; the rows that quote the old labels were reworded and keep their Results |
| DIAG-6, DIAG-8..11 | the debug coverage pass (DC-1 to DC-23; 2026-12-31, `docs/debug-coverage/2026-12-30/`, branch `feat/2026-12-30-pre-release`) | DIAG-8..11 are new and DIAG-6 was reworded for the shorter report, its Result cleared: the lines have only the headless suite's fake windows and vendor behind them; each owes a sign-off |
| TEST-2 | the test-sim re-look (2026-12-31, TS-1; `docs/test-sim/2026-12-31/`, branch `feat/2026-12-30-pre-release`) | reworded for the sample list's two new rows and its Result cleared: the 12g 34s 56c price in the 92 px Price column has only the headless suite behind it; owes a sign-off |

## Release load check

- **REL-LOAD-1. The release build loads clean on each client (releasing-§2.B7).** With Lua errors on
  (`/console scriptErrors 1`, or BugSack), log in to the world on Retail, then `/reload`; repeat on WoW
  Forever. No Lua error and no taint warning at login or after the reload, on either client. **Fail:**
  any Lua error naming this addon or LibKa0s, at login or after the reload.
  Result: Retail: owner reported pass (2026-12-25); Forever: owner reported pass (2026-12-25)
