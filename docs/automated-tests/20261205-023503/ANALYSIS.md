# Analysis — 20261205-023503

- **Addon:** Ka0s TradeCraft 0.2.0 (non-release run, `"release": null`, label `window redo R7, pre-merge (no bump)`)
- **Verdict:** green
- **Commit:** a1a1e7b (feat/2026-12-04-window-redo), clean
- **Previous run:** 20261204-212117

## Headline

All four suites pass at a clean `a1a1e7b`, the window redo's R7 docs-sync commit: lint 0/0 over 115 files, 641 passed / 1 skipped / 0 failed of 642, 18 perf scenarios, and no function above CCN 15, with `blindFiles` 0 and `crashedFiles` 0 ([`manifest.json`](manifest.json)). Since the v0.2.0 record (`b85f5d7`) the window redo (R1 to R7) added 12 Lua files, 58 cases and 3380 NLOC, and split `tests/test_matsbar.lua` out of the 1000–1500 band, so the band is now empty. The one thing worth a look is perf: the mats bar's refresh scenarios do more API calls and allocate more per iteration than before (see What moved); perf gates neither this run nor the commit. The bundle ran under the **`forever`** kit profile only (`KA0S_KIT_CLIENT=forever`). TradeCraft is Forever-only, so no Retail run was made. No version bump: the owner has not asked for one.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261204-212117 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 115 files | [`lint.txt`](lint.txt) | 103 → 115 files; 0/0 → 0/0 |
| tests | pass | 641 passed, 1 skipped, 0 failed, 642 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 584 → 642 cases; passed 583 → 641; skipped 1 → 1; failed 0 → 0 |
| perf | pass | 18 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | 18 → 18 scenarios; the bar scenarios grew (below) |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | max CCN 15 → 15, warnings 0 → 0, band files 1 → 0 |

Complexity, from `manifest.json`'s `suites.complexity` and the footer of [`complexity.txt`](complexity.txt):

| Metric | Value |
|---|---|
| Total NLOC | 22454 |
| Functions | 2986 |
| Avg NLOC / function | 6.9 |
| Avg CCN | 2.5 |
| Max CCN | 15 |
| Avg tokens / function | 64.2 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 0 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

The run is sighted (`blindFiles` 0, `crashedFiles` 0), so all 2986 functions are measured. Four functions sit at the CCN 15 ceiling without crossing it ([`complexity.txt`](complexity.txt)): `spotsOf` (`core/WaypointSetup.lua`), `memoLines` (`modules/Tooltip.lua`) and `paintMarks` (`modules/RecipeTree.lua`), all three carried from the previous record, and `costLines` (`modules/TreeCard.lua`), new at the ceiling with R2's cost table. `TR.Paint` (`modules/TreeRows.lua`), at 15 in the previous record, is no longer at the ceiling after R1's band split. None is a warning.

Tests: one skip, not counted as a pass ([`tests.txt`](tests.txt)). It is the standing diagnostics opt-out case: TradeCraft keeps the default, so the opt-out branch has nothing to test. The run had the sibling `../LibKa0s` checkout (a temporary link beside the worktree, removed after the run), so the vendor-sync comparisons ran and passed: `libs/LibKa0s/` and `tests/_kit/` match LibKa0s v1.127.0.

## What moved

- **lint:** 103 → 115 files, still 0/0 ([`lint.txt`](lint.txt)). The 12 new files are the window redo's: `modules/MatsBarItems.lua`, `modules/TrackerRows.lua`, `modules/TreeCardBar.lua`, `settings/PageMatsBar.lua`, `settings/PageMatsBarItems.lua`, and the suites and fixtures `tests/card_env.lua`, `tests/matsbar_env.lua`, `tests/test_docs.lua`, `tests/test_matsbar_items.lua`, `tests/test_matsbar_layout.lua`, `tests/test_matsbar_look.lua`, `tests/test_recipe_card_layout.lua`. `.luacheckrc`'s exclusions did not change.
- **tests:** 584 → 642 total. The 58 new cases are R1 to R6's (the Recipe tree's width, bands, go column and shop mark; the card's sections, bar and cost table; the tooltip's two lines; the tracker HUD; the mats bar's Layout, Look and Items tabs, its resolver, menus and the orientation migration) and R7's five doc-sync cases (`test_docs.lua`). [`test-cases.md`](test-cases.md) lists 641 runnable cases plus the declared skip, and `docs/test-cases.md` and the README badge read 641.
- **perf:** the same 18 scenarios ([`perf.txt`](perf.txt); the previous figures from `20261204-212117/perf.txt`). The mats bar's scenarios grew in work, not only in time: `barRefresh200Off` 207 → 356 API calls and 57231.4 → 104944.8 bytes per iteration (0.98264 → 3.33554 ms), `barRefreshOff` 0 → 8 API calls and 3165.4 → 13077.1 bytes (0.07551 → 0.18229 ms), and `bagStormOff` 34646.3 → 60493.9 bytes (0.42117 → 1.33382 ms, API 221 → 222). This matches what R5 and R6 added to each rebuild (the Look tab's reads, the quality reads for the slot edge and sort, the item resolver over Always show and the overrides, the per-slot desaturation), but it has not been profiled. `treeRefreshOff` 6998.7 → 15513.6 bytes (API 56 → 62) and `treeBuild4Off` 4380.7 → 15360.5 bytes (API 68 → 78) grew with R1's bands and go column. `tooltipRefillOff` fell 70 → 40 API calls (R3's shorter block). `haveMatsPass` did not move in API or bytes. The zero-overhead pin held: `bracketOff` and `bracketAbsent` allocate 0.0 bytes. Timings are for orientation within a run; perf gates neither the run nor the commit, and the tag gate reads it at pass.
- **complexity:** NLOC 19074 → 22454 and functions 2622 → 2986. Avg NLOC 6.6 → 6.9, avg CCN 2.4 → 2.5, avg tokens 60.8 → 64.2: slightly denser on average, with max CCN 15 unchanged and warnings still 0. Files in the 1000–1500 band 1 → 0: `tests/test_matsbar.lua` was split in R5 (`8df6e90`), which closes the previous record's action 1.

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

1. `modules/MatsBar.lua`, `modules/MatsBarItems.lua`, `modules/MatsBarSlot.lua`: profile `barRefresh200` and `barRefresh` (`tests/perf.lua`) and decide whether the per-rebuild API calls and allocations R5 and R6 added are owed (for example, reading `Look()` and the quality once per rebuild rather than per slot). New here; no deviation ID or review finding owns it.
2. The owner confirms the preview answer recorded in `20261204-212117`. Carried from that record's action 2 (a non-release run carries no preview section of its own).
