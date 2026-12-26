# Analysis — 20261226-113229

- **Addon:** TradeCraft 2.1.0 (release run for 2.2.0, `manifest.json` `release`)
- **Verdict:** green
- **Commit:** 2a2f238 (master)
- **Previous run:** 20261217-222606

## Headline

The release run for 2.2.0 is green on all four suites, run under the Forever kit profile
(`KA0S_KIT_CLIENT=forever`; TradeCraft is Forever-only, clients-§6). Max CCN is 15 with 0 warnings,
`blindFiles` 0 and `crashedFiles` 0, and the frame budgets hold 37 of 37, so all six release gates
passed. It is the second gate run of the day: the first (`20261226-112919`, at `1704119`, not kept) was
refused with `TT.Model` at CCN 19 and the budget file's returned function at CCN 20, and the REL commit
`2a2f238` cleared it. `tests/test_matsbar_look.lua` newly entered the 1000–1500 band, and
`modules/RecipeList.lua`'s peel has now been carried across three release runs (see the watch list).

## Suites

| Suite | Status | Result | Artifact | Moved since 20261217-222606 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 140 files | [`lint.txt`](lint.txt) | +7 files (133 → 140), still 0/0 |
| tests | pass | 1019 passed, 1 skipped, 0 failed, 1020 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | +121 cases (899 → 1020) |
| perf | pass | 30 scenarios, budgets 37/37 | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | frame budgets new; scenario bytes moved both ways, see below |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | NLOC +4279, functions +528, max CCN 15 → 15 |

| Metric | Value |
|---|---|
| Total NLOC | 36210 |
| Functions | 4629 |
| Avg NLOC / function | 7.4 |
| Avg CCN | 2.5 |
| Max CCN | 15 |
| Avg tokens / function | 70.0 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 3 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

The one skipped case (`tests.txt` line 951) is the diagnostics-contract opt-out case: TradeCraft keeps
the default, so the case above it holds the behavior. It is the standing skip the previous run carried,
in the total and not in `passed`.

**Frame budgets (performance-§13).** 37 checks, none over. Each holds API calls and frames, and where
they apply rows, widgets, ForeverDB loads, console lines or steps, so none passes on ms alone. The
largest ms per kind: open `treeFirstOpen` 6.545 of 100, transition `treeUsedInTab` 5.495 of 32, repaint
`barRelayout200` 5.577 of 32, frame `testModeStart` 20.098 of 32, step `recipeIndexSteps` 5.212 of 10
(`perf.txt`).

## What moved

- **lint:** 0/0 both times; 133 → 140 files (the account-wide mats bar's modules and settings, the frame
  budget file, `modules/TrackerToast.lua`).
- **tests:** 899 → 1020 cases, 0 failed both times: the account-wide mats bar (MA-01 to MA-06), the mats
  bar look settings (ML-01 to ML-05, MS-01), the auction house Shift-click and the toast (TA-1 to TA-3),
  the PL-R perf work, the LibKa0s adoptions (#141, #142, #154, #155, #158, #161) and TS3.
- **perf:** the same 30 scenarios, plus 37 frame-budget checks (`tests/perf_budgets.lua`, PL-R) that the
  previous run did not have; `tests/perf.lua` now runs them first on the shared Lua state. `api/iter` held
  in every scenario but `bagStormOff`/`On` (214 → 210, 224 → 220). `bytes/iter` here is the net heap move
  with the collector running, which depends on the heap the state already holds, so with the budgets now
  run first it moved both ways: down in the tree and bar refreshes and the row scenarios (for example
  `barRefreshOff` 15922.5 → 8855.6, `rowsFdbOff` 82749.1 → 52871.2), up in `treeBuild4Off` (2354.1 →
  31078.6), `barRelayout200Off` (12998.2 → 132852.7) and `recipeIndexBuild` (1137797.4 → 3126212.8).
  These are recorded, not judged, here; the deterministic budget ceilings above are the gate, and they
  held. `ms/iter` rose broadly (for example `rowsOff` 8.0500 → 11.4949), including in scenarios whose
  code did not change, which reads as host load: other repos' suites were running on the shared slot
  pool during this run.
- **complexity:** NLOC 31931 → 36210 and functions 4101 → 4629; Avg CCN held at 2.5, Avg NLOC 7.3 → 7.4,
  tokens 68.9 → 70.0. Max CCN 15, at the limit and not over it.
- **The refused first run** (`20261226-112919`, `1704119`; removed from the tree, not committed, so one
  bundle records 2.2.0): `TT.Model` (`modules/TrackerToast.lua`) at CCN 19 and the returned function of
  `tests/perf_budgets.lua` at CCN 20; lint, tests and perf (37/37) passed. The fix, behavior unchanged:
  `2a2f238` REL: complexity: `TT.Model`'s head and detail line moved into `headline` and `detailLine`;
  the budget file's Mats bar settings-tab checks and the stepped Have mats check moved into
  `settingsTabBudgets` and `haveMatsBudget`.

## Complexity watch list

**Functions `lizard` warned on:**

None.

**Files by band:**

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `core/Compat.lua` | 1159 | Peel next (second release run in the band): the other-addon reads into a Compat family file |
| 1000–1500 (on notice) | `modules/RecipeList.lua` | 1315 | Already tracked as review 2026-12-07 G4; third release run carrying the peel (anti-pattern #53), owed |
| 1000–1500 (on notice) | `tests/test_matsbar_look.lua` | 1236 | **Newly crossed** (446 at 2.1.0); Accepted, case count, not tangle |

`modules/RecipeList.lua` (1315, unchanged since 2.1.0) has carried *Peel next* across the 2.0.0, 2.1.0
and 2.2.0 release runs; the previous run said the split was owed before this one. It is the review
finding G4 of 2026-12-07, so it stays tracked under that id, and the split of its row tooltip is
reported as owed with this release.

## Preview and simulation data

- **Answer:** Refreshed
- **Asked:** 2026-12-26, by `/dev-copilot:bump-version` (Step 1b answered by the lead, delegated by the
  owner, after the owner-ordered test/sim regeneration of 2026-12-26)
- **Files reviewed:** test-mode data `modules/TestMode.lua`, `core/Constants.lua` (`TIP_SAMPLE`, as
  discovery found it), `modules/ProfessionChooser.lua` (`SAMPLES`), plus `modules/MatsBar.lua` and
  `modules/TrackerToast.lua` (test mode's bar sample and toast preview, which TS3 touched; added to the
  heuristic's list); simulator: none (no `LibKa0s-Sim-1.0` consumer); suites `tests/test_test_mode.lua`
  (added by name; no file matched the suite patterns). The heuristic's
  `media/screenshots/showcase/social-preview.png` match is a showcase image and is left out.
- **Commits since `2.1.0-release` touching them:** 18 (non-merge), against 47 that touched `core/`,
  `modules/` or `settings/` over the same span.
- **Note:** refreshed by the 2026-12-26 test/sim re-look (`docs/test-sim/2026-12-26/`): `20ebfd0`
  (TS3-1 + TS3-2 + TS3-3: test mode follows the Locations list, and the preview card's sample skill).
  Earlier in the span `4b4d278` and `15fbbcc` (MA-06: the sample shows account totals and away mats) and
  `5200c8b` (MS-01) kept the sample in step with the features they added.

## Showcase

Showcase: captured at db04825 (2026-12-13), 76 UI commits since

Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots.

## Actions

1. `modules/RecipeList.lua`: split the row tooltip (`tipTarget` to `rowLeave`) into its own module, as
   review 2026-12-07 G4 records; carried across three release runs.
