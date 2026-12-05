# Analysis — 20261205-144629

- **Addon:** Ka0s TradeCraft 0.2.0 (non-release run, `"release": null`, label `recipe tree round 3 R5`)
- **Verdict:** green
- **Commit:** 3f820d3 (feat/2026-12-05-recipe-tree-round3), clean
- **Previous run:** 20261205-023503

## Headline

All four suites pass at a clean `3f820d3`, Recipe Tree round 3's R5: lint 0/0 over 119 files, 691 passed / 1 skipped / 0 failed of 692, 18 perf scenarios, and no function above CCN 15, with `blindFiles` 0 and `crashedFiles` 0 ([`manifest.json`](manifest.json)). Since the window redo's R7 record (`a1a1e7b`) the reopen tab and round 3 (R1 to R5) added 6 Lua files and removed 2 (the Mats tree and its suite), and added 50 cases and 2289 NLOC. Before this record, a first run at `34e3191` (not kept: it was never committed and measured a tree this commit changed) read two functions above CCN 15 that the bare `lizard` gate had missed; `3f820d3` split them, and this record is the result. The one thing worth a look is perf: the Recipe tree's refresh and build scenarios make more API calls per iteration (see What moved); perf gates neither this run nor the commit. The bundle ran under the **`forever`** kit profile only (`KA0S_KIT_CLIENT=forever`). TradeCraft is Forever-only, so no Retail run was made. No version bump: the owner has not asked for one.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261205-023503 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 119 files | [`lint.txt`](lint.txt) | 115 → 119 files; 0/0 → 0/0 |
| tests | pass | 691 passed, 1 skipped, 0 failed, 692 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 642 → 692 cases; passed 641 → 691; skipped 1 → 1; failed 0 → 0 |
| perf | pass | 18 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | 18 → 18 scenarios; the tree scenarios grew in API calls (below) |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | max CCN 15 → 15, warnings 0 → 0, band files 0 → 0 |

Complexity, from `manifest.json`'s `suites.complexity` and the footer of [`complexity.txt`](complexity.txt):

| Metric | Value |
|---|---|
| Total NLOC | 24743 |
| Functions | 3220 |
| Avg NLOC / function | 7.1 |
| Avg CCN | 2.5 |
| Max CCN | 15 |
| Avg tokens / function | 66.8 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 0 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

The run is sighted (`blindFiles` 0, `crashedFiles` 0), so all 3220 functions are measured. Three functions sit at the CCN 15 ceiling without crossing it ([`complexity.txt`](complexity.txt)): `spotsOf` (`core/WaypointSetup.lua`), `memoLines` (`modules/Tooltip.lua`) and `costLines` (`modules/TreeCard.lua`), all three carried from the previous record. `paintMarks` (`modules/RecipeTree.lua`), at 15 in the previous record, is no longer at the ceiling since round 3 R2 took the swap mark out of it. None is a warning.

The sighted shadow matters here. The repo's quick gate line, `lizard -C 15 -w core modules settings defaults locales`, runs the bare `lizard`, which is blind past Lua's `#` operator. It read `givesLines` (`modules/TreeCardList.lua`, round 3 R3) and the bar case in `tests/test_recipe_card_layout.lua` (round 3 R1) as under 15. The runner's sanitized shadow measured them at 18 and 16 in the uncommitted first run, and `3f820d3` split both (`vendorLines`, and two assertion helpers in the suite). The kit's `test_lizard_sighted` suite runs on every gate, but it did not catch the two either.

Tests: one skip, not counted as a pass ([`tests.txt`](tests.txt)). It is the standing diagnostics opt-out case: TradeCraft keeps the default, so the opt-out branch has nothing to test. The run had the sibling `../LibKa0s` checkout (a temporary link beside the worktree, removed after the run), so the vendor-sync comparisons ran and passed: `libs/LibKa0s/` and `tests/_kit/` match LibKa0s v1.127.0. Without that link the same suite reports 689 passed and 3 skipped.

## What moved

- **lint:** 115 → 119 files, still 0/0 ([`lint.txt`](lint.txt)). Added: `modules/ReagentCard.lua`, `modules/TreeCardList.lua`, `modules/TreeReopen.lua`, `tests/test_reagent_card.lua`, `tests/test_tree_fold.lua`, `tests/test_tree_reopen.lua`. Removed: `modules/MatsTree.lua` and `tests/test_mats_tree.lua` (round 3 R4). `.luacheckrc`'s exclusions did not change.
- **tests:** 642 → 692 total. The new cases are the reopen tab's (`test_tree_reopen`) and round 3's: the skill bar, icon header and row ↗ (R1); the 820 px window, separated pane and fold (`test_tree_fold`, R2); the reagent card's Sources and Used in tabs (`test_reagent_card`, R3); the Mats tree's retirement, the mat view and the 2 → 3 migration (R4), less the retired `test_mats_tree` suite; and R5's three doc cases (`test_docs.lua`). [`test-cases.md`](test-cases.md) lists 691 runnable cases plus the declared skip, and `docs/test-cases.md` and the README badge read 691.
- **perf:** the same 18 scenarios ([`perf.txt`](perf.txt); the previous figures from `20261205-023503/perf.txt`). The Recipe tree's scenarios make more API calls: `treeRefreshOff` 62 → 118 API calls per iteration (0.28861 → 0.38679 ms) while its allocation fell 15513.6 → 2980.0 bytes, and `treeBuild4Off` 78 → 120 API calls (0.37548 → 0.46172 ms; bytes 15360.5 → 15618.1). That fits round 3's always-visible ↗ on every item row and the icon header's reads per paint, but nobody has profiled it. The mats bar's scenarios did not move in API calls (`barRefresh200Off` 356 → 356; bytes 104944.8 → 104272.7), and neither did `bagStorm` (222), `tooltipRefill` (40) or `haveMatsPass` (440). The zero-overhead pin held: `bracketOff` and `bracketAbsent` allocate 0.0 bytes. The timings only make sense compared within one run. Perf gates neither the run nor the commit, and the tag gate needs it at pass.
- **complexity:** NLOC 22454 → 24743 and functions 2986 → 3220. Avg NLOC 6.9 → 7.1 and avg tokens 64.2 → 66.8 (slightly longer functions on average), avg CCN 2.5 → 2.5, max CCN 15 → 15, warnings 0 → 0, band files 0 → 0.

## Complexity watch list

Functions `lizard` warned on:

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

Files by `layout-§1` band:

| Band | File | LOC | Disposition |
|---|---|---|---|

None.

## Actions

1. `modules/TreeRows.lua`, `modules/TreeCard.lua`: profile `treeRefresh` and `treeBuild4` (`tests/perf.lua`) and decide whether the per-paint API calls round 3 added (62 → 118 and 78 → 120) are needed, for example by reading each row's mark state once per paint. This is a new action with no deviation ID or review finding behind it.
2. The repo's quick complexity gate line (`lizard -C 15 -w core modules settings defaults locales`, in the round 3 plan's gate) is the bare `lizard` and missed two functions above 15. The standard names `bash tests/_kit/run-automated-tests.sh --suite complexity` as the only command a gate line quotes (automated-tests-§3); future plans should quote that. New here.
3. Carried from `20261205-023503`: profile the mats bar's `barRefresh200` and `barRefresh` scenarios (its action 1), and have the owner confirm the preview answer recorded in `20261204-212117` (its action 2).
