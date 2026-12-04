# Analysis — 20261204-203759

- **Addon:** Ka0s TradeCraft 0.1.0 → 0.2.0 (release run, `"release": "0.2.0"`; the manifest's `addonVersion` reads 0.1.0 because the gate runs before the bump edits the TOC)
- **Verdict:** green
- **Commit:** 9181b09 (feat/2026-12-04-v0.2.0-feedback)
- **Previous run:** 20261204-120620

## Headline

All four suites pass at a clean HEAD (`9181b09`): lint 0/0 over 103 files, 577 passed / 3 skipped / 0 failed of 580, 18 perf scenarios, and no function above CCN 15, with `blindFiles` 0 and `crashedFiles` 0 ([`manifest.json`](manifest.json)). This is the bundle `/dev-copilot:bump-version 0.2.0` gated the v0.2.0 release on. Since the 0.1.0 record (`bc903ba`) the branch took the whole v0.2.0 plan (M0 to M7: the classification fix, the Ka0s window chrome, one Recipe tree in two placements, the Mats tree and the moves between the trees, the recipe card and prices, the shopping list on the chrome, the mats bar's macro-bar look and the item tooltips of owner ruling 8), so every figure grew. One thing to act on: `tests/test_matsbar.lua` newly crossed into the 1000–1500 band. The bundle ran under the **`forever`** kit profile only (`KA0S_KIT_CLIENT=forever`); TradeCraft is Forever-only, so no Retail run was made.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261204-120620 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 103 files | [`lint.txt`](lint.txt) | 90 → 103 files; 0/0 → 0/0 |
| tests | pass | 577 passed, 3 skipped, 0 failed, 580 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 451 → 580 cases; skipped 1 → 3; failed 0 → 0 |
| perf | pass | 18 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | 18 → 18 scenarios |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | max CCN 15 → 15, warnings 0 → 0 |

Complexity, from `manifest.json`'s `suites.complexity` and the footer of [`complexity.txt`](complexity.txt):

| Metric | Value |
|---|---|
| Total NLOC | 18990 |
| Functions | 2617 |
| Avg NLOC / function | 6.6 |
| Avg CCN | 2.4 |
| Max CCN | 15 |
| Avg tokens / function | 60.7 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 1 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

The run is sighted (`blindFiles` 0, `crashedFiles` 0), so all 2617 functions are measured. Four functions sit at the CCN 15 ceiling without crossing it ([`complexity.txt`](complexity.txt)): `spotsOf` (`core/WaypointSetup.lua`) and `memoLines` (`modules/Tooltip.lua`), as in the 0.1.0 record, and two new with v0.2.0, `TR.Paint` (`modules/TreeRows.lua`) and `paintMarks` (`modules/RecipeTree.lua`). None is a warning; they are named because the next branch added to any of them crosses.

Tests: three skips, none counted as a pass ([`tests.txt`](tests.txt)). One is the standing diagnostics opt-out case (TradeCraft keeps the default, so the opt-out branch has nothing to test). Two are new to this record and are an environment fact, not a code one: `test_vendor_sync`'s two payload comparisons need the sibling `../LibKa0s` checkout, and this run is in the worktree `#Worktrees/tradecraft-v020`, where `../LibKa0s` does not exist. So the vendored `libs/LibKa0s` and `tests/_kit` payloads were **not** compared against the v1.127.0 tag in this run. Nothing under `libs/` or `tests/_kit/` changed since the 0.1.0 record apart from the D6 question (no icon file was restored), and the 0.1.0 record compared them clean.

## What moved

- **lint:** 90 → 103 files, still 0/0 ([`lint.txt`](lint.txt)). The new files are v0.2.0's modules (`RecipeTree`, `MatsTree`, `TreeChrome`, `TreeRows`, `TreeNav`, `Prices`, `RecipeCard`, `TreeCard`, `MatsBarSlot`) and their suites, less the retired `TreePanel` / `TreeWindow`. The exclusions in `.luacheckrc` did not change.
- **tests:** 451 → 580 cases, 450 → 577 passed. The growth is the v0.2.0 suites (`test_recipe_tree`, `test_tree_chrome`, `test_tree_nav`, `test_mats_tree`, `test_recipe_card`, `test_prices`, the rewritten `test_matsbar`) and the release's version-agreement case in `test_loadorder`. [`test-cases.md`](test-cases.md) equals `docs/test-cases.md`.
- **perf:** same 18 scenarios ([`perf.txt`](perf.txt)). The tree scenarios moved because the tree's refresh now paints more: `treeRefreshOff` 0.06032 → 0.21313 ms and 24 → 56 API calls per iteration (the chrome's rows and the recipe card's paint inside the `tree` bracket), `treeBuild4Off` 0.13942 → 0.29428 ms and 44 → 68 calls, with bytes per iteration down (19306 → 3631 for `treeBuild4Off`, 91448 → 57219 for `barRefresh200Off`). `tooltipRefill` bytes rose 1120 → 2720 at the same call count. `bagStorm`, `haveMatsPass`, `settingsRead` and the bracket scenarios moved by run-to-run noise. Perf gates neither the commit nor the run; the tag gate reads it at pass.
- **complexity:** NLOC 14025 → 18990 and functions 1961 → 2617 (the addon grew by the v0.2.0 modules). Avg NLOC 6.3 → 6.6 and avg tokens 56.6 → 60.7, a small densification; avg CCN 2.4 and max CCN 15 are unchanged, and warnings stay 0.

## Complexity watch list

Functions `lizard` warned on:

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

Files by `layout-§1` band:

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `tests/test_matsbar.lua` | 1103 | newly crossed (v0.2.0's M7); accepted, case count rather than tangle (the slot look, the flyout shapes and owner ruling 8's tooltip cases); split the slot and tooltip cases into their own suite before it reaches 1300 |

## Preview and simulation data

- **Answer:** Refreshed, by this run's own re-look; **not asked of the owner**. The workflow run that made this release could not ask (non-interactive, no question tool), and owner ruling 5 removed M8's hold point. The owner confirms or corrects this answer before the merge go-ahead.
- **Asked:** 2026-12-04, not asked; recorded by `/dev-copilot:bump-version` in the v0.2.0 plan's M8.
- **Files reviewed:** `modules/TestMode.lua` (the samples for the mats bar, the Recipe tree with its footer status, the recipe card, the Mats tree with its footer status, the tracker and one item tooltip) and `tests/test_test_mode.lua`. The addon ships no simulator.
- **Commits since the previous release touching them:** 7 since `v0.1.0`: 58cc033 (the rename), 67c2c17 (one Recipe tree), 1f4d5b4 (test-mode status), 9f38ef4 (the Mats tree sample), bacc96c (test mode acts on nothing), 42b0086 (the card sample) and 0626a51.
- **Note:** every surface v0.2.0 adds or changes has a sample: the Recipe tree and its card (`TreeRoot`, `TreeStatus`, `CardSample`), the Mats tree (`MatsRoot`, `MatsStatus`), the bar's slots in the new look (`BarModel`, painted by `NS.MatsBarSlot`) and the tooltip block (`TooltipLines`, headed `TradeCraft` per owner ruling 6). The 11 `test mode:` cases pass in this run ([`tests.txt`](tests.txt)). The ids are the design mockup's WoW Forever items (Copper Bar 2840 and the rest), unchanged by the Interface line (16001).

## Actions

1. `tests/test_matsbar.lua` (1103 lines): split the slot and tooltip cases into their own suite before the file reaches 1300 lines. New here; no deviation ID.
2. Re-run `test_vendor_sync` from the main checkout (`TradeCraft/`, where `../LibKa0s` resolves) before the merge, so the vendored payloads are compared, not skipped. New here. **Done after this record (2026-12-04, M8 review fixes, tree at `2254d11`):** the kit's `VendorSync.register` was run from a scratch suite outside `tests/`, with `sibling` pointed at the real LibKa0s checkout; all three cases PASS (`libs/LibKa0s` and `tests/_kit` both match v1.127.0, the runner is 100755). No tracked file changed for it.
3. The owner confirms the preview answer above (it was not asked).
4. Reading the counts: this record's 580 total is 579 runnable cases plus the one declared skip (the diagnostics opt-out case). `docs/test-cases.md` and the README badge count the 579 runnable cases and list the declared skip apart, so they read 579. The 577 passed is 579 less the two environment skips above; in a checkout where `../LibKa0s` resolves the same tree reads 579 passed, 1 skipped, 580 total.
