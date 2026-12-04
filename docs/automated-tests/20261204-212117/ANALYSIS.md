# Analysis — 20261204-212117

- **Addon:** Ka0s TradeCraft 0.2.0 (release run, `"release": "0.2.0"`, `addonVersion` 0.2.0: the bump landed in `688364b`, so this record re-measures an already-bumped tree)
- **Verdict:** green
- **Commit:** b85f5d7 (feat/2026-12-04-v0.2.0-feedback), clean
- **Previous run:** 20261204-203759

## Headline

All four suites pass at a clean `b85f5d7`: lint 0/0 over 103 files, 583 passed / 1 skipped / 0 failed of 584, 18 perf scenarios, and no function above CCN 15, with `blindFiles` 0 and `crashedFiles` 0 ([`manifest.json`](manifest.json)). This is the v0.2.0 release record re-run at the final HEAD after the v0.2.0 audit and review fixes (audit TC-04, review F-002). The previous record measured `9181b09`, 14 commits back. The one skip is the standing diagnostics opt-out case. Both `test_vendor_sync` payload comparisons ran and passed this time, so `libs/LibKa0s/` (the D6 icon restore in `500702d` included) and `tests/_kit/` match LibKa0s v1.127.0 byte for byte. Nothing new to act on. The bundle ran under the **`forever`** kit profile only (`KA0S_KIT_CLIENT=forever`). TradeCraft is Forever-only, so no Retail run was made.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261204-203759 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 103 files | [`lint.txt`](lint.txt) | 103 → 103 files; 0/0 → 0/0 |
| tests | pass | 583 passed, 1 skipped, 0 failed, 584 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 580 → 584 cases; passed 577 → 583; skipped 3 → 1; failed 0 → 0 |
| perf | pass | 18 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | 18 → 18 scenarios |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | max CCN 15 → 15, warnings 0 → 0 |

Complexity, from `manifest.json`'s `suites.complexity` and the footer of [`complexity.txt`](complexity.txt):

| Metric | Value |
|---|---|
| Total NLOC | 19074 |
| Functions | 2622 |
| Avg NLOC / function | 6.6 |
| Avg CCN | 2.4 |
| Max CCN | 15 |
| Avg tokens / function | 60.8 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 1 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

The run is sighted (`blindFiles` 0, `crashedFiles` 0), so all 2622 functions are measured. The same four functions as in the previous record sit at the CCN 15 ceiling without crossing it ([`complexity.txt`](complexity.txt)): `spotsOf` (`core/WaypointSetup.lua`), `TR.Paint` (`modules/TreeRows.lua`), `memoLines` (`modules/Tooltip.lua`) and `paintMarks` (`modules/RecipeTree.lua`, moved down three lines by the F-001 flag). None is a warning.

Tests: one skip, not counted as a pass ([`tests.txt`](tests.txt)). It is the standing diagnostics opt-out case: TradeCraft keeps the default, so the opt-out branch has nothing to test. The previous record's two environment skips are gone. This run had the sibling `../LibKa0s` checkout, and all three vendor-sync cases PASS: `libs/LibKa0s is the LibKa0s release CLAUDE.md says this addon bundles`, `tests/_kit is the test kit that shipped with that release`, and `the automated-test runner is recorded executable (100755)`.

## What moved

- **lint:** 103 files, still 0/0 ([`lint.txt`](lint.txt)). The fixes added no Lua file, and `.luacheckrc`'s exclusions did not change.
- **tests:** 580 → 584 total. That is four new cases: the two F-001 cases (closing test mode's sample Recipe tree writes no `tree.open`, and a player show during test mode makes its close count again), the TC-15 static case (every `SetFrameLevel` offset names a `LAYERS.LEVEL` member), and the F-008 case (a locked drag stop saves no point). Passed 577 → 583 adds those four plus the two vendor-sync comparisons that skipped before. [`test-cases.md`](test-cases.md) equals `docs/test-cases.md` (583 runnable plus the declared skip). The README badge reads 583/583.
- **perf:** the same 18 scenarios ([`perf.txt`](perf.txt)). The API counts per iteration did not move in any scenario. `tooltipRefill` bytes per iteration fell 2720.3 → 1120.3 (Off) and 2720.3 → 1121.7 (On), in line with F-003's reorder of `refillExtras`. `treeBuild4Off` bytes went 3630.6 → 4380.7 and `treeRefreshOff` 6201.4 → 6998.7, with no change in API calls. Timings moved within run-to-run noise (`treeRefreshOff` 0.21313 → 0.21543 ms; `recipeIndexBuild` 6.50460 → 5.46940 ms). The zero-overhead pin held: `bracketOff` and `bracketAbsent` allocate 0.0 bytes. Perf gates neither the commit nor the run, and the tag gate reads it at pass.
- **complexity:** NLOC 18990 → 19074 and functions 2617 → 2622, from the new cases and the small fixes. Avg NLOC 6.6, avg CCN 2.4 and max CCN 15 did not change. Avg tokens went 60.7 → 60.8. Warnings stay 0.

## Complexity watch list

Functions `lizard` warned on:

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

Files by `layout-§1` band:

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `tests/test_matsbar.lua` | 1125 | newly crossed (v0.2.0's M7); accepted, case count rather than tangle; split the slot and tooltip cases into their own suite before 1300 |

It grew 1103 → 1125 with the TC-15 static case. This is its second release record as Accepted, both for 0.2.0, so it is not yet at the three-release shelf life.

## Preview and simulation data

- **Answer:** Refreshed, carried forward from `20261204-203759`. It is **still not confirmed by the owner**: this re-run was made by a non-interactive session that could not ask.
- **Asked:** 2026-12-04, not asked. The re-run came from the v0.2.0 audit (TC-04) and review (F-002), not from `/dev-copilot:bump-version`.
- **Files reviewed:** `modules/TestMode.lua` and `tests/test_test_mode.lua`. The addon ships no simulator.
- **Commits since the previous release touching them:** 0 since the previous record (`git log 9181b09..b85f5d7` touches neither file). F-001 (`e3159df`) changed how the Recipe tree treats test mode's own window (`modules/RecipeTree.lua`), not the sample data.
- **Note:** the samples are unchanged from the previous record's re-look. The `test mode:` cases pass in this run ([`tests.txt`](tests.txt)).

## Actions

1. `tests/test_matsbar.lua` (1125 lines): split the slot and tooltip cases into their own suite before the file reaches 1300 lines. Carried from `20261204-203759`, action 1; no deviation ID.
2. The owner confirms the preview answer above. Carried from `20261204-203759`, action 3.
