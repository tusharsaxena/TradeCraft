# Test and sim mode re-look, 2026-12-26: the fix list

Phase 2a. Nothing here is executed. IDs are this bundle's; commits that land them would start `TS3-<n>: ` (the
2026-12-16 run used `TS2-<n>`). New smoke rows continue the TEST range at TEST-10, each with its Result blank. Every
row applies to **Forever**, the only client.

**Coverage now:** 23 focus rows (what changed since `2.1.0-release`): 15 drawn by test mode, 3 gaps, 5 not applicable.
MA-06 already brought the account mode into the sample, and the ML/MS looks ride the same slot path, so most of the
release draws in test mode. The gaps: the new *Locations* list (ticks and order) never reaches the sample, and the
richer *Ready to craft* card's detail line never draws in test mode on a character without Engineering.

## P1: wrong or unsafe

None.

## P2: player-visible gaps

| ID | Gap | Cells | Kind | Files | Characterization test (red without the fix) | Smoke | Effort |
|---|---|---|---|---|---|---|---|
| TS-1 | **The sample mats bar ignores the *Locations* list.** `TMODE.BarModel()` (`modules/TestMode.lua:96-122`) totals each item from a constant and gives the two away mats constant ranks; it never reads `NS.MatsBar.Locations()`, so unticking a location or dragging the order in the Items tab's *Locations* list (MA-05) changes nothing in test mode, where a player positions and tunes the bar. Fix (D1): each sample item carries its holdings split by location key instead of `total`/`rank` (e.g. Peacebloom 2447 `{ bags = 14, bank = 6 }`, Wild Steelbloom 3355 `{ bank = 6 }`, Kingsblood 3356 `{ altBags = 3 }`, Linen 2589 `{ bags = 1208, altBank = 142 }`), and `BarModel` weighs them through the live model's own rule (expose `weigh` from `modules/MatsBar.lua` as `MB.Weigh(row, locs, last)`, or feed the sample rows to the live `bucketizeAccount` through a sample `acct` table), then sorts by `MB`'s rank comparator. The defaults reproduce today's numbers exactly, so TEST-9's expectations stand. | R4, R5 | data (same render path) | `modules/TestMode.lua`, `modules/MatsBar.lua` (expose the weigh, no behavior change), `tests/test_test_mode.lua` | `-- red under: BarModel totalling from constants, blind to MB.Locations()`. Test mode on, account on: (a) defaults: Linen's total 1350, Herb's flyout order ends Wild Steelbloom, Kingsblood, Stranglekelp (as today); (b) `bar.where.altBags = false`: Kingsblood gone from Herb, Herb's account total drops by 3; (c) `bar.whereOrder` with `altBags` before `bank`: Kingsblood before Wild Steelbloom; (d) `bar.where.bank = false`: Peacebloom's total 14, Wild Steelbloom gone (red today: (b), (c), (d) unchanged) | new **TEST-10**: `/tc test`, Mats bar → Items → *Locations*: untick *Alts' bags* → Kingsblood leaves Herb's flyout and the Herb button's total drops; tick it and drag *Alts' bags* above *Bank* → Kingsblood moves before Wild Steelbloom; untick *Bank* → Wild Steelbloom leaves and Peacebloom reads `14` over `/14`; put the list back; `/tc test` off | M |
| TS-2 | **Test mode's *Ready to craft* card draws no difficulty or skill-up chance** on a character without Engineering. The preview payload (`modules/Tracker.lua:576-581`) carries no skill and `TT.Model` reads `Compat.ProfessionSkill(3938)` live (`modules/TrackerToast.lua:60`, `:91`), which answers nil for a profession the player lacks, so the band word in its band color and the chance (TA-3's new parts) drop out and the line is at most "Engineering". The module header of `TestMode.lua` promises every surface "on a character with no profession". Fix (D2): the tracker sample entry carries a sample `skill` (proposed **120**: Bronze Tube's thresholds in LibKa0s-Recipes are yellow 105, gray 155, so 120 reads **Yellow** and a **70%** skill-up; Phase 2 confirms against `Compat.RecipeSkillThresholds(3938)`); the preview passes it; `TT.Model` uses `payload.skill` when `payload.test` and a skill is given, else the live read. Live cards unchanged. The thresholds stay the client's or the library's (real data), and the profession's name stays the client's read (TRACK-11 records whether Forever answers it). | R12 | data (a sample value through the real model) | `modules/TestMode.lua` (the `TRACKER` entry), `modules/Tracker.lua` (the preview payload), `modules/TrackerToast.lua` (`TT.Model`, `difficulty`), `tests/test_tracker_toast.lua` | `-- red under: the preview card reading the player's own skill`. With `Compat.ProfessionSkill` stubbed to nil (a character without Engineering), test mode on and `tracker.toast` on: the preview card's model has `band == "yellow"`, `chance == "70% skill-up"` and a detail line holding "Yellow"; a live `TT.Model({ recipeID = 3938, qty = 1 })` with the same stub still has `band == nil` (red today: `band` nil on the preview) | **TRACK-11** gains a clause: on a character without Engineering, `/tc test` → the preview card's line reads `<Engineering 120 ·> Yellow · 70% skill-up` with Yellow in its band color; its Result is cleared (its expectation changes) | S |

## P3: depth

| ID | Gap | Cells | Kind | Files | Characterization test | Smoke | Effort |
|---|---|---|---|---|---|---|---|
| TS-3 | **Docs for TS-1 and TS-2.** `docs/data-flow.md` `## Test mode` (the sample's per-location holdings weighed by the Locations list; the card's sample skill); `docs/module-map.md`'s `TestMode.lua` row; `modules/TestMode.lua`'s header and the `BAR` comment (ranks no longer constant); the README test mode paragraph only if it names either (likely untouched); `docs/testing.md` rows for `test_test_mode` and `test_tracker_toast`; `docs/test-cases.md` and the README Tests badge regenerated; the smoke index and a *Pending sign-off* row for TEST-10 and TRACK-11. | R4, R5, R12 | doc | as listed | none | none | S |

## Deferred carry-overs

| ID | Gap | Why deferred |
|---|---|---|
| TS-4 | 2026-12-16's TS-8 (2026-12-14's TS-6): the tree row note and the tooltip's vendor line draw the price as plain text (`2c`) where the badges, header and Cost rows draw coins. | An older renderer, unchanged by this release; if the owner moves it to `Format.Coins`, the sample lines follow in the same change. |
| TS-5 | 2026-12-16's TS-9 (2026-12-09's TS-14): the card sample's invented thresholds; the older empty states (MB-10, SW-2, RG-4, RB-4) and the tree's rarer notes stay `K` plus a smoke row. | The reason recorded on 2026-12-09 and repeated since stands. |

## Not proposed, with the reason

| Cells | Why |
|---|---|
| A simulator for the card or the account totals | No simulator ships (`docs/scope.md`); adopting `LibKa0s-Sim-1.0` is a feature, not a data re-look. TEST-9, TRACK-11 and the MA rows read them live. |
| R16 Chat only / TomTom drawing a sample arrow | By design (2026-12-16 TS-4): the sample shows only where a real waypoint would draw TradeCraft's arrow. |
| R14 a sample-only Shift-click | The sample rows carry real ids, so the real action is honest; test mode puts a real item's name in the AH box, which is what the player would get live. |

## Open decisions (recommendations)

| # | Decision | Recommendation | Why |
|---|---|---|---|
| D1 | TS-1's route: expose the live `weigh` (`MB.Weigh`) and keep `BarModel`'s shape, or feed a sample `acct` table to the live `bucketizeAccount` | **Expose `weigh`** and keep `BarModel`'s own loop. | The live bucketizer also asks `MatsBarItems.Visible` (Always show, hidden items), which would let a player's item rules empty the sample; weighing alone brings the Locations list in and leaves the sample's item list fixed. |
| D2 | TS-2's sample skill | **120** (Yellow, 70%) | Mid-band shows both the band color and a partial chance; orange or gray would show "100%" or "no skill-up", states `tests/test_tracker_toast.lua` already pins live. |
| D3 | Take the deferred TS-4/TS-5 now? | No. | Unchanged older features. |

## Trade-offs weighed

- **One data set against many states.** No state word: both fixes respond to settings already in view, so the default
  sample stays as TEST-9 signed it off.
- **Overflow without noise.** TS-1's per-location splits sum to today's totals, so no count widens.
- **Determinism.** Constants in, the live weigh out.
- **A scenario against a suite case.** No simulator; each fix is a case plus a smoke row.
- **Test churn.** TS-1: MA-06's cases in `tests/test_test_mode.lua` read totals and order, which the defaults keep;
  a case that reads `rank` off a sample item may move (`rank` comes from the weigh). TS-2: `tests/test_tracker_toast.lua:139`
  (the preview's click) unchanged.

## Side findings (reported, left alone)

- **Carried from 2026-12-16:** the chooser's bare `frame:Show()` / `frame:Hide()` (`modules/ProfessionChooser.lua:255`,
  `:267`, anti-pattern #134); the test-opened Recipe tree's instant hide with no deviation row; *Add to shopping list*
  acting on the real list while the shopping window shows the sample; the Shopping List's minimize mark writing
  `shop.minimized` under test mode; the tracker's strip with no end mark.

## Upstream items

None. The toast, the strips, the fader and the provider list behave as the library documents them.
