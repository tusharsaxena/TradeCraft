# Analysis — 20261207-095823

- **Addon:** Ka0s TradeCraft 0.2.0 (non-release run, `"release": null`, no label)
- **Verdict:** green
- **Commit:** fa17fed (review/2026-12-07-sweep), clean
- **Previous run:** 20261205-144629

## Headline

All four suites pass at a clean `fa17fed`, the tip of the 2026-12-07 review sweep (groups G1 to G7): lint 0/0 over 126 files, 770 passed / 1 skipped / 0 failed of 771, 18 perf scenarios, and no function above CCN 15, with `blindFiles` 0 and `crashedFiles` 0 ([`manifest.json`](manifest.json)). Since the previous record (`3f820d3`, 41 commits back) the addon grew by 7 Lua files, 79 cases and 2821 NLOC. One file is now in the layout-§1 1000–1500 band, `modules/RecipeList.lua` at 1024 lines. It is newly crossed, and its disposition (peel next) is the one carried from G4 of the sweep plan. The bundle ran under the **`forever`** kit profile only (`KA0S_KIT_CLIENT=forever`). TradeCraft is Forever-only, so no Retail run was made. No version bump: none was asked for.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261205-144629 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 126 files | [`lint.txt`](lint.txt) | 119 → 126 files; 0/0 → 0/0 |
| tests | pass | 770 passed, 1 skipped, 0 failed, 771 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 692 → 771 cases; passed 691 → 770; skipped 1 → 1; failed 0 → 0 |
| perf | pass | 18 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | 18 → 18 scenarios; the tree scenarios' API calls fell and `treeRefresh` allocates more (below) |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | max CCN 15 → 15, warnings 0 → 0, band files 0 → 1 |

Complexity, from `manifest.json`'s `suites.complexity` and the footer of [`complexity.txt`](complexity.txt):

| Metric | Value |
|---|---|
| Total NLOC | 27564 |
| Functions | 3568 |
| Avg NLOC / function | 7.2 |
| Avg CCN | 2.5 |
| Max CCN | 15 |
| Avg tokens / function | 68.0 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 1 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

The run is sighted (`blindFiles` 0, `crashedFiles` 0), so all 3568 functions were measured, and **0 functions are above CCN 15**. Four functions sit at the CCN 15 ceiling without crossing it ([`complexity.txt`](complexity.txt)): `spotsOf` (`core/WaypointSetup.lua`) and `memoLines` (`modules/Tooltip.lua`), both carried over, plus `hostShown` (`modules/RecipeTree.lua`, 13 → 15) and `rollupText` (`modules/TreeView.lua`, 14 → 15), which rose since the previous record. `costLines` (`modules/TreeCard.lua`) dropped off the ceiling (15 → 7). The review's two over-15 functions, `rowEnter` (`modules/RecipeList.lua`) and `TR.CountText` (`modules/TreeRows.lua`), measure 6 and 12 after G4's extracted helpers (`e70f9d7`). No function here is a warning.

Tests: one skip, which is not counted as a pass ([`tests.txt`](tests.txt)). It is the standing diagnostics opt-out case: TradeCraft keeps the default, so the opt-out branch has nothing to test. The sibling `../LibKa0s` checkout was present, so the vendor-sync comparisons ran and passed.

## What moved

- **lint:** 119 → 126 files, still 0/0 ([`lint.txt`](lint.txt)). Added: `core/CompatMerchant.lua` (G4's Compat split), `modules/Holdings.lua` (bank and alts holdings), `tests/test_holdings.lua`, and G4's suite splits `tests/test_shopping_window.lua`, `tests/test_recipe_list_tip.lua`, `tests/shopping_env.lua` and `tests/recipelist_env.lua`. Nothing was removed. `.luacheckrc`'s six exclusions did not change.
- **tests:** 692 → 771 total, passed 691 → 770, skipped 1 → 1, failed 0 → 0. The new cases come from the work between the two records (holdings, shopping and the recipe list's row tooltip) and from the sweep's test-first fixes in G1 to G7. G4 moved cases unchanged between files. [`test-cases.md`](test-cases.md) is the inventory.
- **perf:** the same 18 scenarios ([`perf.txt`](perf.txt); the previous figures are from `20261205-144629/perf.txt`). The previous record's action 1, the Recipe tree's per-paint API calls, moved the right way: `treeRefreshOff` 118 → 108 API calls per iteration and `treeBuild4Off` 120 → 90, with `treeBuild4Off`'s allocation down 15618.1 → 4572.6 bytes. `treeRefreshOff`'s allocation went up instead, 2980.0 → 14216.5 bytes per iteration. This fits the holdings work (G1/G2 key a holdings cache on the bag generation) but nobody has profiled it. `bagStormOff` 222 → 223 and `barRefresh200Off` 356 → 357 API calls are effectively flat. `tooltipRefill` (40) and `haveMatsPass` (440) did not move. The zero-overhead pin held: `bracketOff` and `bracketAbsent` allocate 0.0 bytes. Timings rose about 15–20% across scenarios that did no more work (`settingsRead` 0.00049 → 0.00057 ms), so read them as host noise. Compare timings only within one run. Perf gates neither the run nor the commit, and the tag gate needs it at pass.
- **complexity:** NLOC 24743 → 27564 and functions 3220 → 3568. Avg NLOC 7.1 → 7.2 and avg tokens 66.8 → 68.0: functions are slightly longer on average. Avg CCN stayed 2.5 → 2.5, so the code did not get denser. Max CCN 15 → 15, warnings 0 → 0. Band files went 0 → 1: `modules/RecipeList.lua` grew from 465 lines at `3f820d3` to 1024.

## Complexity watch list

Functions `lizard` warned on:

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

Files by `layout-§1` band:

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `modules/RecipeList.lua` | 1024 | **Peel next** (newly crossed): split the row tooltip (THE ROW'S TOOLTIP: `tipTarget` to `rowLeave`, its bar, width and holdings helpers) into its own module. The file is at 1024 after the C05 `rowEnter` extraction (review 2026-12-07, plan G4) |

G4 resolved the review's other three band files before this record, so none of them is a row: `tests/test_shopping.lua` (1162) and `tests/test_recipe_list.lua` (1160) were each split in two over a shared env file, and `core/Compat.lua` (1002) split into the root and `core/CompatMerchant.lua` (`f641b93`).

## Actions

1. `modules/RecipeList.lua`: peel the row tooltip into its own module, per the band disposition above. Tracked as review finding C05 (2026-12-07), sweep plan G4.
2. `modules/TreeRows.lua` / `modules/Holdings.lua`: profile `treeRefresh` (`tests/perf.lua`), whose allocation rose 2980.0 → 14216.5 bytes per iteration. This action is new here.
3. Carried from `20261205-144629`: its action 2 (plan gate lines should quote `bash tests/_kit/run-automated-tests.sh --suite complexity`) and its action 3 (the mats bar's `barRefresh200` profiling, and the owner's confirmation of the preview answer recorded in `20261204-212117`). Its action 1 (the tree's per-paint API calls) is partly answered by the drop above.
