# Test and sim mode re-look, 2026-12-16: coverage and the standards check

The rows are `01_INVENTORY.md` §1.1's focus rows, and the columns are §1.2's sources. There is one
client column, Forever.

**Columns.**

- **Test mode** names the data set or held state in `modules/TestMode.lua`, or `P` for a one-shot
  preview.
- There is no *Unlock* column, because unlocking never previews.
- There is no *Sim* column, because TradeCraft has no simulator.
- **Suite** names a case as `file:line`.
- **Smoke** names a row in `docs/smoke-tests.md`.

**Class** is how the row counts in the totals:

- **V**: visible (`T` or `P`).
- **K**: a headless case only, so the player cannot see it before meeting it live.
- **—**: not covered, drawn wrongly, or unmarked.
- **n/a**: does not apply.

## The AH mark (R8-TC1)

| # | Feature or state | Test mode | Suite | Smoke | Class |
|---|---|---|---|---|---|
| AH-1 | badge: gathered `AH <coins>` | `T:BADGE_PRICE` (`TEST · Gathered · <sub> · AH 1g 23s 45c`) | `test_reagent_badges` | BADGES-8; TEST-7 **stale** (no `AH` in its text) | V |
| AH-2 | badge: a vendor price never reads AH | `T:BADGE_PRICE` (`TEST · Vendor · 2s 50c`) | `test_prices:159` | BADGES-8, TEST-7 | V |
| AH-3 | item tooltip: the gathered line carries ` · AH <coins>` | `—`: the Copper Ore sample's `firstLine` (`TestMode.lua:319-330`) builds the line with no AH | `test_tooltip` (live only) | TOOLTIP-5 (live) | — |
| AH-4 | recipe card Cost rows: source word `AH`, its tooltip naming Auctionator | `T:CARD` (Bronze Bar, `source = "auction"`) | `test_recipe_card_layout` | CARD-18 (live) | V |
| AH-5 | gathered with no scan: no AH, no placeholder | `n/a` by choice (the sample prices every gathered reagent; 2026-12-14's BD-4 call) | `test_prices`, `test_reagent_badges` | BADGES-7, BADGES-8 | K |

## The reagent card header (R8-TC2)

| # | Feature or state | Test mode | Suite | Smoke | Class |
|---|---|---|---|---|---|
| HD-1 | gathered: source, AH price in its token | `T:TREE` (Copper Ore, Tin Ore) | `test_test_mode:277-290` | CARD-19 (live); no test-mode line | V |
| HD-2 | vendor: `Vendor · <coins>` | `—`: **wrong**. Weak Flux's header reads `Vendor · 2s 50c` (`BadgePrice`), while its row note reads `Vendor · 2c` and the Footer reads `To buy: 3 (6c)`. The sample contradicts itself on one screen | `—` | `—` | — |
| HD-3 | crafted: the row note (`Made by Smelt Bronze`) | `T:TREE` (Bronze Bar, Copper Bar, Tin Bar) | `test_recipe_card` | CARD-19 | V |
| HD-4 | `held N · needed N`, full and partial colors | `T:TREE` (Copper Ore 7/2 full, Tin Ore 1/2 partial) | `test_test_mode:289` | CARD-19 | V |
| HD-5 | a mat or Used in view: `held N` alone | `n/a`: test mode's `RT.ShowUsedIn` only shows the window (`data-flow.md:405`) | `test_recipe_card` | CARD-19 | K |
| HD-6 | the header rises beside the column header | `T:TREE` | `test_recipe_card_layout` | CARD-20 | V |

## Waypoints (R8-TC3)

| # | Feature or state | Test mode | Suite | Smoke | Class |
|---|---|---|---|---|---|
| WP-1 | *TradeCraft's arrow*: the sample under the arrow's own strip | `T` (library sample) | `test_waypoint:313`, `:353` | TEST-3 **stale** (names the retired arrow row) | V |
| WP-2 | *TomTom* with no TomTom loaded resolves to the arrow, and the sample shows | `T` | `test_waypoint:313` (default provider, no TomTom) | TEST-3 (stale) | V |
| WP-3 | *Chat only*, or *TomTom* with TomTom loaded: test mode shows no arrow | `T` (correctly nothing) | `—`: nothing pins `ShowSample`'s provider gate (`WaypointSetup.lua:230-233`) | TEST-3 says "arrow row off", which no longer exists | — |
| WP-4 | TomTom handoff, no far notice, the set line | `n/a`: live only (no sample source carries a record) | `test_waypoint:226` | WAY-4 | K |
| WP-5 | *Chat only*'s line | `n/a` | `test_waypoint:185` | WAY-6 | K |
| WP-6 | our arrow's set line, and the fallback when TomTom raises | `n/a` | `test_waypoint:255`, `:276` | WAY-5 | K |
| WP-7 | the schema 5 migration of `waypoint.arrow` | `n/a`: a data migration | `test_database` | WAY-6 | n/a |

## The fade (FF-2)

| # | Feature or state | Test mode | Suite | Smoke | Class |
|---|---|---|---|---|---|
| FD-1 | test mode on: the tree, the shopping list, the tracker and the bar fade in | `T` (each show routed) | `—`: no `test_fade` case toggles test mode | `—`: FADE-1..4 run live routes only | V |
| FD-2 | test mode off: the shopping list, the tracker and the bar fade out; the test-opened tree's quiet hide lands at once | `T` | `—` | `—` | V |
| FD-3 | 0 s and the switch off | `T` (any test-mode toggle shows it) | `test_fade:137` | FADE-5 | V |
| FD-4 | a second press mid-fade reverses | `n/a`: a toggle's timing | `test_fade:116`, `:157`, `:185`, `:248` | FADE-1..4 | K |

## The fold marker (FF-3)

| # | Feature or state | Test mode | Suite | Smoke | Class |
|---|---|---|---|---|---|
| FM-1 | a folded shopping list reads the fold's `TEST` word, fitted ahead of the title | `T:SHOP` | `test_minimize` | TEST-6 (passed 2026-12-16) | V |
| FM-2 | a floating Recipe tree folded before test mode | `T:TREE` | `test_minimize` | TEST-6 | V |
| FM-3 | the word takes the new skin's `strip.test` on a skin switch | `T` | `test_minimize` | TEST-6 | V |
| FM-4 | the folded tracker keeps its HUD strip | `T:TRACKER` | `test_minimize` (TS-3 of 2026-12-14) | TEST-6 | V |

## The renamed buttons (R9-TC2)

| # | Feature or state | Test mode | Suite | Smoke | Class |
|---|---|---|---|---|---|
| RB-1 | tree action bar: *Add to tracker ×3* and *Add to shopping list*, disabled in test mode | `T:TREE` | `test_tree_chrome:548`, `test_tree_view:230` | TREE-35 | V |
| RB-2 | the folded face *Add to list* at 82 px | `T:TREE` (Hide details) | `test_tree_view:230` | TREE-35 | V |
| RB-3 | the badges' *Add to shopping list* at 136 px | `T` (the badges show in test mode, with the real slots) | `test_reagent_badges` | TREE-35 | V |
| RB-4 | the empty shopping list's sentence | `n/a`: test mode always shows a sample row (2026-12-09's SW-2, deferred) | `test_shopping_window` | SHOP rows | K |

## The row menu, the step-aside and the chooser (R9-TC1, R9-TC3, R9-TC4)

| # | Feature or state | Test mode | Suite | Smoke | Class |
|---|---|---|---|---|---|
| MU-1 | the row menu's two entries; disabled on an unlearned recipe; none on a header, a linked view or while stood down | `n/a`: the client's menu on the client's list of the player's own recipes | `test_recipe_list` (four cases) | ROWS-20, ROWS-21 | K |
| EU-1 | the rows step aside for EllesmereUI's restyle | `n/a`: the client's rows under another addon | `test_recipe_list` (three cases) | ROWS-22, ROWS-23 | K |
| EU-2 | bare rows under *Use EllesmereUI* | `n/a` | `test_profession_choice:208` | CHOOSE-4 | K |
| CH-1 | the chooser's two card previews (four sample recipes, invented profits) say they are samples | `P` (drawn on every show) but `—`: **no marker**. The window has a title band and draws synthetic rows, and nothing on it says they are samples | `test_profession_choice:286` (asserts the rows, not a marker) | CHOOSE-1..8 (none checks a marker) | — |
| CH-2 | the chooser's sample items resolve on Forever (names and icons) | `P` | `test_profession_choice:286` | CHOOSE-1 (the cards show) | V |
| CH-3 | the chooser waits out combat | `n/a` | `test_profession_choice:144` | CHOOSE-5 | K |

**Why test mode is `n/a` on MU-1, EU-1 and EU-2.** These are the client's own list rows and the
client's own menu, as on 2026-12-14's RN rows. They are not a positionable display (preview-mode,
first paragraph), and a sample cannot add a row to Blizzard's list. A player with EllesmereUI meets
them on any profession.

## Event-driven features with no scenario step

TradeCraft has no simulator (`docs/scope.md:45`), so every row here is an "or why not":

- **A waypoint set, its chat line and the TomTom handoff.** These stay K plus WAY-4 to WAY-6. A
  scenario would need a simulator. A test-mode source record would have to name a real ForeverDB spot,
  and the sample lists deliberately carry none (2026-12-09's TS-1).
- **The row menu's add.** It acts on the player's real list from the player's real recipe, so it is
  live only.
- **The chooser's first-open question.** It is gated on another addon being installed. Its look is a
  one-shot preview (CH-1), and its flow is K plus CHOOSE-1..8.
- **The fade.** It is not event-driven in the sense of a scenario: every show and hide carries it,
  and test mode's toggle is the cheapest way to see it (FD-1, FD-2, TS-5).

## Carried from 2026-12-14

Its 25 rows (TC-5's badges, TC-39's names, the MIN-TC fold) stand at **15 V, 9 K, 1 n/a**, with no
gap left (its ledger, TS-1 to TS-5 done). Two of them changed shape under this release:

- BD-1 and BD-3 now read `AH` (AH-1 above).
- MN-2 and MN-7's word is now the fold's own (FM-1 and FM-2 above).

Both stay V.

## Totals

| | Rows | V | K only | — | n/a |
|---|---|---|---|---|---|
| Forever, focus rows now | 36 | 20 | 11 | 4 | 1 |
| Forever, focus rows with the approved fix list | 36 | 23 | 12 | 0 | 1 |
| Forever, with 2026-12-14's carried rows, after the fixes | 61 | 38 | 21 | 0 | 2 |

With the fixes, row by row:

| Fix | Rows it moves |
|---|---|
| TS-1 | CH-1 to V. |
| TS-2 | HD-2 to V. |
| TS-3 | AH-3 to V. |
| TS-4 | WP-3 to K. Test mode correctly draws nothing there, so the case and TEST-3's rewording are what close it. |
| TS-5 | Adds a K under FD-1 and FD-2, which stay V. |
| TS-6 | Clears the stale TEST-7 text on AH-1. |

AH-5 stays K by choice: the sample prices every gathered reagent, as on 2026-12-14.

## The standards check (v2.134.0)

Each rule is cited, never restated.

- **preview-mode, the marker bullet, "every other preview that draws placeholder or synthetic data
  on a display", and *Where the strip sits*, "A preview that is not the test mode wears the test
  strip".** **Not compliant: the chooser.** It is a window, with a title band and a DIALOG frame the
  player drags. Each time it shows, it draws a one-shot preview of four synthetic recipe rows with
  invented profits, and it carries no marker. It is not either of the two exempt cases: an
  unlock-is-preview display, or a preview inside the settings panel's own canvas. *When it binds:*
  the addon's first release after v2.129.0. 2.0.0 was that release, and the chooser arrived after
  it, so it binds now. This is **anti-pattern #97**. → TS-1, P1.
- **preview-mode, the marker bullet, a minimized window.** FF-3 moved the folded word onto the
  fold's `spec.marker`, from the addon's re-vendor of `LibKa0s v1.134.0` (vendored v1.135.0).
  **Compliant**, with no hand-built word left.
- **preview-mode, *A display fades in and out*, and standalone-windows, *Fading in and out*:** test
  mode's shows and hides go through the fader (FD-1, FD-2). Two notes, both side findings for
  `/dev-copilot:review` and the owner, not test-sim fixes:
  - **The test-opened Recipe tree's hide lands at once** (`NS.HideNow`). That is FF-2's recorded
    decision, so that a fade-out's late `Hide` is not read as the player's close. The rule's "a test
    or sim mode" names test mode among the hides that fade. No `## Documented deviations` row ratifies
    it.
  - **The chooser is not routed at all** (bare `Show` and `Hide`). This is anti-pattern #134.
- **preview-mode, *Kept current at every release*:**
  - **Coverage:** not met for R8-TC1's tooltip AH (AH-3, → TS-3) and the chooser's marker (CH-1).
    R8-TC2's vendor header draws, but wrongly (HD-2, → TS-2). R8-TC3's sample gate has no case
    (WP-3, → TS-4).
  - **Currency:** the chooser's four items are in the vendored Forever recipe table. Nothing else is
    new. **Compliant.**
  - **Fidelity:** every data set still reaches its renderer, and `BadgePrice` now feeds two more
    surfaces (the header and the AH text), both read. The tooltip sample's gathered line no longer
    matches its live renderer's shape (AH-3), and the vendor header's sample price disagrees with the
    sample node's own (HD-2). Both are fixed by TS-2 and TS-3. No step drives a removed option. But
    TEST-3's text drives "the arrow row", which R8-TC3 removed → TS-4.
- **preview-mode, the invented-id bullet:** the chooser's ids are real, and TS-2 and TS-3 add none.
  **Compliant.**
- **preview-mode, *same render path* (SHOULD):** the reagent header and the badges go through
  `SourceText`. The tooltip sample builds its own line (`firstLine`), so a live change misses it,
  which is how AH-3 arose. TS-3 has the sample call `NS.Prices.AHText`, so the AH words come from the
  live helper. **Partly compliant**, and TS-3 narrows it.
- **preview-mode, test-mode lifetime and the three surfaces:** unchanged since 2026-12-09.
  **Compliant.**
- **preview-mode, *The in-game simulator*:** does not apply, as there is no simulator.
- **preview-mode, *Sample characters*:** no sample person anywhere, the chooser included.
  **Compliant.**
- **localization:** TS-1 adds one strip key through `locales/enUS.lua`. The sample item names stay
  the client's (`Compat.ItemName`), with English stand-ins only until the item is cached.
  **Owed in Phase 2.**
- **savedvariables:** test mode stores nothing. TS-2 and TS-3 change constants only. **Compliant.**
- **testing-§12, §13:** each new case carries a `-- red under:` comment, and an additive fix is seen
  red first. **Owed in Phase 2.**
- **documentation, automated-tests-§5:** this bundle is the evidence for the next release's
  *Refreshed* answer.
