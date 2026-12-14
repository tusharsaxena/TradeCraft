# Test and sim mode re-look, 2026-12-14: the inventory

`/dev-copilot:wow-test-sim-mode-data` (dev-copilot 2.30.0), Phase 1. The **focus area** is what the
2026-12-13 issue batch added (merged 2026-12-14, `3acef02`):

- **TC-5** (`2776198`): the reagent badges on the Professions window draw money in coin icons
  (`Vendor · <coins>`), and a gathered reagent reads `Gathered · <sub> · <coins>` when Auctionator
  has a price for it (`NS.Prices.Auction`).
- **TC-39** (`d9d6ef2`, `0387ecc`, merged `c15ca64`): recipe names in the Professions window's list
  keep their difficulty color with no hover. The hover poll rechecks each decorated, visible row
  every `C.RECIPE_LIST.NAME_RECHECK` (0.25 s).
- **MIN-TC** (`155610f`, `7df2270`) and **TC-M6REV** (`46357bf`): the minimize mark and fold on the
  Shopping List, the Tracker and the floating Recipe tree.

The focus narrows the rows. The inventory and the standards check still cover the whole addon.

**Standard fetched:** `standards/STANDARDS.md` v2.132.0 (2026-12-14) from raw GitHub master. The
section files came from the same commit: preview-mode, options-ui, launcher, slash-commands, skinning,
standalone-windows, frame-layering, compat, clients, client-quirks, forever-quirks,
events-frames-taint, localization, savedvariables, library-stack, testing, automated-tests,
documentation and anti-patterns. The sibling `../WowAddonStandards` is clean at `8980ee5`, which is
`origin/master`.

**Client:** `roster_clients.py TradeCraft` prints `forever`, so the matrix has a Forever column
only (CLAUDE.md: clients-§9).

**Sim API:** not read. TradeCraft ships no simulator: `docs/scope.md:45` says "Test mode is the
preview; there is no Sim mode", and `git grep` finds no `LibKa0s-Sim-1.0` or `toggleSim` outside
`libs/`.

**Earlier answers read:** the release answer is `docs/automated-tests/20261210-234344/ANALYSIS.md`
`## Preview and simulation data`, which reads **Refreshed** and cites the 2026-12-09 pass. The last
deep re-look is `docs/test-sim/2026-12-09/`: 14 fix rows, all done (`04_PLAN.md`'s ledger) except
TS-14, which was not taken. `docs/ARCHITECTURE.md`'s `## Documented deviations` has no row on preview
or test mode.

## 1.1 What the addon draws (focus rows)

### Reagent badges (TC-5), `modules/ReagentBadges.lua`

These are our frames on Blizzard's `SchematicForm` reagent slots (`decorate`, `:205-223`). They are
not positionable and they show only while the Professions window shows a recipe. Each state is one
answer of `badgeText(kind, sub, itemID)` (`:228-239`):

- vendor with a ForeverDB price: `Vendor · <coins>` (`NS.Format.Coins`, `core/Format.lua`);
- vendor with no price: `Vendor`;
- gathered with an auction value: `Gathered · <sub> · <coins>`;
- gathered with no auction value (no Auctionator, or no scan): `Gathered · <sub>`, no placeholder;
- crafted: `Crafted`;
- width: the holder is sized after `SetText` (`:265`), so a three-coin price with a long sub
  (`Mob drop`) has to fit the slot's 180 px (BADGES-7's overlap check);
- each kind in its skin token, recolored on a skin switch (`recolor`, `:247-249`);
- the badge's hover tooltip (`detailLine`). This is older, and TC-5 did not change it.

### Recipe list names (TC-39), `modules/RecipeList.lua`

These are Blizzard's own list rows, decorated:

- the name in its difficulty band's color at init, for each of the four bands;
- a name the client recolors with no init is painted again within `NAME_RECHECK` (`recheckNames`,
  `:590-612`);
- the hovered row is left in the client's hover color by the recheck (`row ~= hovered`, `:592`);
- our own color read back a channel step off still counts as ours (`COLOR_EPS`);
- on the stand-down, every name goes back to the client's own color.

### Minimize (MIN-TC, TC-M6REV)

The fold is `NS.TreeChrome`'s `lib.Fold` (`modules/TreeChrome.lua:480-576`).

- **Shopping List** (`modules/ShoppingWindow.lua`): folded and expanded by the mark (`shop.minimized`).
  The height comes from the rows or from the fold (`setHeight`, `:451-453`). A folded window opens by
  its top edge (`place`, `:516-527`). A folded drop saves its top-left (`savePoint`, `:461-465`). It
  folds in combat.
- **Tracker** (`modules/Tracker.lua`), a HUD with a title band: folded, it lays no band and no row
  (`:294-303`), and a Track keeps it folded. Its test strip is its own `dock = "hud"` strip
  (`:354-358`), shown whenever test mode is on, folded or not (`:390`).
- **Recipe tree** (`modules/RecipeTree.lua`): the mark shows only while the window floats (`:244`).
  Docked, the window is always laid out expanded. A window test mode put up (`testShown`) is laid out
  expanded and its mark moves nothing (`:144`, `:617`). A floating window the player opened *before*
  test mode keeps its fold, because `RT.Show{quiet}` leaves `testShown` false when the window was
  already shown (`:451`).
- **Every chrome window:** folded, the test strip hides (`Chrome:ShowStrip`, `:509-511`; `onFold`,
  `:553-563`). The title text is not changed (`TC.Title`, `Chrome:SetTitle`).
- The library's debug console fold (DIAG-5) is the library's, not ours.

### States walked

- **Amount:** a folded window with zero rows and with one. The tracker with one recipe (the sample)
  and with many (live).
- **Values:** a three-coin price; a sub label up to `Mob drop`.
- **Mode:** test mode on with each window folded, expanded, test-opened, and already open when test
  mode starts; a fold while stood down (refused); folding in combat (test mode has ended by then).
- **Client:** Forever only.

### Event-driven features in the focus

- A badge repaint on `AllocationsModified`, `FDB_LOADED` and the end of a fight
  (`repaintVisible`). There is no scenario, because there is no simulator. A test-mode repaint on
  `TEST_MODE_CHANGED` does not exist yet (TS-2).
- The name recheck on the hover poll's tick. It is client-driven, so a scenario cannot play it
  (no simulator, and the recolor is the client's own).
- A Track or a bag change on a folded tracker (it stays folded). This is live, and test mode's
  tracker refuses a Track (`:443`).

## 1.2 The inventory of test and sim data

Discovery ran the command's two greps over tracked files outside `libs/`, `tests/_kit/` and `docs/`.
The 2026-12-09 inventory stands (`docs/test-sim/2026-12-09/01_INVENTORY.md`). This lists only what is
new or bears on the focus.

- **A. Test mode.** One switch, `NS.ToggleTestMode` (`core/TradeCraft.lua:78-136`), sends
  `TEST_MODE_CHANGED` (`:84`). It is reached from `/tc test`, the Master-controls row
  (`settings/General.lua:90-91`), the launcher (`core/LauncherSetup.lua:58`) and the skin picker
  (`core/SkinSetup.lua:246-249`). Combat start, *Reset all settings* and the stand-down end it. The
  data sets are all in `modules/TestMode.lua`: `BAR`, `TREE`, `CARD`, `LISTS`, `TRACKER`, `SHOP` and
  `TOOLTIP`, all static literals and all deterministic. None stores anything. **No set reaches the
  reagent badges or the recipe list:** `modules/ReagentBadges.lua` and `modules/RecipeList.lua` hold
  no `IsTestMode` read. TC-5's commit message records that choice ("TestMode has no badge preview on
  the Professions window"). `/tc test` takes no state word.
- **B. Unlock preview.** None: unlocking shows live data.
- **C. Simulator.** None (`docs/scope.md:45`).
- **D. One-shot previews.** The *Ready to craft* toast's `Toast:Preview` (`modules/Tracker.lua:493-500`),
  and the skin picker's preview, which runs test mode.
- **E. Sample people.** None. The one NPC (`Tharynn Bouden`) is game content.
- **F. Suites.**
  - `tests/test_minimize.lua` has 19 cases. Those that touch test mode are `:260` (the shopping
    list's strip hides folded and comes back expanded; it asserts nothing about a title marker) and
    `:405` (the test-opened Recipe tree lays out expanded and its mark moves nothing). No case
    covers a folded tracker under test mode, or a tree that was already open and folded when test
    mode started.
  - `tests/test_reagent_badges.lua` has TC-5's three cases (`docs/test-cases.md:235-237`). All of
    them run live; none runs under test mode.
  - `tests/test_recipe_list.lua:477` (the four bands at init), `:505` (the recheck repaints, and
    the stand-down) and `:525` (the read-back epsilon). No case pins the recheck leaving the hovered
    row alone.
  - `tests/test_test_mode.lua` is untouched by the batch.
- **G. Smoke rows.** BADGES-7 (`docs/smoke-tests.md:865`, Result blank); ROWS-19 (`:820`, passed
  2026-12-14); SHOP-17 (`:1110`), TRACK-10 (`:1160`) and TREE-34 (`:279`), all blank, none with a
  test-mode step; TEST-1 to TEST-5 (`:905-960`), none with a fold or badge step.
- **H. Docs.** `README.md:107` (the test mode paragraph names the samples but no badge or fold),
  `docs/data-flow.md` (the test mode paragraph), `docs/testing.md`'s `test_minimize` and
  `test_reagent_badges` rows, and the smoke index row `TEST-1..5`.

## 1.4 The client split

Forever only, with no Retail column. TS-2's sample prices name no game content: the badge's item is
the real slot's. So no id needs a currency check.

## 1.5 Secret values and combat

- WoW Forever has no secret values (forever-quirks), so no column is needed.
- Test mode ends at `PLAYER_REGEN_DISABLED` and refuses in combat. A fold in combat is live-only:
  `test_minimize.lua:248` covers it, and so does SHOP-17.
- In combat, the badges defer the ForeverDB load (`ensureSources`). This is older, and K plus
  BADGES-2 cover it. Test mode cannot reach this state.

## 1.7 The baseline

Run on `feat/2026-12-14-test-sim` at `3acef02`, output in the scratchpad:

- `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua`: **850 passed, 0 failed, 1 skipped**
  (851).
- `ka0s-bounded luacheck .`: **0 warnings / 0 errors** in 129 files.
- `python3 tools/seeds/test_matcats.py`: 11 tests OK.

The gate is green, so Phase 2 does not wait on it.
