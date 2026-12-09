# Test and sim mode re-look, 2026-12-09: the fix list

Phase 2a. Every row is a gap from `02_COVERAGE.md`, ranked P1 (wrong or unsafe), P2 (a player-visible
gap), P3 (depth). Every row applies to **Forever**, the only client. Nothing here is executed until
the fix list is approved; files 01 to 03 freeze at approval.

## P1: wrong or unsafe

### TS-1. Every reagent row's card shows Copper Ore's lists, and one of its recipes does not use Copper Ore

- **Closes:** RG-1, RG-3 (both drawn today, wrongly).
- **Evidence:** `modules/TreeCard.lua:270` hands `NS.TestMode.ReagentLists()` to whichever reagent row
  is selected, and `TMODE.ReagentLists` (`modules/TestMode.lua:186-198`) answers Copper Ore's lists
  (`itemID = 2770`). So Bronze Bar, Copper Bar, Tin Bar, Tin Ore and Weak Flux each head a card listing
  a Kobold Tunneler and two Copper Veins; TEST-1 records exactly that as the expected result
  (`docs/smoke-tests.md:841-844`, "Click Tin Bar → … two Copper Veins"). And the Used in list puts
  Rough Copper Bomb (3923) under Copper Ore (`modules/TestMode.lua:175`), but its reagents in the
  vendored Forever table are Linen Cloth, Copper Bar, Rough Blasting Powder and Handful of Copper Bolts
  (`libs/LibKa0s/RecipesForever.lua:355`). A *fidelity* break and a *currency* error
  (preview-mode, *Kept current at every release*).
- **Fix kind:** data, plus one line of read path.
- **Fix:** `TMODE.ReagentLists(itemID)` answers a list set per sample reagent, or empty lists for a
  reagent with none: Copper Ore (a drop and two veins; Used in Smelt Copper, 2657, known); Copper Bar
  (Crafted: Smelt Copper; Used in Smelt Bronze, 2659, known, and Rough Copper Bomb, 3923, not learned:
  both use 2840 in `RecipesForever.lua:355`, `:791`); Tin Ore (a Tin Vein; Used in Smelt Tin, 3304);
  Tin Bar (Crafted: Smelt Tin; Used in Smelt Bronze); Bronze Bar (Crafted: Smelt Bronze; Used in Bronze
  Tube, 3938); Weak Flux (Used in Bronze Tube; no Sources rows, the vendor's name not being
  checkable offline). `TreeCard.lua:270` passes `node.itemID`. Every chance stays INVENTED.
- **Files:** `modules/TestMode.lua`, `modules/TreeCard.lua`, `tests/test_test_mode.lua`,
  `docs/smoke-tests.md`, `docs/module-map.md` (the `ReagentLists` signature).
- **Characterization tests:**
  - `test mode: each reagent row's card lists that reagent's own sample sources and recipes`.
    Selects the Tin Bar row and asserts its Sources tab carries no Copper Vein and its Used in reads
    Smelt Bronze. Red today: Tin Bar's card lists Copper Veins.
  - `test mode: every sample Used in recipe takes the item it is listed under`. Walks each sample
    list and asserts `NS.Recipes` lists the item among that recipe's reagents. It runs on the
    Forever mock tables (`tests/_kit/mock_recipes.lua`), so where the kit lacks a sample recipe it
    asserts against a table the case states, drawn from `RecipesForever.lua`. Red today: 3923
    under 2770.
- **Test churn:** `tests/test_test_mode.lua:246` (its `count` 3 and `count` 2 assertions move with
  the per-item lists).
- **Smoke owed:** TEST-1 rewritten (the Tin Bar step lists Tin Bar's own sample; Copper Ore's row lists
  the veins). Results are already blank.

### TS-2. Smoke LOC-1 checks two recipe names the tooltip sample no longer draws

- **Closes:** a fidelity break in the smoke rows (no matrix cell: the step drives a vanished element).
- **Evidence:** LOC-1 (`docs/smoke-tests.md:876-878`) asks the tester to read "the two recipe names
  (Herb Baked Egg, Goretusk Liver Pie)" in TEST-1's tooltip. The sample block has carried no recipe
  names since the window redo's R3 (`modules/TestMode.lua:223-224`, `:238-243`: the marker, the
  vendor line and *Used in 7 of your recipes*).
- **Fix kind:** smoke.
- **Fix:** rewrite LOC-1's TEST-1 step to what the block draws: the marker and *Used in* lines through
  the locale table, the vendor and Goldshire English by design. Results stay blank.
- **Files:** `docs/smoke-tests.md`.
- **Characterization test:** none (a doc row). `tests/test_docs.lua` is not touched.
- **Smoke owed:** LOC-1 (rewritten, blank).

## P2: player-visible gaps

### TS-5. The shopping window is never in test mode

- **Closes:** SW-1, SW-3 (to V).
- **Evidence:** a window the player places (`char.shopPoint`, title-bar drag,
  `docs/ARCHITECTURE.md` surface classification) with no `IsTestMode` read in
  `modules/ShoppingWindow.lua` or `modules/Shopping.lua`. Its chrome already builds a strip
  (`modules/TreeChrome.lua:239-250`) with empty text (`modules/ShoppingWindow.lua:455`, no
  `testText`). preview-mode's first MUST names "a window or popup the player places".
- **Fix kind:** data plus state.
- **Fix:** test mode opens the shopping window, if it is closed, on a sample list in the window's
  own row shape: Weak Flux ×3 at 2c for Bronze Tube, the tree sample's vendor leaf. The strip text
  comes from `testText`. Buy, Later and the row controls do nothing under test mode, as the tree's
  moves do. Ending test mode closes a window test mode opened, as `endTestMode` does for the tree
  (`core/TradeCraft.lua:88-95`). `char.shopping` is never read or written.
- **Files:** `modules/TestMode.lua` (`TMODE.ShopRows`), `modules/ShoppingWindow.lua`,
  `core/TradeCraft.lua`, `locales/enUS.lua`, `tests/test_test_mode.lua`, `docs/smoke-tests.md`,
  `README.md:40`, `docs/module-map.md`.
- **Characterization test:** `test mode: the shopping window opens on its sample list under its
  strip, buys nothing, and off takes it down`. Red today: the window does not show.
- **Smoke owed:** a new `TEST-2` (the window, its strip, Buy inert, dragging it, the end).

### TS-6. The waypoint arrow's sample is never shown

- **Closes:** WA-1 (to V).
- **Evidence:** the arrow is a HUD display the player drags (the library's `SetPosition`, `lock`).
  `core/WaypointSetup.lua:96-104` hands the library `strings.SAMPLE` but nothing calls
  `ShowSample` (`libs/LibKa0s/WaypointArrow.lua:1088-1096`; `docs/api/WaypointArrow/version-3.3-docs.md:296`).
  The library's sample draws no strip of its own (no `TestStrip` in `WaypointArrow.lua`), so a host
  that shows the sample owes the strip itself (preview-mode, *Where the strip sits*; anti-pattern
  #97).
- **Fix kind:** state.
- **Fix:** test mode calls `NS.Waypoint` to build the arrow and `ShowSample()` when `waypoint.arrow` is
  on, and `HideSample()` at its end; `onSampleClear` ends test mode. A `TestStrip` with `dock = "hud"`
  on `arrow:Frame()` (public, `WaypointArrow.lua:1233`) shows while the sample does. A real target
  waits under the sample (the library's contract).
- **Files:** `core/WaypointSetup.lua`, `core/TradeCraft.lua`, `locales/enUS.lua`,
  `tests/test_waypoint.lua` or `tests/test_test_mode.lua`, `docs/smoke-tests.md`, `README.md:40`.
- **Characterization test:** `test mode: the waypoint arrow shows its sample under a strip, and off
  hides it, a real target waiting under it`. Red today: `SampleShown()` is false.
- **Smoke owed:** a new `TEST-3`.
- **Upstream:** the library's sample could carry its own strip. Recorded as a gap row, outside this
  repo. This fix does not wait on it.

### TS-3. The bar's sample ignores the player's category order

- **Closes:** MB-7 (to V).
- **Evidence:** `NS.MatsBar.Model` returns the sample before `MB.Order` is read
  (`modules/MatsBar.lua:187`), and `BAR` is fixed in the default order (`modules/TestMode.lua:26-44`).
  A player who reorders categories on the Order tab sees the default order again in test mode.
- **Fix kind:** data (read path).
- **Fix:** `TMODE.BarModel()` lays its categories in `NS.MatsBar.Order()`'s order and skips the keys
  it holds no sample for.
- **Files:** `modules/TestMode.lua`, `tests/test_test_mode.lua`.
- **Characterization test:** `test mode: the bar sample follows bar.order`. Moves Cloth first through
  `NS.MatsBar.MoveCategoryTo` and asserts the model's first key is Cloth. Red today.
- **Test churn:** `tests/test_test_mode.lua:74`. The default order still holds under the default
  setting, so only its title changes.
- **Smoke owed:** a line on TEST-1 (reorder, then `/tc test`).

### TS-4. The bar's sample shows no grayed Always show mat and never overflows a flyout

- **Closes:** MB-5, MB-8 (to V).
- **Evidence:** no sample category holds more than 4 mats (`modules/TestMode.lua:29-43`), so the
  flyout never passes `flyColumnMax` (6) into rows of `flyCols`. No sample item is at 0 and grayed,
  the state `bar.always` draws (`modules/MatsBar.lua:150-160`).
- **Fix kind:** data.
- **Fix:** Herb grows to seven mats with Briarthorn (2450), Swiftthistle (2452) and Bruiseweed (2453),
  all Herb in `defaults/MatCategories_Forever.lua`. One more Herb, Stranglekelp (3820), is at 0 and
  `grayed`, as `MB.Model`'s live items are. The sample is tuned to the default `flyColumnMax` of 6.
- **Files:** `modules/TestMode.lua`, `tests/test_test_mode.lua`, `docs/smoke-tests.md` (TEST-1's
  Herb total).
- **Characterization test:** `test mode: the Herb flyout overflows into rows and shows a grayed mat at
  0`. Red today: Herb has four items and none is grayed.
- **Test churn:** `tests/test_test_mode.lua:53` (totals and tops), TEST-1's "Herb 34".
- **Smoke owed:** TEST-1 updated.

### TS-7. The *Ready to craft* toast has no preview

- **Closes:** TK-6 (to V); event-driven feature 4.
- **Evidence:** the toast (`modules/Tracker.lua:87-106`) shows only on a tracked recipe's edge into
  craftable. The library's `Toast:Preview` (`libs/LibKa0s/Toast.lua:668-675`,
  `docs/api/Toast/version-5-docs.md:150`) is never called.
- **Fix kind:** state.
- **Fix:** turning test mode on previews the toast once with the tracker sample's recipe (Bronze
  Tube ×3), when `tracker.toast` is on. Its line carries the test marker: a toast is neither a window
  nor a HUD display, so preview-mode lets the host pick the marker form. Ending test mode removes
  `Toast.PREVIEW`.
- **Files:** `modules/Tracker.lua`, `core/TradeCraft.lua`, `locales/enUS.lua`,
  `tests/test_tracker.lua` or `tests/test_test_mode.lua`, `docs/smoke-tests.md`.
- **Characterization test:** `test mode: the Ready to craft toast previews once with a test marker,
  and off removes it`. Red today: `toast:Current()` is nil.
- **Smoke owed:** a line on TEST-1.

## P3: depth

### TS-8. The tooltip sample shows the vendor block only

- **Closes:** TT-2 (to V for gathered and crafted).
- **Fix kind:** data. Two more `TOOLTIP` entries (`modules/TestMode.lua:225-227`): Copper Ore (2770, a
  gathered block in `tc.badgeGathered`) and Copper Bar (2840, a crafted block in `tc.badgeCrafted`),
  both in the tree sample, so a player hovering the bar's Ore and Bar slots sees each badge color.
- **Files:** `modules/TestMode.lua`, `tests/test_test_mode.lua`, `docs/smoke-tests.md` (TEST-1),
  `README.md:40`.
- **Characterization test:** `test mode: the gathered and crafted sample items' tooltip blocks carry
  their badge tokens`. Red today: `TooltipLines(2770)` is nil.
- **Smoke owed:** TEST-1 line.

### TS-9. No sample and no case for a four-digit count

- **Closes:** MB-12 (to V).
- **Evidence:** the slot count is a raw `tostring(n)` (`modules/MatsBarSlot.lua:494`); the largest sample
  total is 40.
- **Fix kind:** data. Linen Cloth to 1208, so Cloth's button reads 1216 at the default 46 px icon
  size and the player can judge the count's fit at the smallest size.
- **Files:** `modules/TestMode.lua`, `tests/test_test_mode.lua`, `docs/smoke-tests.md` (TEST-1).
- **Characterization test:** `test mode: a four-digit category total reaches the button's count`.
  Red today: no count above 40.
- **Smoke owed:** TEST-1 line (the 1216 at the Mats bar page's smallest Icon size).

### TS-10. Every sample mat is common quality

- **Closes:** MB-14 (to V).
- **Fix kind:** data. Lesser Magic Essence (10938, Enchant in the seed, uncommon) joins Enchant beside
  Strange Dust, so *Slot border: quality* draws two colors.
- **Files:** `modules/TestMode.lua`, `tests/test_test_mode.lua`.
- **Characterization test:** folded into TS-4's case: the Enchant category holds 10938.
- **Smoke owed:** a BAR-21 or TEST-1 line (quality edges under test mode). The quality is read in game.

### TS-11. No case pins *Reset all settings* ending test mode

- **Closes:** a preview-mode lifetime rule with no case (`02_COVERAGE.md`, the standards check).
- **Fix kind:** suite-only.
- **Characterization test:** `test mode: Reset all settings ends it`. Turns test mode on, runs
  `NS.Helpers.RestoreAllDefaults()` with the first-run picker kept quiet (`pickerSeen` true, as
  `tests/test_schema.lua:51` does), and asserts `NS.IsTestMode()` is false and the samples are gone.
  If the case passes on first run, that is expected: it pins behavior the code already has (testing-§13).
- **Files:** `tests/test_test_mode.lua`.
- **Smoke owed:** none.

### TS-12. Docs that over- or under-state test mode

- **Fix kind:** doc. `README.md:40` says each surface shows "under an amber band", but the tooltip's
  marker is a line, not a band (`modules/TestMode.lua:239`). `docs/testing.md:39`'s `test_test_mode`
  row grows with TS-1, TS-3 to TS-11. In Phase 2, `docs/test-sim/` is registered once in
  `docs/ARCHITECTURE.md`'s Documentation map as a repo-own frozen store.
- **Files:** `README.md`, `docs/testing.md`, `docs/ARCHITECTURE.md`, `docs/test-cases.md` and the badge
  (regenerated if the count moves).

### TS-13. The reagent sample's zone names are English literals

- **Fix kind:** data. *Elwynn Forest* and *Dun Morogh* (`modules/TestMode.lua:173-174`) have map names
  the client can give in its own language (`Compat.MapName`, `core/Compat.lua:541`). Read them by
  uiMapID with the English kept as the fallback (localization-§4). The uiMapIDs on Forever are not
  checkable offline, so LOC-1 reads them in game.
- **Files:** `modules/TestMode.lua`, `tests/test_test_mode.lua`, `docs/smoke-tests.md` (LOC-1).
- **Characterization test:** `test mode: the reagent sample's zones are the client's map names`. Red
  today: a stubbed `Compat.MapName` is never asked.

### TS-14. The recipe card's invented thresholds disagree with the data for the same recipe

- **Evidence:** `CARD.thresholds` 105, 125, 145, 165 (`modules/TestMode.lua:134`), where
  `RecipesForever.lua:359` gives Bronze Tube yellow 105, gray 155 (so green 130). Labelled INVENTED
  (`:128-131`), and the mockup's.
- **Recommendation:** do not take. The values are honest about being invented, and a player sees
  Bronze Tube's real thresholds only on a character with Engineering. Listed so the choice is on
  record.

## Side findings (reported, left alone)

- **The tracker's strip has no end mark.** The tree's and the bar's strips take `onEnd` (end test
  mode from the strip, `modules/TreeChrome.lua:244`, `modules/MatsBar.lua:427`); the tracker's does
  not (`modules/Tracker.lua:303-306`). A player can end test mode from two of the three strips. A
  consistency defect, not a coverage gap: `/dev-copilot:review`'s to judge.

## Upstream items

- **LibKa0s-WaypointArrow-1.0's sample carries no test marker.** Every host that calls
  `ShowSample` owes its own strip on `arrow:Frame()`. Recorded in the run's gaps file. TS-6 adds the
  host strip, so it does not wait on this.

## Deferred carry-overs

None: this is the first `docs/test-sim/` bundle, and the last release answer deferred nothing
(`docs/automated-tests/20261204-212117/ANALYSIS.md`).

## Trade-offs

- **One data set against many states.** `/tc test` takes no state word, and adding one costs a
  slash row, help text and a locale key per state. Recommended: keep one default view and grow it
  where a state is cheap to show (TS-4, TS-8, TS-9, TS-10). No state word. Two things stay out of
  the default view: the empty states (MB-10, SW-2, RG-4) and the tree's rarer notes (RT-2 to RT-4).
  Those are K plus a smoke row.
- **Overflow without noise.** TS-4's seven Herbs overflow at the default `flyColumnMax` of 6 and
  stay one flyout. TS-9's count is tuned to the default 46 px icon and is meant to be judged at the
  page's smallest size.
- **Determinism.** Every set stays a static literal; nothing new draws on `math.random`.
- **A scenario against a suite case.** There is no simulator to add scenarios to, and adopting
  `LibKa0s-Sim-1.0` is outside a data re-look (`docs/scope.md:45`). Event-driven features stay K,
  and the toast preview (TS-7) gives the one a player most wants to see a visible form.
- **Per-client.** Forever only. No gate is needed, and every new id is checked against the Forever
  seed or the Forever recipe table.
- **Test churn.** `tests/test_test_mode.lua:53` (TS-4, TS-9, TS-10), `:74` (TS-3), `:246` (TS-1),
  and TEST-1's numbers. No other case reads the sample's exact rows.
