# Test and sim mode re-look, 2026-12-16: the fix list

This is Phase 2a. Each row closes a gap from `02_COVERAGE.md`, ranked P1 (wrong or unsafe), P2 (a
player-visible gap) and P3 (depth). Every row applies to **Forever**, the only client.

## Owner approval

The owner's instruction (2026-12-16, in the run that launched this pass) reads: **"update test/sim
mode data (we'll be releasing changes soon) for all addons that support it"**.

The release carries everything on `master` since `2.0.0-release`. Under that instruction this list is
approved as follows:

- every P1 row;
- every P2 or P3 row that closes a gap on a feature changed since `2.0.0-release`: test-mode data, a
  held state word, a scenario or step, a characterization case, a smoke row or a doc line;
- rows only about older, unchanged features are **DEFERRED** for the owner.

There was no one to ask during the run, so the open decisions are Claude's calls, recorded below
under *Claude's calls*.

| ID | Priority | Feature | Status |
|---|---|---|---|
| TS-1 | P1 | R9-TC4 chooser | **APPROVED** |
| TS-2 | P2 | R8-TC2 reagent header | **APPROVED** |
| TS-3 | P2 | R8-TC1 tooltip AH | **APPROVED** |
| TS-4 | P3 | R8-TC3 waypoint provider | **APPROVED** |
| TS-5 | P3 | FF-2 fade | **APPROVED** |
| TS-6 | P3 | R8-TC1 AH (TEST-7) | **APPROVED** |
| TS-7 | P3 | docs for TS-1 to TS-6 | **APPROVED** |
| TS-8 | — | carry-over: 2026-12-14 TS-6 | **DEFERRED** (an older feature) |
| TS-9 | — | carry-over: 2026-12-09 TS-14 | **DEFERRED** (an older feature) |

## P1: wrong or unsafe

### TS-1. The chooser's card previews carry no marker

- **Closes:** CH-1.
- **Evidence:**
  - `modules/ProfessionChooser.lua:36-45` (`SAMPLES`) and `:73-140` draw four synthetic recipe rows
    on each card, every time the chooser shows. TradeCraft's card has invented profits of 4520, 1830,
    -240 and 980 copper, painted by the recipe list's own painter.
  - The window is built by `TreeChrome.BuildHud` (`:187`), which has a title band and no test strip.
    Nothing on it says that the rows are samples.
  - `tests/test_profession_choice.lua:286` asserts the rows and no marker.
  - **Rule:** preview-mode, the marker bullet ("every other preview that draws placeholder or
    synthetic data on a display") and *Where the strip sits*, "A preview that is not the test mode
    wears the test strip". The rule binds from the first release after v2.129.0. This is
    anti-pattern #97.
- **Fix kind:** standard finding.
- **Fix:**
  - The chooser carries `LibKa0s-Widgets-1.0`'s `TestStrip` (`kind = "test"`, amber) docked under
    its title band (`dock = "title"`), shown whenever the chooser shows. Its text is a new key,
    `L["PREVIEW: the cards show sample recipes, not yours."]`.
  - The body moves down by the strip's height, so that nothing is covered.
  - The strip has no end mark. Ending the preview would mean closing the chooser, and its × already
    does that (Claude's calls).
  - The strip is recolored on a skin switch, as every strip is.
- **Files:** `modules/ProfessionChooser.lua`, `core/Constants.lua` (`C.CHOOSER`'s height, if the
  window grows), `locales/enUS.lua`, `tests/test_profession_choice.lua`, `docs/smoke-tests.md`,
  `docs/module-map.md`.
- **Characterization test:** `chooser: the card previews sit under an amber PREVIEW strip under the
  title band, and nothing is covered`.
  - **Red today:** there is no strip.
  - **Assertions:** the strip shows while the chooser shows; it is anchored under the title band;
    the body's top is below the strip.
- **Test churn:** `test_profession_choice:286` is unchanged.
- **Smoke owed:** a new **CHOOSE-9** (*The chooser says its rows are samples*), with the Results
  blank. It also records that the four rows read their item names and icons (Elixir of the Mongoose,
  Elixir of Giants, Elixir of Superior Defense, Elixir of Brute Force), which is CH-2's in-game read.

## P2: player-visible gaps

### TS-2. Test mode's vendor reagent header contradicts its own row

- **Closes:** HD-2.
- **Evidence:**
  - `modules/TreeCard.lua:281` builds the static view's reagent header with `{ sample = true }`.
  - `modules/Prices.lua:96-99` then prices a vendor node with `NS.TestMode.BadgePrice("vendor")`
    (250 copper).
  - The sample tree's Weak Flux carries its own `price = 2` (`modules/TestMode.lua:111`). Its row
    note reads `Vendor · 2c`, and the Footer reads `To buy: 3 (6c)`.
  - So the selected row's card reads `Vendor · 2s 50c` beside a row reading `2c`.
  - **Rule:** preview-mode, *Kept current at every release*, Fidelity.
- **Fix kind:** data.
- **Fix:**
  - `SourceText` takes `opts.price`, a price the caller already holds. It wins over `BadgePrice` and
    over the live reads.
  - `reagentHead` passes the sample node's `price` when it has one, so Weak Flux reads
    `Vendor · 2c` (in coins).
  - A gathered node carries no price, so it keeps `BadgePrice`'s AH sample (HD-1 is unchanged).
  - The badges keep 2s 50c. They decorate the real slots, and no sample node stands behind them.
- **Files:** `modules/Prices.lua`, `modules/TreeCard.lua`, `tests/test_test_mode.lua`,
  `tests/test_prices.lua`, `docs/smoke-tests.md`.
- **Characterization test:** `test mode: a vendor reagent's header prices it as its sample row does
  (Weak Flux, Vendor · 2c), not at the badges' sample price`.
  - **Red today:** the header reads `Vendor · 2s 50c`.
  - **`test_prices:159`** gains one assertion: `opts.price` wins.
- **Smoke owed:** a new **TEST-8**, covering the round 8 surfaces in test mode, with the Results
  blank.

### TS-3. Test mode's gathered tooltip sample has no AH price

- **Closes:** AH-3.
- **Evidence:**
  - Since R8-TC1, the live gathered line reads `Gathered · <where> · AH <coins>`
    (`modules/Tooltip.lua:74-77`, `:135-141`).
  - The Copper Ore sample's `firstLine` (`modules/TestMode.lua:319-330`) builds its own line, which R8-TC1
    did not touch. So test mode can show the AH mark on the badge and on the header, but never on the
    tooltip, and a player with no Auctionator scan never sees it there at all.
  - **Rules:** preview-mode, *Kept current at every release*, Coverage; *same render path*.
- **Fix kind:** data.
- **Fix:**
  - The gathered branch of `firstLine` appends
    `NS.Prices.AHText(TMODE.BadgePrice("gathered"))` through `L["%s · %s"]`, as the live `withAH`
    does.
  - It then reads `Gathered · Mining node · Mining 1 · Elwynn Forest · AH 1g 23s 45c`, with the same
    sample price as the badges and the header.
  - Nothing is read from Auctionator.
- **Files:** `modules/TestMode.lua`, `tests/test_test_mode.lua` (or `tests/test_tooltip.lua`, beside
  the TS-8 sample cases), `docs/smoke-tests.md`.
- **Characterization test:** `test mode: the gathered tooltip sample carries the AH price as the live
  line does (R8-TC1), with no Auctionator read`.
  - **Red today:** there is no `AH` in line 2 of the sample.
  - A stubbed `NS.Prices.Auction` that errors if it is called pins the no-read.
- **Test churn:** any case pinning Copper Ore's sample line verbatim. The pass looks for one.
- **Smoke owed:** a line on **TEST-8**. TEST-1's Copper Ore clause also gains `· AH 1g 23s 45c`, so
  **TEST-1's Result is cleared** and it owes a new sign-off (the command's Phase 2b step 5).

## P3: depth

### TS-4. The waypoint sample's provider gate: a case, and TEST-3 reworded

- **Closes:** WP-3, to K. It also corrects WP-1 and WP-2's smoke text.
- **Evidence:**
  - `W:ShowSample` (`core/WaypointSetup.lua:230-233`) returns false unless the resolved provider is
    the arrow. No case pins this: `test_waypoint:313` and `:353` run only the default provider with
    no TomTom.
  - TEST-3 (`docs/smoke-tests.md:1058-1066`) says "With the arrow row on (Recipe tree > Recipe tree >
    Sources)" and "With the arrow row off, `/tc test` shows no arrow". R8-TC3 retired that row for
    *Show waypoints with*.
- **Fix kind:** a suite-only case, plus a smoke row.
- **Characterization test:** `test mode: the waypoint sample shows only while the arrow shows
  waypoints: Chat only, and TomTom with TomTom loaded, draw no arrow and build none (R8-TC3)`.
  - This pins existing behavior, so it is expected to pass on its first run (testing-§13).
  - Its `-- red under:` names a `ShowSample` with the provider guard removed. The case is seen red
    under that mutation.
- **Smoke:** TEST-3 is reworded. *Show waypoints with* is set to TradeCraft's arrow (or to TomTom with
  TomTom disabled) → the sample shows. With Chat only, or with TomTom enabled under TomTom,
  `/tc test` shows no arrow. **Its Result is cleared**, because its steps change.
- **Files:** `tests/test_waypoint.lua`, `docs/smoke-tests.md`.

### TS-5. The fade under test mode: a case and a smoke row

- **Closes:** FD-1 and FD-2. Each gains a K and an M.
- **Evidence:**
  - The ten cases in `tests/test_fade.lua` (`:62-248`) all run live routes, and none toggles test
    mode. FADE-1..6 also run live routes.
  - Test mode is the one switch that shows four routed surfaces at once.
  - **Rules:** preview-mode, *A display fades in and out* ("whether a test or sim mode … starts
    it"); standalone-windows, *Fading in and out*.
- **Fix kind:** a suite-only case, plus a smoke row.
- **Characterization test:** `fade: test mode fades the shopping list, the tracker and the mats bar
  in and out, and the test-opened Recipe tree in; its hide lands at once (FF-2's quiet hide)`.
  - This pins existing behavior, so it is expected green on its first run.
  - Its `-- red under:` names a test-mode show that goes around the fader (a bare `Show`).
- **Smoke owed:** a new **FADE-7** (*Test mode fades*), with the Results blank.
- **Files:** `tests/test_fade.lua`, `docs/smoke-tests.md`.

### TS-6. TEST-7 still expects the badges without AH

- **Closes:** AH-1's stale smoke text.
- **Evidence:**
  - TEST-7 (`docs/smoke-tests.md:1088-1098`) expects `TEST · Gathered · <kind> ·` and 1g 23s 45c.
  - Since R8-TC1 the badge reads `TEST · Gathered · <kind> · AH 1g 23s 45c`, and a vendor badge
    never reads AH.
- **Fix kind:** smoke.
- **Fix:** TEST-7's expectation gains `AH`, and adds that the vendor tag carries no AH. **Its Result
  is cleared**, because the expectation changes.
- **Files:** `docs/smoke-tests.md`.

### TS-7. Docs for TS-1 to TS-6

- **Fix kind:** doc.
- **Fix:**
  - **`README.md:115`**, the test mode paragraph:
    - the waypoint sample shows only when TradeCraft's arrow shows your waypoints;
    - the sample prices read AH on the tags, the tooltip and the reagent card;
    - the chooser's previews are marked.
  - **`docs/data-flow.md`**, the `## Test mode` paragraph:
    - the AH text on the badges and the tooltip;
    - the reagent header's sample prices (TS-2's `opts.price`);
    - `ShowSample`'s provider gate;
    - the fade on test mode's shows and hides.
  - **`docs/module-map.md`**: the `TestMode.lua` row (the tooltip's AH) and the `ProfessionChooser.lua`
    row (the strip).
  - **`docs/testing.md`**: the rows for `test_profession_choice`, `test_fade`, `test_waypoint` and
    `test_test_mode`.
  - **The smoke index:** TEST-1..8, FADE-1..7 and CHOOSE-1..9, with a sign-off row for this pass.
  - **`docs/test-cases.md` and the README badge**, regenerated, since the case count moves.
  - **`docs/ARCHITECTURE.md`'s frozen-store list** names `docs/test-sim/2026-12-16/`, beside
    2026-12-09 and 2026-12-14.
- **Files:** `README.md`, `docs/data-flow.md`, `docs/module-map.md`, `docs/testing.md`,
  `docs/smoke-tests.md`, `docs/test-cases.md`, `docs/ARCHITECTURE.md`.

### TS-8. DEFERRED carry-over: 2026-12-14's TS-6, the tree's and tooltip's vendor price as plain text

- **What it is:** the tree row's note and the tooltip's vendor line still draw `NS.Format.Money`
  (`2c`). The badges, the header (R8-TC2) and the Cost rows draw coins.
- **Why deferred:** this is an older renderer, unchanged by this release. After TS-2 the header reads
  `Vendor · 2c` in coins beside the row's plain `2c`, which is the same mismatch the deferral already
  names. If the owner moves the renderers to `Format.Coins`, the sample lines follow in the same
  change.

### TS-9. DEFERRED carry-over: 2026-12-09's TS-14, the card sample's invented thresholds

- **Why deferred:** the reason recorded on 2026-12-09 and 2026-12-14 stands. The older empty states
  (MB-10, SW-2, RG-4; RB-4 here) and the tree's rarer notes stay K plus a smoke row.

## Claude's calls (the open decisions)

- **TS-1 is a P1, not a deviation.** The chooser is a window that draws a synthetic preview, and the
  exempt cases are an unlock-is-preview display and the settings canvas. The owner approved the
  chooser's mockup (R9-TC4) and passed CHOOSE-1..8, but the mockup had no marker for the rule to
  weigh against. If the owner prefers the dialog unmarked, the alternative is a
  `## Documented deviations` row (preview-mode, the marker bullet) that names the cards as an
  illustration of a choice. Phase 2 builds the strip unless the owner says otherwise.
- **TS-1's strip text** is `PREVIEW: the cards show sample recipes, not yours.` The rule asks for the
  flavor word to lead. **No end mark:** the chooser's × closes it, and an end mark that closed it
  would dismiss the question for the session (`PC.Dismiss`), a side effect the player did not ask
  for.
- **TS-2 keeps both sample prices.** The badges keep `BadgePrice` (2s 50c, three coins for BADGES-7's
  width check). A sample node that carries its own price is priced by it, through `opts.price`.
  Changing the tree sample to 250 copper instead would move TEST-1, TEST-2 and the shopping sample.
- **TS-3 reuses `BadgePrice("gathered")`,** so test mode shows one AH figure (1g 23s 45c) on every
  surface.
- **Smoke churn:** TEST-1, TEST-3 and TEST-7 lose their sign-offs, because each one's expectation
  changes. This is preferred to leaving signed-off text that the release contradicts.
- **No new state word.** `/tc test` still takes none, and every new state shows in the default test
  mode.
- **No scenario.** There is no simulator (`docs/scope.md:45`). Adopting one is outside a data
  re-look.

## Side findings (reported, left alone)

These are for `/dev-copilot:review` or the owner.

- **The chooser is not routed through the fader.** `PCW.Show` and `PCW.Hide`
  (`modules/ProfessionChooser.lua:229`, `:241`) call the bare `frame:Show()` and `frame:Hide()`.
  standalone-windows, *Fading in and out*, names "a popup or dialog of its own". This is
  anti-pattern #134. R9-TC4 landed after FF-2 and missed the routing.
- **The test-opened Recipe tree's hide lands at once** (`NS.HideNow`, `modules/RecipeTree.lua:475`),
  while the rule lists test mode among the hides that fade. It is FF-2's recorded decision, made so
  that a fade-out's late `Hide` is not read as the player's close. It has no
  `## Documented deviations` row.
- **The recipe row menu acts while test mode is on.** *Add to shopping list* adds to the player's
  real list while the shopping window shows the sample, so the add is invisible until test mode
  ends. It is a real action on a real recipe, so it is not unsafe. It is a consistency question.
- **Carried from 2026-12-14:**
  - The Shopping List's minimize mark writes `shop.minimized` under test mode.
  - The tracker's strip has no end mark.

## Upstream items

- **None new.** The 2026-12-14 upstream item (a test-mode marker on `lib.Fold`) shipped as
  `spec.marker` in LibKa0s v1.134.0 (LibKa0s#98's run), and FF-3 adopted it.
- TS-1 uses the library's `TestStrip` as it stands.

## Trade-offs

- **One data set against many states.** There is no state word, as above. Every new state shows in
  the default test mode.
- **Overflow without noise.** TS-3's tooltip line grows by `· AH 1g 23s 45c`. GameTooltip wraps, so
  nothing is cut. TEST-8 records the line's look.
- **Determinism.** Every value is a constant.
- **A scenario against a suite case.** There is no simulator. TS-4 and TS-5 are cheap cases on paths
  a player sees only by switching settings.
- **Per-client.** Forever only, so no gate is needed.
- **Test churn.** TS-2 extends `test_prices:159` by one assertion. TS-3 may move a verbatim Copper
  Ore line assertion. TS-1 leaves `test_profession_choice:286` alone. The case count rises by about
  five, and `docs/test-cases.md` and the badge move with it.
