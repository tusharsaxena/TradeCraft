# Analysis — 20261210-234344

- **Addon:** TradeCraft 0.2.0 → 2.0.0 (release run, `"release": "2.0.0"`)
- **Verdict:** green
- **Commit:** cb806d4 (feat/2026-12-10-release-2.0.0)
- **Previous run:** 20261209-220036

## Headline

This is the 2.0.0 release run, and all four suites pass at a clean `cb806d4`: lint 0/0 over 127 files, 816 passed / 1 skipped / 0 failed of 817, 30 perf scenarios, and complexity at **0 warnings, max CCN 15**, with `blindFiles` 0 and `crashedFiles` 0 ([`manifest.json`](manifest.json)). The six release-gate conditions (automated-tests-§3) all hold. The run used the **`forever`** kit profile (`KA0S_KIT_CLIENT=forever`), the only profile a Forever-only addon runs, so no Retail run was made. Since the previous run the suite gained four cases and perf gained two scenarios, both from the 2026-12-10 perf-findings work. Nothing here needs action before the tag.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261209-220036 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 127 files | [`lint.txt`](lint.txt) | 127 → 127 files; 0/0 → 0/0 |
| tests | pass | 816 passed, 1 skipped, 0 failed, 817 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 813 → 817 cases; four added, none removed |
| perf | pass | 30 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | 28 → 30 scenarios (`barRelayout200Off`, `barRelayout200On` added) |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | max CCN 15 → 15, warnings 0 → 0 |

Complexity, from `manifest.json`'s `suites.complexity` and the footer of [`complexity.txt`](complexity.txt):

| Metric | Value |
|---|---|
| Total NLOC | 28989 |
| Functions | 3727 |
| Avg NLOC / function | 7.3 |
| Avg CCN | 2.6 |
| Max CCN | 15 |
| Avg tokens / function | 68.5 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 1 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

The complexity figures are sighted: `blindFiles` and `crashedFiles` are both 0, so every file was measured. The four functions at exactly CCN 15 (`spotsOf` in `core/WaypointSetup.lua`, `memoLines` in `modules/Tooltip.lua`, `hostShown` in `modules/RecipeTree.lua`, `rollupText` in `modules/TreeView.lua`) are the same four the previous run had at 15. They sit at the threshold, not above it.

The one skipped case is the same as in the previous run, and it carries its reason ([`tests.txt`](tests.txt), line 753: *diagnostics contract: an addon that opts out lands the report and leaves logging off*). TradeCraft keeps the default, so the case does not apply, and the case above it holds the behavior. It is a pre-existing condition, not a regression, and it is counted in neither passed nor failed. The suite's status is `pass`.

## What moved

Fourteen commits separate this run from the previous one (`fca9994..cb806d4`, five of them merges): the 2026-12-10 side findings (LibKa0s v1.130.1 re-vendor), the CurseForge project id and README title, an in-game perf capture, and the perf-findings remediation (`6ab0939`, `620180b`) with the LibKa0s v1.131.0 re-vendor (`63999ca`).

- **lint:** unchanged, 0/0 over 127 files.
- **tests:** 813 → 817 cases (816 passed, 1 skipped, 0 failed). Comparing [`test-cases.md`](test-cases.md) against [`../20261209-220036/test-cases.md`](../20261209-220036/test-cases.md): `test_matsbar_layout.lua` went 16 → 19 (a bag change of counts alone keeps the bar's layout, the grid keeps its slots, an open flyout takes new stacks) and `test_skinsetup.lua` went 11 → 12 (a new profile's skin picker closed with no choice leaves WoW Forever worn). No case was removed or renamed.
- **perf:** 28 → 30 scenarios. `barRelayout200Off` and `barRelayout200On` are new (`620180b`, the grid's full rebuild timed offline). Of the 28 carried scenarios, 24 kept their `api/iter`. Four dropped, which fits `6ab0939` keeping the layout on a bag change of counts alone: `bagStormOff` 223.0 → 214.0, `bagStormOn` 233.0 → 224.0, `barRefresh200Off` 357.0 → 208.0, `barRefresh200On` 365.0 → 216.0 ([`perf.txt`](perf.txt) against [`../20261209-220036/perf.txt`](../20261209-220036/perf.txt)). `bytes/iter` moved both ways: `bagStormOff` 61311.4 → 40163.5 down, `barRefresh200Off` 93669.5 → 108738.5 and `barRefreshOff` 14582.6 → 16980.3 up. `recipeIndexBuild` stayed at 1137797.4. Perf is recorded, not thresholded, and the runner says timings orient within a run and are never compared across runs, so neither the `ms/iter` column nor the `bytes/iter` rises are read as findings here.
- **complexity:** max CCN 15 → 15, warnings 0 → 0. NLOC 28834 → 28989 and functions 3703 → 3727. Avg NLOC (7.3), avg CCN (2.6) and avg tokens (68.5) did not move: the addon grew and did not get denser. The band file is unchanged (`modules/RecipeList.lua`, 1072 LOC), and nothing is over the cap.

## Complexity watch list

**Functions `lizard` warned on:**

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

**Files by `layout-§1` band:**

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `modules/RecipeList.lua` | 1072 | **Peel next** (carried from review 2026-12-07, plan G4): split the row tooltip into its own module. Unchanged since the previous run. The band does not gate the tag; only the 1500 cap would |

## Preview and simulation data

- **Answer:** Refreshed
- **Asked:** 2026-12-10, by `/dev-copilot:bump-version` (owner answer given in conversation)
- **Files reviewed:** test-mode data: `core/Constants.lua` (matched by `TIP_SAMPLE`, a tooltip-width sample string; kept as discovery found it), `modules/TestMode.lua`, `tests/test_test_mode.lua`; simulator scenarios: none (no `LibKa0s-Sim-1.0` consumer and no sim file); suites: none matched the `test_*preview*`, `test_*testmode*`, `test_*sim*` or `sim_support.lua` patterns (`tests/test_test_mode.lua` is listed above by its name match)
- **Commits since the previous release touching them:** 36 (since `v0.2.0`; for comparison, 78 commits touched `core/`, `modules/` or `settings/` in the same span, of 173 in total)
- **Note:** refreshed by the 2026-12-09 test-sim pass (`docs/test-sim/2026-12-09/`). Its fix commits since `v0.2.0` that touched the files above: `11fb29c` (TS-1, TS-13, TS-2: each reagent row's own sample lists, zones by uiMapID), `5e6a171` (TS-3, TS-4, TS-9, TS-10: the bar sample follows `bar.order`), `2a60c2b` (TS-5: the shopping window in test mode), `4e87f15` (TS-7: the Ready to craft toast previews in test mode), `0d9fa29` (TS-8: gathered and crafted tooltip samples), `b170fab` (TS-11: Reset all settings ends test mode). The pass's other fix commits (`8c8b6ac` TS-6, `fd56392` TS-12) touched other files.

## Actions

1. `modules/RecipeList.lua`: the row-tooltip peel already owed under review 2026-12-07 plan G4 (1072 LOC, in the band, not over the cap). It does not block the tag.
