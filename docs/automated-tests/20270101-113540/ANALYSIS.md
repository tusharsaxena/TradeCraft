# Analysis — 20270101-113540

- **Addon:** TradeCraft 2.2.0 (release run for 2.3.0, `manifest.json` `release`)
- **Verdict:** green
- **Commit:** e1aa82c (feat/2026-12-30-pre-release)
- **Previous run:** 20270101-035944

## Headline

The second release run for 2.3.0 is green on all four suites, under the Forever kit profile
(`KA0S_KIT_CLIENT=forever`; TradeCraft is Forever-only, so no Retail run is made). It replaces this morning's run as
the record for 2.3.0, because comments in `core/ForeverDBSetup.lua` and `core/WaypointSetup.lua` changed after that
one. No code line changed, and no deterministic budget figure or complexity figure moved. Nothing blocks the release.

RELEASE GATE PASSED — 2.3.0

| Gate | Result | Detail |
|---|---|---|
| Lint | PASS | 0 warnings / 0 errors in 148 files |
| Tests | PASS | 0 failed of 1156 (1155 passed, 1 skipped) |
| Perf | PASS | 30 scenarios, budgets 38/38 |
| Complexity | PASS | ran; lizard 1.24.0 |
| CCN <= 15 | PASS | 0 functions over 15, max CCN 15 |
| Sighted | PASS | blindFiles 0, crashedFiles 0 |

## Suites

| Suite | Status | Result | Artifact | Moved since 20270101-035944 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 148 files | [`lint.txt`](lint.txt) | no change |
| tests | pass | 1155 passed, 1 skipped, 0 failed, 1156 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | no change, same cases |
| perf | pass | 30 scenarios, budgets 38/38 | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | timings only; see below |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | no change |

| Metric | Value |
|---|---|
| Total NLOC | 40349 |
| Functions | 5159 |
| Avg NLOC / function | 7.4 |
| Avg CCN | 2.5 |
| Max CCN | 15 |
| Avg tokens / function | 70.6 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 4 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

The one skipped case (`tests.txt` line 1086) is the diagnostics-contract opt-out case: TradeCraft keeps the default,
so the case above it holds the behavior. It is the standing skip the previous run carried, in the total and not in
`passed`.

**Frame budgets (performance-§13).** 38 checks, none over. Each holds bytes and API calls, and where they apply
frames, rows, widgets, ForeverDB loads, console lines or steps, so none passes on ms alone. The largest ms per kind:
open `settingsItemsFirst` 3.458 of 100, transition `barAccountSwitch200` 4.559 of 32, repaint `barRelayout200` 3.262
of 32, frame `testModeStart` 12.544 of 32, step `recipeIndexSteps` 5.052 of 10 (`perf.txt`). Four checks sit exactly
on a nonzero API ceiling: `shopAddFirst` (10), `barRelayout200` (156), `recipeIndexWarm` (7) and `recipeIndexSteps` (2).

## What moved

- **lint:** nothing; 148 files, 0/0 both times.
- **tests:** nothing; the case inventory is identical.
- **perf, frame budgets:** bytes, API calls, frames, rows and the other counts are the same in all 38 checks. Only ms moved.
- **perf, scenarios:** `api/iter` is the same in all 30, and `bytes/iter` moved by about 1% or less. `ms/iter`
  rose in six scenarios in a row: `rowsHoldingsMissOff`/`On` (21.9 → 33.8, 22.5 → 33.8), `rowsFdbOff`/`On` (7.1 → 14.4,
  6.7 → 14.0) and `rowsFdbMissOff`/`On` (19.8 → 32.8, 19.7 → 32.1). Two further unrecorded runs of `tests/perf.lua` on the
  same code, straight after this one, gave 21.9 to 23.4, 6.6 to 7.3 and 20.3 to 20.8 for them. So the rise did not
  repeat, and it reads as a passing slowdown of the machine and not as a regression.
- **complexity:** nothing; every field of the footer is the same. Functions in `core/WaypointSetup.lua` sit one line
  lower because its comment grew by a line.

What moved since 2.2.0 is in the [previous run's analysis](../20270101-035944/ANALYSIS.md) and still stands.

## Complexity watch list

**Functions `lizard` warned on:**

None.

**Files by band:**

Nothing newly crossed since the previous run, and no LOC changed. The dispositions count releases, not runs, so this
second run for 2.3.0 does not advance them.

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `core/Compat.lua` | 1168 | Peel next (third release in the band): the other-addon reads into a Compat family file |
| 1000–1500 (on notice) | `modules/RecipeList.lua` | 1388 | Already tracked as review 2026-12-07 G4; fourth release carrying the peel (anti-pattern #53), owed; 112 LOC under the cap |
| 1000–1500 (on notice) | `tests/test_matsbar.lua` | 1022 | New in the band with 2.3.0 (977 at 2.2.0); Accepted, case count, not tangle |
| 1000–1500 (on notice) | `tests/test_matsbar_look.lua` | 1236 | Accepted (second release, unchanged at 1236), case count, not tangle |

## Preview and simulation data

- **Answer:** Current
- **Asked:** 2027-01-01, by `/dev-copilot:wow-pre-release`
- **Bundle:** `docs/test-sim/2026-12-31-3/`, made in this release's pre-release run. Since its commit (`a8fdb89`) only
  comments in `core/ForeverDBSetup.lua` and `core/WaypointSetup.lua` changed in the addon's code, tests and
  libraries, so its look still describes this tree.
- **Files reviewed:** test-mode data `modules/TestMode.lua`, `core/Constants.lua`, `modules/ProfessionChooser.lua`,
  `modules/MatsBar.lua` and `modules/TrackerToast.lua`; simulator: none (`docs/scope.md`); suites
  `tests/test_test_mode.lua`, `tests/test_shopping_window.lua`, `tests/test_tracker_toast.lua`,
  `tests/test_window_scale.lua`, `tests/test_tracker.lua`, `tests/test_tooltip.lua`, `tests/test_reagent_badges.lua`,
  `tests/test_matsbar_header.lua`, `tests/test_recipe_card_taught.lua`, `tests/test_debug_trace.lua` and
  `tests/test_disabled.lua`. The newest bundle lists what changed since the one before it; the rest of this list
  comes from the earlier bundles it points back to.
- **Commits since `2.2.0-release` touching them:** 29 (non-merge)
- **Note:** the newest look found nothing to fix, and no row of an earlier bundle is open. Earlier looks for this same
  release did change the sample data: `b7f7dc4` (TS4-1: Bronze Tube reads not learned in Used in too) and `53c04e8`
  (TS5-1: the sample shopping list shows a price over 10 gold and a row not sold here).

## Actions

1. `modules/RecipeList.lua`: split the row tooltip (`tipTarget` to `rowLeave`) into its own module, tracked as review
   2026-12-07 G4. Carried across four releases, and the file grew by 73 lines since 2.2.0.
2. `core/Compat.lua`: move the other-addon reads into a Compat family file. Carried across three releases; it has
   no tracking id beyond the watch list.
