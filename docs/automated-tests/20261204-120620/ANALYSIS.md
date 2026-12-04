# Analysis — 20261204-120620

- **Addon:** Ka0s TradeCraft 0.1.0 (release run, `"release": "0.1.0"`)
- **Verdict:** green
- **Commit:** bc903ba (feat/2026-12-04-v0.1.0)
- **Previous run:** 20261204-104810

## Headline

All four suites pass at a clean HEAD (`bc903ba`, the LibKa0s v1.127.0 re-vendor): lint 0/0 over 90 files, 450 passed / 1 skipped / 0 failed of 451, 18 perf scenarios, and no function above CCN 15, with `blindFiles` 0 and `crashedFiles` 0 ([`manifest.json`](manifest.json)). This is the bundle `/dev-copilot:bump-version 0.1.0` gated the tag on, and it replaces 20261204-104810 as the 0.1.0 release record. That bundle measured `180a201`, five commits back. Since then the branch took the window-strata ruling (`1d5db51`), the owner-rulings doc (`1843016`), the plan ledger and the re-vendor. The bundle ran under the **`forever`** kit profile only (`KA0S_KIT_CLIENT=forever`). TradeCraft is a Forever-only addon, load-gated out of Retail, so no Retail run was made.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261204-104810 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 90 files | [`lint.txt`](lint.txt) | unchanged |
| tests | pass | 450 passed, 1 skipped, 0 failed, 451 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 449 → 451 cases; skipped 1 → 1; failed 0 → 0 |
| perf | pass | 18 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | 18 → 18 scenarios |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | max CCN 15 → 15, warnings 0 → 0 |

Complexity, from `manifest.json`'s `suites.complexity` and the footer of [`complexity.txt`](complexity.txt):

| Metric | Value |
|---|---|
| Total NLOC | 14025 |
| Functions | 1961 |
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

The run is sighted (`blindFiles` 0, `crashedFiles` 0), so all 1961 functions are measured. The same two functions as last run sit at the CCN 15 ceiling without crossing it: `spotsOf` (`core/WaypointSetup.lua`) and `memoLines` (`modules/Tooltip.lua`) ([`complexity.txt`](complexity.txt)). Neither is a warning; they are named because the next branch added to either one crosses.

Tests: the one skip is the kit's diagnostics opt-out case. TradeCraft keeps the default (`Kit.diagnostics.enablesLogging` is not false), so the opt-out branch has nothing to test, and the case above it covers the default. It is the same standing skip the previous run reported, and it is not counted as a pass.

## What moved

- **lint:** 90 files, 0/0, as before ([`lint.txt`](lint.txt)). The re-vendor changed only `libs/` and `tests/_kit/` (both excluded by `.luacheckrc`) and the `tests/test_vendor_sync.lua` registration, which is in scope and clean.
- **tests:** 449 → 451 cases, 448 → 450 passed. `1d5db51` added one case each to `tests/test_shopping.lua` and `tests/test_tree_window.lua`, holding both windows at HIGH strata. `test_vendor_sync` still has 3 cases, now through the kit's default provenance pattern against the v1.127.0 tag. [`test-cases.md`](test-cases.md) equals `docs/test-cases.md`.
- **perf:** same 18 scenarios ([`perf.txt`](perf.txt)). The code under measurement did not change apart from the strata constants, so the time differences are run-to-run noise: `bagStormOff` 0.47253 → 0.42569 ms, `barRefresh200Off` 0.95373 → 0.84819 ms, `recipeIndexBuild` 5.56880 → 5.87720 ms. API calls per iteration are identical in every scenario. Bytes per iteration are identical apart from `bagStorm` and `barRefresh`, which moved by under 6% and 0.3%.
- **complexity:** NLOC 14014 → 14025 and functions 1959 → 1961, from `1d5db51`'s strata wiring. Averages, max CCN and every count are unchanged.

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
- **Asked:** 2026-12-04, by `/dev-copilot:bump-version` in the M10 release run. The answer is the owner's from earlier today, recorded in bundle 20261204-104810 for this same 0.1.0 release. The run could not ask again (non-interactive), and nothing it covers has changed since.
- **Files reviewed:** `modules/TestMode.lua` (the mockup samples for the mats bar, the Mats tree window, the tracker and one item tooltip) and `tests/test_test_mode.lua`. The addon ships no simulator.
- **Commits since the previous release touching them:** no release has been tagged yet. Since the previous release-labeled bundle (`180a201`) there are 0. Since the scaffold (`3095787`) there are 3: efa1055, 603b099 and 5d9bd53.
- **Note:** the only code change since the owner's answer is `1d5db51`, which moves the Mats tree and shopping windows to HIGH strata. That changes the windows' layer, not any sample or render path. The ten `test mode:` cases pass in this run ([`tests.txt`](tests.txt)).

## Actions

None from this run. All four suites pass, nothing crossed a threshold, and nothing is blind or crashed. The release gate passes on this manifest, and the tag v0.1.0 goes on the commit that records this bundle.
