# Test and sim mode re-look, 2026-12-14: the fix list

Phase 2a. Each row closes a gap from `02_COVERAGE.md`, ranked P1 (wrong or unsafe), P2 (a
player-visible gap) and P3 (depth). Every row applies to **Forever**, the only client.

## Owner approval

The owner's instruction (2026-12-14, in the run that launched this pass): **"add test mode/sim mode
data for all the new features you added - e.g. in Abosbrtracker, should add sim mode data for the new
heal absorbs"**.

Under that instruction this list is approved as follows:

- every P1 row;
- every P2 or P3 row that closes a gap on one of the 2026-12-13 batch's features (TC-5's badges in
  coins and the gathered auction value, TC-39's name colors, and the MIN-TC fold);
- rows about older features are **DEFERRED** for the owner to choose later.

There was no one to ask during the run, so the open decisions below are Claude's calls, recorded
under *Claude's calls*.

| ID | Priority | Status |
|---|---|---|
| TS-1 | P1 | **APPROVED** |
| TS-2 | P2 | **APPROVED** |
| TS-3 | P3 | **APPROVED** |
| TS-4 | P3 | **APPROVED** |
| TS-5 | P3 | **APPROVED** |
| TS-6 | P3 | **DEFERRED** (an older feature) |
| TS-7 | — | **DEFERRED** (carry-over: 2026-12-09's TS-14, not taken) |

## P1: wrong or unsafe

### TS-1. A folded window in test mode carries no marker

- **Closes:** MN-2, MN-7, MN-11.
- **Evidence:**
  - When folded, `Chrome:ShowStrip` and `onFold` hide the strip (`modules/TreeChrome.lua:509-511`,
    `:553-563`). Nothing puts the mode word in the title: `TC.Title` and `Chrome:SetTitle` set only
    `TradeCraft - <name>`.
  - The Shopping List opens folded in test mode whenever `shop.minimized` is on
    (`ShoppingWindow.lua:543-544`). It is a window test mode itself puts on screen.
  - A floating Recipe tree that was already shown and folded when test mode started keeps its fold,
    because `RT.Show{quiet}` leaves `testShown` false for a shown window (`RecipeTree.lua:451`,
    `:144`).
  - `tests/test_minimize.lua:260` pins only that the strip hides.
  - The rule is preview-mode, *Where the strip sits*: "A minimized window keeps a marker". The
    marker bullet adds that a surface the test mode puts on screen owes the marker in every layout.
    This is anti-pattern #97.
- **Fix kind:** standard finding, plus a held state (the title's mode word).
- **Fix:** in `NS.TreeChrome`, the chrome remembers the test-mode state `ShowStrip` is handed.
  - While the window is folded and test mode is on, the title reads `TEST · TradeCraft - <name>`:
    `L["%s · %s"]` with a new `L["TEST"]` key, the mode word leading.
  - Expanded, or with test mode off, the plain title comes back. That keeps one marker per mode on
    screen.
  - Every fold, every expand and `ShowStrip` re-lay it, so ending test mode while folded restores
    the plain title and leaves the window folded.
  - The tracker (`BuildHud`) is untouched, because its HUD strip stays (TS-3).
- **Files:** `modules/TreeChrome.lua`, `locales/enUS.lua`, `tests/test_minimize.lua`,
  `docs/smoke-tests.md`, `docs/module-map.md` (the chrome's line).
- **Characterization tests:**
  - `minimize: a folded shopping list in test mode reads TEST in its title; expanded the strip
    returns and the title is plain`. This extends `:260`. Red today: the folded title has no `TEST`.
  - `minimize: a floating Recipe tree already folded when test mode starts reads TEST in its title,
    and test mode's end gives back the plain title, still folded`. Red today: the title is plain
    and the strip is hidden.
- **Test churn:** `tests/test_minimize.lua:260` gains the title assertions, under the same title.
- **Smoke owed:** a new **TEST-6** (*A folded window keeps its marker*), Results blank.

## P2: player-visible gaps

### TS-2. Test mode draws none of the reagent badges' new states

- **Closes:** BD-1, BD-3, BD-5 and BD-6, all to V.
- **Evidence:**
  - `modules/ReagentBadges.lua` has no `IsTestMode` read. `badgeText` (`:228-239`) reads only live
    ForeverDB (`Classify:Sources`) and Auctionator (`NS.Prices.Auction`).
  - TC-5's commit `2776198` records "TestMode has no badge preview on the Professions window".
  - Without Auctionator scanned, a player can never see `Gathered · <sub> · <coins>` or the
    three-coin width that BADGES-7 asks about.
  - Rule: preview-mode, *Kept current at every release*, Coverage.
- **Fix kind:** data plus state.
- **Fix:**
  - `NS.TestMode.BadgePrice(kind)` answers fixed, INVENTED prices: **12345 c (1g 23s 45c)** for a
    gathered reagent's auction value and **250 c (2s 50c)** for a vendor's. They are constants, so
    the set is deterministic.
  - While test mode is on, `badgeText` takes the price from there in place of
    `NS.Prices.Auction` or the vendor's price, so every gathered and vendor badge draws its coins.
  - Every badge then leads with the inline tag, `TEST · Gathered · Mining · 1g 23s 45c`
    (`L["%s · %s"]` with the `L["TEST"]` key that TS-1 adds). That is preview-mode's marker for a
    panel inside another frame.
  - The badges repaint on `TEST_MODE_CHANGED`: a subscriber calls `repaintVisible`
    (`ReagentBadges.lua:418`), so the badges change as the mode starts and ends.
  - The kind and sub stay the real slot's (`NS.Classify:Primary`). No id is invented, no Auctionator
    or ForeverDB read is made for the sample price, and nothing is stored.
  - The detail tooltip stays live.
- **Files:** `modules/TestMode.lua`, `modules/ReagentBadges.lua`, `locales/enUS.lua`,
  `tests/test_reagent_badges.lua`, `docs/smoke-tests.md`, `docs/module-map.md`, `docs/data-flow.md`.
- **Characterization test:** `reagent badges: test mode tags every badge TEST and prices gathered
  and vendor reagents with the sample coins, with no Auctionator read; off repaints them live`.
  Red today: the gathered badge reads `Gathered · Mining` with no coins and no tag.
- **Smoke owed:** a new **TEST-7** (*The reagent badges in test mode*), Results blank. It includes
  the BADGES-7 width check at the sample's three coins.

## P3: depth

### TS-3. No case pins the folded tracker keeping its test strip

- **Closes:** MN-5. It stays V and gains a K.
- **Evidence:** `modules/Tracker.lua:390` shows the strip folded or not, and nothing tests it. A
  later change that folded the strip away, the way the chrome does, would leave the folded tracker
  unmarked with no red case.
- **Fix kind:** suite-only, plus a smoke line.
- **Characterization test:** `minimize: a folded tracker in test mode keeps its HUD strip on its top
  edge, and its title stays plain`. This pins existing behavior, so it is expected to pass on first
  run (testing-§13). Its `-- red under:` names the strip folded away.
- **Files:** `tests/test_minimize.lua`.
- **Smoke owed:** a line on TEST-6 (the folded tracker keeps its amber band).

### TS-4. No case pins the name recheck leaving the hovered row alone

- **Closes:** RN-3, to K.
- **Evidence:** `recheckNames` skips `row == hovered` (`modules/RecipeList.lua:592`). The TC-39 cases
  (`tests/test_recipe_list.lua:505`, `:525`) never hover a row during a recheck.
- **Fix kind:** suite-only.
- **Characterization test:** `recipe list: the name recheck leaves the hovered row in the client's
  hover color and repaints the others (TC-39)`. It hovers one row and recolors it and a second row
  (a green band) to the client's color, ticks past `NAME_RECHECK`, and asserts the hovered row kept
  the client's color and the other is green again. Expected to pass on first run. Its `-- red
  under:` names a recheck that repaints the hovered row.
- **Files:** `tests/test_recipe_list.lua`.
- **Smoke owed:** none. ROWS-19 already hovers a row, and it passed on 2026-12-14.

### TS-5. Docs for the new test-mode coverage

- **Fix kind:** doc.
- **Fix:**
  - `README.md:107`: the test mode paragraph names the reagent badges' sample prices and the folded
    windows' `TEST` title.
  - `docs/data-flow.md`'s test mode paragraph.
  - `docs/testing.md`'s rows for `test_minimize`, `test_reagent_badges` and `test_recipe_list`.
  - The smoke index row `TEST-1..5` becomes `TEST-1..7`.
  - `docs/test-cases.md` and the README badge are regenerated, since the case count moves.
  - `docs/test-sim/` is already registered in `docs/ARCHITECTURE.md`'s frozen-store list (2026-12-09
    TS-12), so nothing is added there.
- **Files:** `README.md`, `docs/data-flow.md`, `docs/testing.md`, `docs/smoke-tests.md`,
  `docs/test-cases.md`.

### TS-6. DEFERRED: the Recipe tree's and tooltip's vendor price are plain text, not coins (an older feature)

- **Evidence:** the live `TreeModel.lua:120`, `Tooltip.lua:78` and `:140` and `TreeView.lua:192` draw
  `NS.Format.Money`, and so do the tree and tooltip samples (`TestMode.lua:121`, `:312`). The
  samples match their renderers, so there is no fidelity break.
- **Why deferred:** TC-5 scoped coins to the badges and left these as consistency follow-ups (its
  commit message). Changing a renderer is not a test-sim fix. If the owner moves those renderers to
  `Format.Coins`, the two sample lines follow in the same change.

### TS-7. DEFERRED carry-over: 2026-12-09's TS-14, the card sample's invented thresholds

- **Why deferred:** it was not taken on 2026-12-09 (`docs/test-sim/2026-12-09/04_PLAN.md`, *Rows left
  for later*), and the reason stands. The older empty states (MB-10, SW-2, RG-4) and the tree's
  rarer notes (RT-2 to RT-4) also stay K plus a smoke row, under that bundle's trade-off of no state
  word.

## Claude's calls (the open decisions)

- **The mode word is `TEST`,** one new locale key (`L["TEST"]`), shared by TS-1's folded title and
  TS-2's badge tag. It is the tag word preview-mode names for toasts and handles. It **leads**
  (`TEST · …`), because the Shopping List's and the tracker's titles are fitted left of their marks
  (`SetTitleFit`). A trailing word would be the first thing truncated.
- **No new state word.** `/tc test` still takes none. TS-2's prices show whenever the Professions
  window is open in test mode, and the fold is the player's own mark. Neither needs a held state.
- **TS-2 prices every gathered and vendor badge.** A fixed three-coin auction value exercises
  BADGES-7's width check at once. The no-price states (BD-2, BD-4) stay what the player sees live
  without Auctionator or ForeverDB, with K behind them.
- **TS-2 leaves the detail tooltip live.** Its source line is ForeverDB's, and the sample invents no
  NPC or node.
- **TS-1 lives in `NS.TreeChrome`,** so every chrome window gets it at once. The tracker's HUD keeps
  its strip.
- **No scenario.** There is no simulator (`docs/scope.md:45`), and adopting one is outside a data
  re-look.

## Side findings (reported, left alone)

- **The Shopping List's minimize mark under test mode writes `shop.minimized`.** It is a profile row,
  so the player's real list opens folded once test mode ends. The test-opened Recipe tree's mark
  moves nothing (`RecipeTree.lua:617`), so the two disagree. A real choice the player makes is not
  unsafe, but it is a consistency question for `/dev-copilot:review` or the owner.
- **The tracker's strip still has no end mark** (2026-12-09's side finding, unchanged).

## Upstream items

- **LibKa0s-Widgets-1.0's `Fold` carries no test-mode marker.** Every host writes its own mode word
  for a folded title: ItemSearch IS-M6REV, LootHistory MIN-LH, BankLedger MIN-BL, CharacterLedger
  MIN-CL, CombatTrail MIN-CT, DropWatcher MIN-DW, and now TS-1. A `testWord` or `marker` option on
  `lib.Fold`, or on the strip, that swaps the strip for a title word while folded would let hosts
  drop their copies. Check for an existing LibKa0s issue before filing one. TS-1 does not wait on it.

## Trade-offs

- **One data set against many states.** There is no state word (above). TS-2's sample shows the
  priced states at once, and the unpriced ones stay live.
- **Overflow without noise.** TS-2's 1g 23s 45c is tuned to the longest common badge, `Gathered ·
  Mob drop · <three coins>`, inside the slot's 180 px, so BADGES-7's overlap check can be read in
  test mode. With the `TEST ·` tag the badge runs about 30 px wider. TEST-7 records whether it still
  clears the name above it. If it does not, the finding goes back to `/dev-copilot:review` as a
  render question, not a data one.
- **Determinism.** Every new value is a constant.
- **A scenario against a suite case.** There is no simulator. TS-3 and TS-4 are cheap cases on edge
  paths.
- **Per-client.** Forever only, so no gate is needed.
- **Test churn.** `tests/test_minimize.lua:260` gains assertions (TS-1). TS-2 changes no existing
  badge case: each one runs with test mode off.
