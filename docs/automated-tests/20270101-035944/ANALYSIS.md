# Analysis — 20270101-035944

- **Addon:** TradeCraft 2.2.0 (release run for 2.3.0, `manifest.json` `release`)
- **Verdict:** green
- **Commit:** 8abd944 (feat/2026-12-30-pre-release)
- **Previous run:** 20261226-113229

## Headline

The release run for 2.3.0 is green on all four suites, under the Forever kit profile
(`KA0S_KIT_CLIENT=forever`; TradeCraft is Forever-only, so no Retail run is made). The release gate passed: max CCN
is 15 with 0 warnings, `blindFiles` 0, `crashedFiles` 0, and 38 of 38 frame budgets hold. Nothing blocks the
release. `tests/test_matsbar.lua` newly entered the 1000–1500 band, and `modules/RecipeList.lua` is up to 1388
lines with its split still owed, for a fourth release run.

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

| Suite | Status | Result | Artifact | Moved since 20261226-113229 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 148 files | [`lint.txt`](lint.txt) | +8 files (140 → 148), still 0/0 |
| tests | pass | 1155 passed, 1 skipped, 0 failed, 1156 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | +136 cases (1020 → 1156) |
| perf | pass | 30 scenarios, budgets 38/38 | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | one budget check new (37 → 38); see below |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | NLOC +4139, functions +530, max CCN 15 → 15 |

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
open `settingsItemsFirst` 3.389 of 100, transition `barAccountSwitch200` 4.748 of 32, repaint `barRelayout200` 3.135
of 32, frame `testModeStart` 12.464 of 32, step `recipeIndexSteps` 5.018 of 10 (`perf.txt`). Four checks sit exactly
on a nonzero API ceiling: `shopAddFirst` (10), `barRelayout200` (156), `recipeIndexWarm` (7) and `recipeIndexSteps` (2).

## What moved

- **lint:** 0/0 both times; 140 → 148 files.
- **tests:** 1020 → 1156 cases, 0 failed both times. New suites: `test_settings_words.lua` (7),
  `test_recipe_taught.lua` (15), `test_recipe_card_taught.lua` (13), `test_matsbar_header.lua` (23),
  `test_window_scale.lua` (7) and `test_debug_trace.lua` (30). The rest are cases added to existing suites
  (`test-cases.md`).
- **perf, frame budgets:** `barAccountSwitch200` is new (TC-33): the mats bar header's switch over 200 held items.
  Some ceilings moved since 2.2.0, each with its measurement and reason in `tests/perf_budgets.lua`: the Recipe
  tree's bytes (TC-144), `trackerFirstOpen` bytes and `trackerRecheck11` API calls (MH-01), `recipeIndexWarm` API
  calls (RV-TC), `settingsItemsFirst` frames (D-8) and `testModeStart` bytes and frames (TS5-1). No time budget moved.
- **perf, scenarios:** the same 30. `api/iter` rose by 4 in `barRefreshOff`/`On` (8 → 12, 10 → 14) and
  `barRelayout200Off`/`On` (151 → 155, 153 → 157), and fell in `rowsFdbMissOff`/`On` (6390 → 5992); the others held.
  `bytes/iter` is the net heap move with the collector running, so it moves both ways: `rowsHoldingsOff`
  62528.2 → 505286.5 and `rowsFdbMissOff` 417126.0 → 643645.2 rose, `recipeIndexBuild` 3126212.8 → 627459.2 fell.
  These are recorded here and not explained further; the budgets are what gates, and they hold. `ms/iter` fell in
  every scenario but `bracketAbsent` (0.00002 → 0.00003). The previous run noted host load, so this is not
  read as a speedup.
- **complexity:** NLOC 36210 → 40349 and functions 4629 → 5159; Avg CCN held at 2.5 and Avg NLOC at 7.4, tokens
  70.0 → 70.6. The addon grew and did not get denser. Max CCN 15, at the limit and not over it.

## Complexity watch list

**Functions `lizard` warned on:**

None.

**Files by band:**

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `core/Compat.lua` | 1168 | Peel next (third release run in the band): the other-addon reads into a Compat family file |
| 1000–1500 (on notice) | `modules/RecipeList.lua` | 1388 | Already tracked as review 2026-12-07 G4; fourth release run carrying the peel (anti-pattern #53), owed; 112 LOC under the cap |
| 1000–1500 (on notice) | `tests/test_matsbar.lua` | 1022 | **Newly crossed** (977 at 2.2.0); Accepted, case count, not tangle |
| 1000–1500 (on notice) | `tests/test_matsbar_look.lua` | 1236 | Accepted (second release run, unchanged at 1236), case count, not tangle |

## Preview and simulation data

- **Answer:** Current
- **Asked:** 2027-01-01, by `/dev-copilot:wow-pre-release`
- **Bundle:** `docs/test-sim/2026-12-31-3/`, made in this release's pre-release run and still held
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
   2026-12-07 G4. Carried across four release runs, and the file grew by 73 lines since 2.2.0.
2. `core/Compat.lua`: move the other-addon reads into a Compat family file. Carried across three release runs; it has
   no tracking id beyond the watch list.
