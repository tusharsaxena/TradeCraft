# Test and sim mode re-look, 2026-12-09: coverage and the standards check

Rows are `01_INVENTORY.md` §1.1's features and states; columns are §1.2's sources. One client
column (Forever; `roster_clients.py` prints `forever`).

**Columns.** *Test mode* names the data set (`BAR`, `TREE`, `CARD`, `LISTS`, `TRACKER`,
`TOOLTIP`, all in `modules/TestMode.lua`). *Unlock* is `n/a` throughout: unlocking shows live data,
never a preview (`01_INVENTORY.md`, group B). There is **no Sim column**: TradeCraft ships no
simulator (`docs/scope.md:45`), so every scenario cell would read `n/a`. *Suite* names a case
(`docs/test-cases.md` line, or file:line). *Smoke* names the row. *Class* is how the row counts
in the totals: **V** (visible: `T`, `U`, `S` or `P`), **K** (a headless case only), **—** (not
covered), **n/a**.

## Mats bar

| # | Feature or state | Test mode | Suite | Smoke | Class |
|---|---|---|---|---|---|
| MB-1 | thirteen categories, bar layout, default size | `T:BAR` | `test_test_mode:8`, `test_matsbar:423` | TEST-1 | V |
| MB-2 | grid layout | `T:BAR` (the real lay, `MatsBar.lua:503-507`) | `test_matsbar_layout` | BAR-18 | V |
| MB-3 | grow (four ways) and wrap | `T:BAR` (13 buttons wrap at any `wrapAfter` 1..12) | test-cases `:577` | BAR-19 | V |
| MB-4 | flyout, one column (up to `flyColumnMax`) | `T:BAR` (Herb and Meat hold 4) | test-cases `:566` | BAR-14, BAR-20 | V |
| MB-5 | flyout overflow: rows of `flyCols` past `flyColumnMax` (6) | `—` (no category holds more than 4) | test-cases `:566` ("seven are rows of four") | BAR-20 | K |
| MB-6 | flyout and grid sort by count, name, quality | `T:BAR` (Herb's four sort differently) | test-cases `:577` | BAR-20 | V |
| MB-7 | the player's category order (`bar.order`) | `—`: the sample is fixed in the default order (`TestMode.lua:26-28`, `MatsBar.lua:187` returns before `MB.Order`) | test-cases `:556`; `test_test_mode:74` pins the default order | BAR-25 | K |
| MB-8 | an Always show mat at 0, grayed | `—` | test-cases `:598` | BAR-23 | K |
| MB-9 | *Other*, and a player's own category (a name up to 24 letters) | `—` | test-cases `:607`, `test_matsbar_items` | BAR-25 | K |
| MB-10 | empty bar and its one-line hint | `—` (by design: test mode is the full view, `MatsBar.lua:483`) | test-cases `:521`, `:599`, `:606` | BAR-23 | K |
| MB-11 | an uncached mat (question mark, then its icon) | `—` | `test_matsbar:407` | BAR-11 | K |
| MB-12 | a large total (four digits) in the count (`MatsBarSlot.lua:494`, a raw `tostring`) | `—` (the largest sample total is 40) | `—` | `—` | — |
| MB-13 | slot edge by category | `T:BAR` | test-cases `:591` | BAR-21 | V |
| MB-14 | slot edge by quality, more than one quality | `—`: every sample mat is common quality | test-cases `:589`, `:591` | BAR-21 | K |
| MB-15 | labels (name or short, above or below, size), category accents | `T:BAR` | test-cases `:591` | BAR-18 | V |
| MB-16 | backdrop, border, every skin | `T:BAR` | test-cases `:582-586`, `:960-961` | BAR-12, BAR-21 | V |
| MB-17 | unlocked: drag handle, the strip stacked beyond it | `T:BAR` | `test_matsbar` | BAR-12 | V |
| MB-18 | fade, show on hover | `n/a`: test mode never fades, so the bar can be found (`MatsBar.lua:317-321`) | `test_matsbar_look` | BAR-22 | n/a |
| MB-19 | the test strip | `T:BAR` | `test_test_mode:8`, `test_matsbar:423` | TEST-1 | V |
| MB-20 | combat: no flyout on hover, combat alpha (combat-only) | `—` (test mode ends in combat) | `test_matsbar`; secret counts `test_counts:29` | BAR-12 | K |

## Recipe tree, recipe card and reagent card

| # | Feature or state | Test mode | Suite | Smoke | Class |
|---|---|---|---|---|---|
| RT-1 | a recipe with crafted, gathered and vendor rows, the Footer roll-up | `T:TREE` | `test_test_mode:104` | TEST-1 | V |
| RT-2 | a reagent with no known source (the Unknown badge, `TreeRows.lua:80`) | `—` | test-cases `:149`, `tree_model` | TREE rows | K |
| RT-3 | a sub-recipe not learned | `—` | test-cases `:258` | TREE rows | K |
| RT-4 | a cycle or the depth cap on a row | `—` | test-cases `:259-260`, `:452` | CARD rows | K |
| RT-5 | a long tree, scrolled | `—` (7 rows) | test-cases `:294` | TREE rows | K |
| RT-6 | the Have cell's bank and alts chip | `—` | test-cases `:295-296` | ROWS-16 | K |
| RT-7 | floating placement | `T:TREE` (test mode opens the window, `TradeCraft.lua:115-116`) | `test_test_mode:8` | TEST-1 | V |
| RT-8 | docked beside the Professions window | `T:TREE` with the Professions window open | `test_recipe_tree:400-410` | TREE-15 | V |
| RT-9 | right pane folded | `n/a`: by design the sample shows unfolded (`test_test_mode:226`) | `test_test_mode:226` | TREE row at `:155` | n/a |
| RT-10 | the body's what-to-do text with no recipe | `—` (test mode always has its recipe) | test-cases `:343` | TREE rows | K |
| RT-11 | the strip under the title bar | `T:TREE` | `test_test_mode:8`, `test_tree_chrome:589` | TEST-1 | V |
| RC-1 | the recipe card: skill bar, chance, Gathered line, Cost, Profit | `T:CARD` | `test_test_mode:126` | TEST-1 | V |
| RC-2 | an unpriced reagent (partial total), no Auctionator | `—` | test-cases `:446` | CARD rows | K |
| RC-3 | at gray, or with no thresholds | `—` | test-cases `:438-439`, `:449` | CARD rows | K |
| RG-1 | a reagent's Sources tab: Drops, Gathering nodes | `T:LISTS`, **wrong on five of six rows**: every reagent row shows Copper Ore's lists (`TreeCard.lua:270`) | `test_test_mode:246` | TEST-1 (encodes it: "Click Tin Bar … two Copper Veins") | V (TS-1) |
| RG-2 | the Vendors, Crafted and Other bands | `—` | test-cases `:493` | CARD-11 | K |
| RG-3 | the Used in tab, known and not learned | `T:LISTS`, with a recipe that does not use the item (`TestMode.lua:175`) | `test_test_mode:246` | TEST-1 | V (TS-1) |
| RG-4 | Used in no recipe | `—` | test-cases `:274` | CARD rows | K |
| RG-5 | a long source list, scrolled | `—` | test-cases `:499` | CARD rows | K |

## Tracker and its toast

| # | Feature or state | Test mode | Suite | Smoke | Class |
|---|---|---|---|---|---|
| TK-1 | one band, three mat rows, a done mat's bar | `T:TRACKER` | `test_test_mode:148` | TEST-1 | V |
| TK-2 | several tracked recipes | `—` | `test_tracker` | TRACK-2 | K |
| TK-3 | a band done (the recipe craftable) | `—` | test-cases `:722` | TRACK-2 | K |
| TK-4 | a folded band | `T:TRACKER` (a band click folds the sample, `Tracker.lua:206-211`) | test-cases `:416` (rows) | TRACK rows | V |
| TK-5 | the strip on its top edge | `T:TRACKER` | `test_test_mode:148` | TEST-1 | V |
| TK-6 | the *Ready to craft* toast | `—` (the library's `Toast:Preview` is never called) | test-cases `:722` | TRACK-2 | K |

## Item tooltip block

| # | Feature or state | Test mode | Suite | Smoke | Class |
|---|---|---|---|---|---|
| TT-1 | a vendor mat's block, with the test marker line | `T:TOOLTIP` (Mild Spices) | `test_test_mode:201` | TEST-1 | V |
| TT-2 | a gathered, crafted or dropped mat's block | `—` | `test_tooltip` | TOOLTIP-1 | K |
| TT-3 | Shift: every source | `—` | test-cases `:637` | TOOLTIP-2 | K |
| TT-4 | in combat: the cheap lines (combat-only) | `—` | `test_tooltip` (plain values; no secret path) | TOOLTIP-3 | K |

## Shopping window and waypoint arrow

| # | Feature or state | Test mode | Suite | Smoke | Class |
|---|---|---|---|---|---|
| SW-1 | rows, total, Later and Buy, the Footer | `—` (not in test mode) | `test_shopping_window` | SHOP rows | K |
| SW-2 | an empty list | `—` | `test_shopping_window` | SHOP rows | K |
| SW-3 | placed by its title bar away from a vendor | `—` | test-cases `:705`, `:712` | SHOP-11 | K |
| WA-1 | the arrow, its distance and label | `—` (the library's `ShowSample`, `WaypointArrow.lua:1088`, unused) | `test_waypoint` | WAY-1 | K |

## Professions-window overlays

Not positionable displays: each rides Blizzard's own frame, and test mode cannot fill Blizzard's
recipe list or schematic without writing into them (`docs/scope.md`, "Change the Professions
window"). Each is `n/a` for test mode, with its suite and smoke coverage noted.

| # | Feature or state | Test mode | Suite | Smoke | Class |
|---|---|---|---|---|---|
| PW-1 | the recipe list's pips (full, partial, sub-craft) | `n/a` | `test_recipe_list` | LIST rows | n/a |
| PW-2 | the Have mats chip and its dim | `n/a` | test-cases `:189-199` | LIST rows | n/a |
| PW-3 | the reagent badges and their hover | `n/a` | `test_reagent_badges` | BADGES rows | n/a |
| PW-4 | the recipe row's tooltip | `n/a` | `test_recipe_list_tip` | ROWS rows | n/a |
| PW-5 | the side button (reopen tab) | `n/a`: test mode's window covers it and its end brings it back | test-cases `:374` | TREE-26 | n/a |

## Totals

| | Rows | Visible (T/U/S/P) | K only | — | n/a |
|---|---|---|---|---|---|
| Mats bar | 20 | 10 | 8 | 1 | 1 |
| Recipe tree and cards | 19 | 7 | 11 | 0 | 1 |
| Tracker and toast | 6 | 3 | 3 | 0 | 0 |
| Tooltip block | 4 | 1 | 3 | 0 | 0 |
| Shopping window and arrow | 4 | 0 | 4 | 0 | 0 |
| Professions-window overlays | 5 | 0 | 0 | 0 | 5 |
| **Forever (the only client)** | **58** | **21** (all `T`) | **29** | **1** | **7** |

Two of the 21 visible rows (RG-1, RG-3) draw wrong data (`TS-1`).

## Event-driven features with no scenario step

TradeCraft has no simulator, so no feature has a step. The reason, for every row: preview-mode,
*The in-game simulator*, is a MAY, and `docs/scope.md:45` declares it a non-goal; adopting
`LibKa0s-Sim-1.0` is outside a data re-look. What covers each instead:

| # | Feature | Instead |
|---|---|---|
| 1 | a bag change re-counts the bar, pips and tree | K (`test_counts`, `test_matsbar`); BAR rows |
| 2 | opening a profession or learning a recipe | K (`test_known`) |
| 3 | picking a recipe rebuilds the docked tree | K (`test_recipe_tree`); TREE rows |
| 4 | a tracked recipe turns craftable: band done, one toast | K (test-cases `:722`); TRACK-2. A test-mode preview of the toast is `TS-7` |
| 5 | a merchant opens the shopping window | K (`test_shopping_window`); SHOP-5 |
| 6 | ForeverDB loads and the sources fill | K (`test_recipe_card`, `test_reagent_card`) |
| 7 | an item's data arrives and its icon repaints | K (`test_matsbar:407`); BAR-11 |
| 8 | a zone change re-reads the nearest vendor | K (test-cases `:479`) |
| 9 | reaching a waypoint prints a line | K (`test_waypoint`); WAY-1 |
| 10 | combat ends test mode, closes the flyout | K (`test_test_mode:36`); COMBAT-1 |

## The standards check

Against v2.128.0. Compliant unless marked.

### preview-mode: the test mode

| Rule | State | Evidence |
|---|---|---|
| A positionable display ships a preview mode | **Partly.** The mats bar, the Recipe tree and the tracker have one. The shopping window (a window the player places, `char.shopPoint`) and the waypoint arrow (a HUD display the player drags) have none | `01_INVENTORY.md` group A, *Not filled by test mode*; `TS-5`, `TS-6` |
| A test mode of its own: on until off, independent of the lock, session-only, ended by combat, refused in it | Compliant | `core/TradeCraft.lua:100-126`; `core/State.lua:9`; `tests/test_test_mode.lua:36`, `:66` |
| The *Test mode* row in General → Master controls (options-ui-§15) | Compliant | `settings/General.lua:42`, `:89-92`; `tests/test_schema.lua:63` |
| A refused tick leaves the box unticked | Compliant: the row's `get` reads the state the handler answers | `settings/General.lua:90-91`; `core/TradeCraft.lua:101-112` |
| The marker, readable, localized, in every layout that shows placeholder data | Compliant: the tree, bar and tracker strips' text is in `locales/enUS.lua`; the tooltip's marker line; the folded tree draws the sample whole | `modules/RecipeTree.lua:360`, `modules/MatsBar.lua:424`, `modules/Tracker.lua:304`, `modules/TestMode.lua:239`; `tests/test_test_mode:226` |
| *Where the strip sits*: a window's under its title bar, a HUD display's on its top edge or its anchor side, by the library's docking | Compliant: `dock = "title"`, `dock = "anchor"` with the handle, `dock = "hud"`; none anchored by hand (anti-pattern #118) | `modules/TreeChrome.lua:241-246`, `modules/MatsBar.lua:422-430`, `modules/Tracker.lua:303-306` |
| One marker per mode (anti-pattern #97 for a missing one) | Compliant: no title-bar mode word beside a strip | `modules/TreeChrome.lua` (no title word) |
| The launcher's *Test mode* entry through the one handler (launcher-§2) | Compliant | `core/LauncherSetup.lua:58-59` (`runVerb("test")`) |
| The skin picker enters it (skinning-§10) | Compliant | `core/SkinSetup.lua:252-255` |
| The same render path as live data | Compliant for the bar (`MatsBar.lua:187`, then the real lay), the tree (`view:ShowNode`), the cards, the tracker and the tooltip block writer. **Except the bar's order** (`TS-3`) | `01_INVENTORY.md` group A, *Read path* |
| Ends by its switch, combat or *Reset all settings*, never by re-locking | Compliant in code; **no case pins the reset** (`TS-11`) | `core/TradeCraft.lua:100-126`, `docs/schema.md` session-only rows |

### preview-mode: the simulator

Not applicable: TradeCraft ships none (`docs/scope.md:45`). anti-patterns #112 and #126 cannot
apply. The *Sim mode* row is absent from Master controls, correctly.

### preview-mode: the sample characters

Rule 6 binds from `LibKa0s v1.113.0`; TradeCraft vendors `v1.129.0`. **Compliant**: the data names no
person, only game content (`01_INVENTORY.md` group E), and no `Sample…`/`Mock…` person literal
lives outside `tests/` (anti-pattern #128 does not apply). Rules 1 to 5 bind nothing, with no sample
identity to grade.

### preview-mode: *Kept current at every release*

- **Coverage.** 21 of 58 rows visible; the gaps are `TS-3` to `TS-10`.
- **Currency.** Every item and recipe id resolves on Forever at build 1.60.1.71139
  (`01_INVENTORY.md` §1.4). **One currency error:** Rough Copper Bomb listed as using Copper Ore
  (`TS-1`). No season content applies (no dungeons, levels or item-level ranges in the data).
- **Fidelity.** Every field the samples set is still read (the suites read each surface back
  through its frame). **Two breaks:** every reagent row reads Copper Ore's lists (`TS-1`); smoke
  LOC-1 checks two recipe names the tooltip sample stopped drawing in the window redo's R3 (`TS-2`).
- **The record.** The last release answer (`docs/automated-tests/20261204-212117/ANALYSIS.md`) is
  *Refreshed*, unconfirmed by the owner. This bundle is the deep re-look the next
  `/dev-copilot:bump-version` Step 1b can cite.

### Neighbors

| Rule | State | Evidence |
|---|---|---|
| slash-commands-§3, §7: the `test` verb, refused while stood down, by the one helper | Compliant | `settings/Slash.lua:47`; `docs/slash-dispatch.md:18`; `core/TradeCraft.lua:101-102` |
| events-frames-taint-§11: nothing sent under test mode | Compliant: TradeCraft sends no chat; the arrow's *Share in chat* is disabled under the library's sample | `libs/LibKa0s/WaypointArrow.lua:890-891` |
| localization-§1, §4: labels through `L`, names never | Compliant for the labels. The reagent sample's zone names are English literals where the client has a map name (`TS-13`); the NPC and subzone are English by design (smoke LOC-1) | `modules/TestMode.lua:173-174`, `:226` |
| savedvariables: session-only stores | Compliant | `tests/test_test_mode:66` |
| testing-§5: the case inventory and badge | Compliant at the baseline (`docs/test-cases.md`) | baseline 797 + 1 skipped |
| testing-§12: a test that cannot fail | Compliant for the surface cases; `test_test_mode:53` and `:74` read the builder alone, and `:246` reads counts that would stay green with the wrong item's lists (`TS-1`) | `tests/test_test_mode.lua:246-300` |
| automated-tests-§5, documentation: where the re-look is recorded | This bundle; `docs/test-sim/` is registered in `docs/ARCHITECTURE.md`'s Documentation map in Phase 2 | — |
