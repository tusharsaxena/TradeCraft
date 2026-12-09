# Analysis — 20261209-220036

- **Addon:** TradeCraft 0.2.0
- **Verdict:** green
- **Commit:** fca9994 (feat/2026-12-09-addon-polish)
- **Previous run:** 20261209-192220

## Headline

All four suites pass at a clean `fca9994`: lint 0/0 over 127 files, 812 passed / 1 skipped / 0 failed of 813, 28 perf scenarios, and complexity at **0 warnings, max CCN 15**, with `blindFiles` 0 and `crashedFiles` 0 ([`manifest.json`](manifest.json)). This run was made to check the release gate after `fca9994` peeled the three functions the previous run measured above CCN 15 (`RC.Profit` 16, `PR.Lines` 16, a `tests/test_schema.lua` case body 19). None is above 15 now, so on these figures the tag's gate (automated-tests-§3: all four suites pass and zero functions above CCN 15) has nothing left to refuse. The bundle ran under the **`forever`** kit profile only (`KA0S_KIT_CLIENT=forever`). TradeCraft is Forever-only, so no Retail run was made. The run is labeled `release gate` but is **not** a `--release` run (`"release": null`). No version is being cut here, so the `## Preview and simulation data` section is left out, as automated-tests-§5 says a non-release run does. The bump's own release run will carry it.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261209-192220 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 127 files | [`lint.txt`](lint.txt) | 127 → 127 files; 0/0 → 0/0 |
| tests | pass | 812 passed, 1 skipped, 0 failed, 813 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 813 → 813 cases; no case added, removed or renamed |
| perf | pass | 28 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | 28 → 28 scenarios; every `api/iter` identical |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | max CCN 19 → 15, warnings 3 → 0 |

Complexity, from `manifest.json`'s `suites.complexity` and the footer of [`complexity.txt`](complexity.txt):

| Metric | Value |
|---|---|
| Total NLOC | 28834 |
| Functions | 3703 |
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

The complexity figures are sighted: `blindFiles` and `crashedFiles` are both 0, so every file was measured. The four functions at exactly CCN 15 (`spotsOf`, `memoLines`, `hostShown`, `rollupText`) are the same four the previous run had at 15 ([`../20261209-192220/complexity.txt`](../20261209-192220/complexity.txt)). They sit at the threshold, not above it.

The one skipped case is the same as last run's, and it carries its reason ([`tests.txt`](tests.txt), line 749: *diagnostics contract: an addon that opts out lands the report and leaves logging off*). TradeCraft keeps the default, so the case does not apply, and a sibling case holds the behavior. This is a pre-existing condition, not a regression, and it is counted in neither passed nor failed. At the release gate a skip reads NOT EVALUATED for that case, not for the suite. The suite's status is `pass`.

## What moved

- **lint:** unchanged, 0/0 over 127 files.
- **tests:** unchanged at 813 cases (812 passed, 1 skipped, 0 failed). `fca9994` changed no case, so this run's [`test-cases.md`](test-cases.md) matches the previous run's. It also matches `docs/test-cases.md` at HEAD.
- **perf:** 28 → 28 scenarios, and all 28 have the same `api/iter` as the previous run ([`perf.txt`](perf.txt) against [`../20261209-192220/perf.txt`](../20261209-192220/perf.txt)). That fits a refactor with no change in behavior. Most `ms/iter` figures went down (for example `treeRefreshOff` 0.63559 → 0.51118, `recipeIndexBuild` 9.70760 → 8.61340). A few went up (`haveMatsPassOff` 0.39634 → 0.68844, `barRefresh200On` 4.04998 → 4.55307). The runner's footnote says timings orient within a run and are never compared across runs, and both runs queued behind other bounded runs, so neither direction counts as a finding. `bytes/iter` moved by small amounts both ways (`barRefresh200Off` 94786.6 → 93669.5, `rowsFdbMissOn` 249458.0 → 252964.4). `recipeIndexBuild` stayed at 1137797.4.
- **complexity:** max CCN 19 → 15 and warnings 3 → 0. In detail ([`complexity.txt`](complexity.txt)):
  - `RC.Profit` 16 → 15. Its memo check moved to `syncProfits` (3) and its auction-or-vendor pick to `bestProfit` (3).
  - `PR.Lines` 16 → 10. Its two guarded counter reads became `listCounter` (4).
  - The "every schema row has defaults + enUS" case body 19 → 8, now split across `defaultsNode` (6), `opensOnKey` (5) and `assertLocaleKeys` (3).

  NLOC 28817 → 28834 and functions 3697 → 3703 (six new helpers). Avg tokens went 68.6 → 68.5, and avg NLOC (7.3) and avg CCN (2.6) did not move. The addon grew by six small functions and got no denser. The band file is unchanged (`modules/RecipeList.lua`, 1072 LOC), and nothing is over the cap.

## Complexity watch list

**Functions `lizard` warned on:**

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

**Files by `layout-§1` band:**

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `modules/RecipeList.lua` | 1072 | **Peel next** (carried from review 2026-12-07, plan G4): split the row tooltip into its own module. Unchanged since the previous run. The band does not gate the tag, only the 1500 cap would |

## Actions

1. `modules/RecipeList.lua`: the row-tooltip peel already owed under review 2026-12-07 plan G4 (1072 LOC, in the band, not over the cap). It does not block the tag.
