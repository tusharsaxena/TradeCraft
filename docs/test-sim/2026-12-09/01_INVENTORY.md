# Test and sim mode re-look, 2026-12-09: inventory

Phase 1 of `/dev-copilot:wow-test-sim-mode-data` for Ka0s TradeCraft v0.2.0, run on branch
`feat/2026-12-09-addon-polish` at `364e466`. Read-only on addon code. No focus area: the whole
addon.

## Inputs

- **The standard:** `standards/STANDARDS.md` **v2.128.0 (2026-12-08)**, fetched from raw GitHub
  `master`, with the sections the command names fetched whole from its Sections list:
  preview-mode, options-ui, launcher, slash-commands, skinning, standalone-windows, frame-layering,
  compat, clients, client-quirks, forever-quirks, events-frames-taint, localization, savedvariables,
  library-stack, testing, automated-tests, documentation, anti-patterns. The sibling
  `../WowAddonStandards` checkout was not used (it is on a feature branch).
- **Clients:** `roster_clients.py TradeCraft` prints `forever`. The matrix has the Forever column
  only (clients-§9, the Forever-only shape; `CLAUDE.md`, "WoW Forever only").
- **LibKa0s:** `CLAUDE.md`'s provenance line names `v1.129.0`. The Sim document at that tag
  (`docs/api/Sim/version-7.3.12.5-docs.md`) was read for *Sample characters* only: TradeCraft ships
  no simulator, so the host contract H1 to H10 binds nothing here. Also read at the tag:
  `docs/api/WaypointArrow/version-3.3-docs.md` (the arrow's `ShowSample` / `HideSample`, lines
  296 to 298 and 277) and `docs/api/Toast/version-5-docs.md` (`Preview`, line 150).
- **Documented deviations** (`docs/ARCHITECTURE.md`): eight rows; none touches test mode, its
  marker or its data. The tracker's strata row (frame-layering-§1, T1) and the surface
  classification note (the tracker a T1 HUD display, the shopping window a secondary window) set
  which marker form each surface owes.
- **The last release answer:** `docs/automated-tests/20261204-212117/ANALYSIS.md`,
  `## Preview and simulation data`: *Refreshed*, carried forward and "still not confirmed by the
  owner"; files reviewed `modules/TestMode.lua` and `tests/test_test_mode.lua`; no simulator.
- **Earlier deep re-looks:** none. This is the first `docs/test-sim/` bundle, so there are no
  Deferred carry-overs.

## 1.1 What the addon draws

The row axis of `02_COVERAGE.md`. Sources: `docs/scope.md`, `docs/module-map.md`, the README's
feature list, `docs/schema.md` and the render code under `core/` and `modules/`.

### Surfaces

| Surface | Kind | Render code | Positionable |
|---|---|---|---|
| Mats bar (bar and grid layouts, the flyout) | HUD display | `modules/MatsBar.lua`, `MatsBarBar.lua`, `MatsBarGrid.lua`, `MatsBarSlot.lua` | yes, `bar.point` (drag while unlocked) |
| Recipe tree window (docked or floating; the tree pane) | window | `modules/RecipeTree.lua`, `TreeView.lua`, `TreeRows.lua`, `TreeChrome.lua` | yes, `tree.point` (floating) |
| Recipe card (the tree's right pane on the root row) | window pane | `modules/TreeCard.lua`, `TreeCardBar.lua`, `RecipeCard.lua` | with the tree |
| Reagent card (the right pane on a reagent row: Sources and Used in tabs) | window pane | `modules/TreeCard.lua`, `TreeCardList.lua`, `ReagentCard.lua` | with the tree |
| Tracker (title band, bands, mat rows) | HUD display | `modules/Tracker.lua`, `TrackerRows.lua` | yes, `char.trackerPoint` |
| *Ready to craft* toast | toast (LibKa0s-Toast-1.0) | `modules/Tracker.lua:87-106` | no (`Toast:New` gets no `draggable`, `Tracker.lua:98`) |
| Item tooltip block | tooltip lines | `modules/Tooltip.lua` | no |
| Shopping window | secondary window | `modules/ShoppingWindow.lua` | yes, `char.shopPoint` (title-bar drag) |
| Waypoint arrow | HUD display (LibKa0s-WaypointArrow-1.0) | `core/WaypointSetup.lua` | yes (the library's drag and `SetPosition`) |
| Recipe list pips, the Have mats chip and filter, the row tooltip | inside Blizzard's Professions window | `modules/RecipeList.lua` | no |
| Reagent source badges and their hover | inside Blizzard's Professions window | `modules/ReagentBadges.lua` | no |
| The tree's side button (reopen tab) | inside the Professions window's side-tab column | `modules/TreeReopen.lua` | no |
| Launcher tooltip, chat lines (`/tc` output, the arrival line) | text | `core/LauncherSetup.lua`, `core/WaypointSetup.lua:99-101` | no |

### Options that change rendering

From `defaults/Profile.lua` and `docs/schema.md` (*Shape and defaults*), each grepped to a reader:

- Mats bar: `bar.layout` (bar, grid), `bar.grow` (four), `bar.wrapAfter`, `bar.wrapGrow`,
  `bar.iconSize`, `bar.spacing`, `bar.padding`, `bar.gridSort`, `bar.flyout` (hover, click),
  `bar.flyGrow`, `bar.flyColumnMax`, `bar.flyCols`, `bar.flySort` (count, name, quality),
  `bar.flyScale`, `bar.flyGap`, `bar.backdrop*`, `bar.border*`, `bar.fadeAlpha`, `bar.show`,
  `bar.combatAlpha`, `bar.slotBorder` (skin, quality, category), `bar.iconZoom`, `bar.counts`,
  `bar.countPoint`, `bar.labels`, `bar.labelText` (name, short), `bar.labelPoint`, `bar.labelSize`,
  `bar.accents`, `bar.order`, `bar.mode` (held, always), `bar.always`, `bar.hidden`, `bar.catOf`,
  `bar.custom`; the Master controls' `scale`, `alpha`, `locked`, `visibility`.
- Recipe tree: `tree.dock`, `tree.depth`, `tree.showPredicted`, `tree.locked`, `char.treeFolded`;
  `list.elsewhere` (the Have cell's bank and alts chip).
- Tooltip: `tooltip.enabled`, `tooltip.shiftDetail`. Tracker: `tracker.toast`, `tracker.locked`.
  Waypoint: `waypoint.arrow`. Skin: `skin.*` (every surface).

### States walked per surface

Amount (empty, one, typical, full, overflow), values (zero, large, uncached), variety (source kinds,
qualities, categories), time (a tracked recipe's edge into craftable), mode (locked, unlocked, test
mode, every skin, stood down), client (Forever only), combat. Each that applies is a row in
`02_COVERAGE.md`.

### Event-driven features

In the player's words, each with the event or message that drives it:

1. A bag change re-counts the bar, the pips and the tree (`BAG_UPDATE_DELAYED` through
   `modules/Counts.lua`'s generation).
2. Opening a profession or learning a recipe refreshes what is known (`modules/Known.lua`).
3. Picking a recipe in the Professions window rebuilds the docked tree on it (`modules/RecipeTree.lua`).
4. A tracked recipe that becomes craftable turns its band done and toasts once (`modules/Tracker.lua:128-138`).
5. Visiting a merchant opens the shopping window beside it (`MERCHANT_SHOW`, `shop.autoOpen`).
6. ForeverDB loading fills the sources (`FDB_LOADED`).
7. An item's data arriving repaints a question-mark icon (`GET_ITEM_INFO_RECEIVED`, `ITEM_DATA_LOAD_RESULT`).
8. A zone change re-reads the nearest vendor and drops the card's kept zones.
9. Reaching a waypoint prints one line (`core/WaypointSetup.lua:99-101`).
10. Combat ends test mode and closes the flyout (`core/TradeCraft.lua:122-126`).

## 1.2 The inventory of test and sim data

Discovery by name (`git ls-files … | grep -iE '(preview|test_?mode|…|sim)'`) listed
`modules/TestMode.lua`, `tests/test_test_mode.lua`, `tests/test_database.lua` and `tests/wow_mock.lua`.
Discovery by code (`git grep` for the switches and builders) added the read paths below.

### A. Test mode

- **State:** `NS.State.testMode` (`core/State.lua:9`), session-only; `NS.IsTestMode`
  (`core/TradeCraft.lua:76`).
- **The one handler:** `NS.ToggleTestMode` (`core/TradeCraft.lua:100-119`): refuses while stood
  down through `NS.StoodDownRefusal` (`:101-102`), refuses to start in combat (`:108-112`), opens
  the Recipe tree if it was closed (`:115-116`) and announces `TEST_MODE_CHANGED` and repaints
  (`:80-85`).
- **Surfaces onto it:** the `test` verb (`settings/Slash.lua:47`), the Master-controls *Test mode*
  row (`settings/General.lua:42`, `:89-92`), the launcher's entry (`core/LauncherSetup.lua:58-59`),
  the skin picker's preview (`core/SkinSetup.lua:252-255`).
- **What ends it:** its own switch; combat (`addon:OnEnterCombat`, `core/TradeCraft.lua:122-126`);
  the stand-down (`core/TradeCraft.lua:144-145`); *Reset all settings*, through the session row
  `state.testMode` (`docs/schema.md`, session-only rows). Re-locking does not.
- **State words:** none. `/tc test` takes no argument.
- **Data sets** (all in `modules/TestMode.lua`; static literals, no `math.random`, so deterministic;
  nothing stored, `tests/test_test_mode.lua:66` "nothing is stored"):

| Set | Builder | Size | Read path |
|---|---|---|---|
| Mats bar | `BAR` (`:28-44`), `TMODE.BarModel` (`:56`) | 13 categories, 25 items, counts 1 to 32 | `NS.MatsBar.Model` (`modules/MatsBar.lua:187`), then the real lay |
| Recipe tree | `treeSample` (`:87-99`), `TMODE.TreeRoot` (`:115`), `TMODE.TreeStatus` (`:122`) | Bronze Tube ×3, 7 nodes, depth 2 | `modules/RecipeTree.lua:389`, `view:ShowNode` |
| Recipe card | `CARD` (`:132-139`), `TMODE.CardSample` (`:146`) | one card | `modules/TreeCard.lua:266-268` |
| Reagent card lists | `LISTS` (`:172-176`), `TMODE.ReagentLists` (`:186`) | Copper Ore: 1 drop, 2 nodes; Used in 2 | `modules/TreeCard.lua:270`, for **every** reagent row |
| Tracker | `TRACKER` (`:204-210`), `TMODE.Tracked` (`:214`) | 1 entry, 3 leaves | `modules/Tracker.lua:81` |
| Tooltip block | `TOOLTIP` (`:225-227`), `TMODE.TooltipLines` (`:234`) | 1 item (Mild Spices, 2678) | `modules/Tooltip.lua:202-204` |

- **Inert under test mode:** the tree's moves (`modules/TreeNav.lua:40`), the tracker's band
  controls (`modules/Tracker.lua:216`), the tracker's close mark and `/tc track`
  (`modules/Tracker.lua:390`), the mats bar's fade (`modules/MatsBar.lua:321`, by design: "Unlocked or
  in test mode it is never faded, so it can be found and placed"), the empty-bar hint
  (`modules/MatsBar.lua:483`).
- **Markers:** the Recipe tree's strip under its title bar (`modules/TreeChrome.lua:239-250`,
  `dock = "title"`, text at `modules/RecipeTree.lua:360`); the mats bar's strip docked on its anchor
  side (`modules/MatsBar.lua:422-430`, `dock = "anchor"`); the tracker's strip on its top edge
  (`modules/Tracker.lua:301-307`, `dock = "hud"`); the tooltip block's first line, "Test mode: sample
  data" (`modules/TestMode.lua:239`). Each strip shows only while test mode draws
  (`modules/MatsBar.lua:523`, `modules/RecipeTree.lua:398`, `modules/Tracker.lua:337`).
- **Not filled by test mode:** the shopping window (no `IsTestMode` read in
  `modules/ShoppingWindow.lua` or `modules/Shopping.lua`; its chrome builds a strip with no text,
  `modules/ShoppingWindow.lua:455`, `modules/TreeChrome.lua:242`); the waypoint arrow
  (`core/WaypointSetup.lua:96-104` passes `strings.SAMPLE` but nothing calls the library's
  `ShowSample`); the *Ready to craft* toast (the library's `Preview` is never called); the
  Professions-window overlays.

### B. The unlock preview

None. Unlocking the mats bar shows its drag handle over live data (`modules/MatsBar.lua:522`),
not placeholder content, so test mode is not the preview-mode exception and owes its own switch,
which it has.

### C. The simulator

None. `docs/scope.md:45`: "A simulator. Test mode is the preview; there is no Sim mode." The
roster's sim column reads `none` (`docs/audits/2026-12-08/03_EVIDENCE.md:20`). No `LibKa0s-Sim-1.0`
use, no seam, no scenario. preview-mode's simulator is a MAY.

### D. One-shot previews and showcases

The skin picker's preview is test mode itself (`core/SkinSetup.lua:252-255`). No toast preview, no
showcase, no `debug hold`.

### E. Sample people

None. The data names game content only: items and recipes by id, the NPC *Tharynn Bouden* and the
subzone *Goldshire* (`modules/TestMode.lua:226`), the creature *Kobold Tunneler*, the node *Copper
Vein*, the zones *Elwynn Forest* and *Dun Morogh* (`:173-174`). The file header says so
(`modules/TestMode.lua:10-11`). `git grep -nE '"(Sample|Mock)[a-z]'` over `core`, `modules`,
`settings`, `locales` and `defaults` finds nothing.

### F. Suites

| File | What it asserts | Red if the data stopped reaching the renderer |
|---|---|---|
| `tests/test_test_mode.lua` (13 cases, `:8` to `:246`) | the switch, combat, nothing stored; the bar sample's ids, totals, tops and order (`:53`, `:74`); the tree sample (`:104`); the recipe card (`:126`); the tracker and its strip (`:148`, `:179`); the tooltip block (`:201`); a folded tree (`:226`); the reagent card (`:246`) | yes for every surface it reads back through the frame (`:8`, `:126`, `:148`, `:246`); `:53` and `:74` read the builder alone |
| `tests/test_matsbar.lua:423-430` | the bar's sample replaces the bags and shows the strip | yes |
| `tests/test_recipe_tree.lua:400-410`, `test_tree_chrome.lua:378`, `:589`, `test_tree_reopen.lua:352`, `test_tree_nav.lua:385`, `:632`, `test_tracker.lua:537` | test mode's window, strip, side button and inert moves | yes |
| `tests/test_surface_parity.lua:112-118`, `test_launcher.lua`, `test_schema.lua:26`, `:53`, `test_slash.lua` | the surfaces onto the one handler | n/a (wiring) |
| `tests/test_skinsetup.lua` and the kit's skin-switch cases (`docs/test-cases.md:958-961`) | the picker's preview is test mode; the bar and tree repaint in test mode | yes |
| `tests/test_perf.lua:28-55`, `tests/perf.lua:197-202` | test mode under the perf harness | n/a |

No case asserts that *Reset all settings* ends test mode (`git grep RestoreAllDefaults tests`
finds only `tests/test_schema.lua:49`, which turns test mode off by hand after the reset).

### G. Smoke rows

All Results blank; every row is on the *Pending sign-off* list (`docs/smoke-tests.md:1032-1053`).

| ID | Client | What it runs |
|---|---|---|
| TEST-1 (`docs/smoke-tests.md:833-847`) | Forever | the samples on the bar, the tree, the tracker, the tooltip and the reagent card |
| COMBAT-1 (`:828-829`) | Forever | combat ends test mode; refused in combat |
| INSTALL-3 (`:53-55`) | Forever | the first-run skin picker shows the bar and the tree in test mode |
| BAR-12 (`:325-328`) | Forever | the bar's sample under its strip, after a skin switch |
| TREE row at `:155-156` | Forever | a folded tree's sample shown whole |
| LOC-1 (`:873-879`) | Forever (deDE / frFR) | TEST-1's tooltip on a translated client |

### H. Docs

`README.md:40` (usage), `docs/slash-dispatch.md:18` (the `test` verb, refused while disabled),
`docs/scope.md:24`, `:45`, `docs/debug.md:13`, `:41` (the `[Test]` tag, the `state` section),
`docs/settings-panel.md:31`, `:193`, `docs/module-map.md:14`, `:42`, `docs/testing.md:39`.

## 1.4 The client split

Forever only. Every source has one column. The Retail column does not exist (clients-§9), so no
row is `n/a` for a missing client.

**Currency of game content (Forever, `## Interface: 16001`).** Checked offline against the
addon's seed (`defaults/MatCategories_Forever.lua`, build 1.60.1.71139) and the vendored recipe
table (`libs/LibKa0s/RecipesForever.lua`, the same build):

- Every bar sample item (25 ids) is in the seed in the category the sample files it under. So are
  Tin Bar (3576, Bar), Bronze Tube (4371, Parts) and Weak Flux (2880, Parts).
- Bronze Tube (3938, `RecipesForever.lua:359`): Bronze Bar ×2 and Weak Flux ×1, as the tree sample
  has it (×3: 6 and 3). Smelt Bronze (2659, `:791`): Copper Bar ×1, Tin Bar ×1. Smelt Tin (3304):
  Tin Ore ×1. Smelt Copper (2657, `:791`): Copper Ore ×1. The tree sample matches all four.
- **Rough Copper Bomb (3923, `RecipesForever.lua:355`) does not use Copper Ore.** Its reagents are
  Linen Cloth, Copper Bar, Rough Blasting Powder and Handful of Copper Bolts. The reagent card's
  sample lists it under Copper Ore's Used in (`modules/TestMode.lua:175`). Smelt Copper is the only
  Forever recipe whose reagents include Copper Ore. This is `TS-1`.
- The recipe card's thresholds (105, 125, 145, 165; `modules/TestMode.lua:134`) are not the
  vendored data's for 3938 (yellow 105, gray 155, so green 130). They are labelled INVENTED
  (`:128-131`); see `TS-14`.
- Not checkable offline: the NPC, the creature, the node and the zones by name. TEST-1 and LOC-1
  read them in game.

## 1.5 Secret values and combat

Test mode ends when combat starts and refuses during it (`core/TradeCraft.lua:108-112`, `:122-126`),
and there is no simulator, so neither mode can show a combat-only state.

- **Secret values on Forever** (forever-quirks-§3: measured live on Forever). TradeCraft's
  combat-time reads all pass through `NS.Compat`'s guards: `Compat.IsSecret` (`core/Compat.lua:29`),
  the number, boolean, icon, name and quality readers (`:57`, `:77-79`, `:84-86`, `:317-329`, `:353`).
- **Secret cases with the kit's simulator:** `tests/test_counts.lua:29` (a secret bag count reads 0),
  `tests/test_known.lua:156`, `tests/test_prices.lua:137-153`, `tests/test_recipe_card.lua:82`,
  `:225`, `tests/test_recipe_facts.lua:64`. The mats bar's combat path reads the counts
  `test_counts` covers. None of TradeCraft's combat paths compares a geometry read from under
  `GameTooltip`: the row tooltip's width is measured on its own font string (`modules/RecipeList.lua:279-295`).
- **The combat transition:** test mode ending on combat start and refusing in combat is
  `tests/test_test_mode.lua:36` and smoke COMBAT-1.
- **The restriction model:** none. TradeCraft sends nothing; the waypoint arrow's *Share in chat* is
  the library's and is disabled under the sample (`libs/LibKa0s/WaypointArrow.lua:890-891`).

## 1.7 The baseline

Run once, output in the session scratchpad, never in the repo:

| Gate | Command | Result |
|---|---|---|
| Lint | `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` | 0 warnings / 0 errors in 127 files |
| Suite (Forever, the only client) | `KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua` | 797 passed, 0 failed, 1 skipped, 798 total |

The baseline is green, so Phase 2 does not wait on it.
