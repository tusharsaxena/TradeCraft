# Analysis — 20261204-104810

- **Addon:** Ka0s TradeCraft 0.1.0 (release run, `"release": "0.1.0"`)
- **Verdict:** green
- **Commit:** 180a201 (feat/2026-12-04-v0.1.0)
- **Previous run:** 20261204-043257

## Headline

All four suites pass at a clean HEAD (`180a201`, after the M9 audit and review fixes): lint 0/0 over 90 files, 448 passed / 1 skipped / 0 failed of 449, 18 perf scenarios, and no function above CCN 15 with `blindFiles` 0 and `crashedFiles` 0 ([`manifest.json`](manifest.json)). The previous bundle measured the M1 scaffold (`3095787`, 59 commits back, per the runner's record line), so every figure moved because the addon was built in between, not because anything regressed. This bundle replaces it as the 0.1.0 release record (audit TC-04, TC-04a). The bundle ran under the **`forever`** kit profile only (`KA0S_KIT_CLIENT=forever`). TradeCraft is a Forever-only addon, load-gated out of Retail, so no Retail run was made.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261204-043257 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 90 files | [`lint.txt`](lint.txt) | files 55 → 90; still 0/0 |
| tests | pass | 448 passed, 1 skipped, 0 failed, 449 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 161 → 449 cases; skipped 1 → 1; failed 0 → 0 |
| perf | pass | 18 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | 5 → 18 scenarios |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | max CCN 14 → 15, warnings 0 → 0 |

Complexity, from `manifest.json`'s `suites.complexity` and the footer of [`complexity.txt`](complexity.txt):

| Metric | Value |
|---|---|
| Total NLOC | 14014 |
| Functions | 1959 |
| Avg NLOC / function | 6.3 |
| Avg CCN | 2.4 |
| Max CCN | 15 |
| Avg tokens / function | 56.6 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 0 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

The run is sighted (`blindFiles` 0, `crashedFiles` 0), so the 1959 functions are all measured. Two functions sit at the CCN 15 ceiling and do not cross it: `spotsOf` (`core/WaypointSetup.lua`) and `memoLines` (`modules/Tooltip.lua`) ([`complexity.txt`](complexity.txt)). Neither is a warning; they are named here because the next branch added to either one crosses.

Tests: the one skip is the kit's diagnostics opt-out case. The tests.txt line says this addon keeps the default (`Kit.diagnostics.enablesLogging` is not false), so the opt-out branch has nothing to test, and the case above it covers the default. The skip is a standing fact, the same one the previous run reported. It is not counted as a pass.

## What moved

- **lint:** scope grew from 55 to 90 files ([`lint.txt`](lint.txt)), still 0/0. The `.luacheckrc` exclusions are the same six paths (`libs/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `_dev/`, `tests/_kit/`; RESULTS.md `## Lint`).
- **tests:** 161 → 449 cases, 160 → 448 passed. M2 to M9 each added suites (data core, pips, badges, tree, bar, tooltips, shopping, tracker, waypoints, settings, test mode, probe, diagnostics, and the audit and review fixes). The 1 skip is unchanged.
- **perf:** 5 → 18 scenarios ([`perf.txt`](perf.txt)). The five carried over ran against scaffold stubs before and the real modules now, so their per-iteration figures are not comparable: `treeRefreshOff` 0.00383 → 0.06881 ms with 0 → 24 API calls, and `barRefreshOff` 0.02522 → 0.07360 ms. `settingsRead` is flat (0.00045 → 0.00048 ms, 0 bytes). The 13 new scenarios are baselines: bag storm, a depth-4 tree build, a 200-item bar refresh, tooltip refill, the Have mats pass, the recipe index build (5.56880 ms, 1775239 bytes per build) and the bracket's own off and absent cost. Each Off/On pair differs by the bracket's few extra API calls (for example `tooltipRefill` 70 → 80) and stays within the noise on time.
- **complexity:** NLOC 3834 → 14014 and functions 655 → 1959 because the addon grew. Avg NLOC rose from 4.6 to 6.3 and Avg CCN from 2.0 to 2.4: the real modules are denser than the scaffold's stubs, and the average is still low. Max CCN 14 → 15, with warnings still at 0. Band, over-cap, blind and crashed counts stay 0.

## Complexity watch list

Functions `lizard` warned on:

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

Files by `layout-§1` band:

| Band | File | LOC | Disposition |
|---|---|---|---|

None.

## Preview and simulation data

- **Answer:** Current
- **Asked:** 2026-12-04, by hand (plan M9 Step 2, the 0.1.0 release record ahead of M10's `/dev-copilot:bump-version`)
- **Files reviewed:** `modules/TestMode.lua` (the mockup samples for the mats bar, the Mats tree window, the tracker and one item tooltip) and `tests/test_test_mode.lua`. The addon ships no simulator.
- **Commits since the previous release touching them:** no release has been tagged yet. Since the previous release-labeled bundle (`3095787`) there are 3: efa1055, 603b099 and 5d9bd53.
- **Note:** test mode was written in M8 (603b099) against the finished surfaces, and every surface it previews draws the sample through its own render path. Its ten `test mode:` cases and the skin-switch cases pass in this run ([`tests.txt`](tests.txt)). The M9 fixes (category drag list, slot tooltip placement, footer, crafts possible) changed render paths the samples already go through, not the sample data.

## Actions

None from this run. All four suites pass, nothing crossed a threshold, and nothing is blind or crashed. The owner items in the plan (TC-06, the Mats tree's half of TC-07, window strata) come from the audit and review and are not figures in this run. M10 re-vendors LibKa0s from its tag, which changes `libs/` and `tests/_kit/`. That release bump re-runs this battery and records its own bundle.
