# Analysis — 20261209-192220

- **Addon:** Ka0s TradeCraft 0.2.0 (non-release run, `"release": null`, no label)
- **Verdict:** green
- **Commit:** 881fdbd (feat/2026-12-09-addon-polish), clean
- **Previous run:** 20261207-095823

## Headline

All four suites pass at a clean `881fdbd`: lint 0/0 over 127 files, 812 passed / 1 skipped / 0 failed of 813, 28 perf scenarios, with `blindFiles` 0 and `crashedFiles` 0 ([`manifest.json`](manifest.json)). One thing to act on: three functions now sit above CCN 15 (`RC.Profit` 16, `PR.Lines` 16, a `tests/test_schema.lua` case body 19), where the previous run had none. That does not fail this run or a commit, but the tag's gate wants zero, so all three are owed a peel before the next release. The bundle ran under the **`forever`** kit profile only (`KA0S_KIT_CLIENT=forever`). TradeCraft is Forever-only, so no Retail run was made. This is not a release run, so the preview-mode re-look section (`## Preview and simulation data`) is left out, as automated-tests-§5 says a non-release run does.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261207-095823 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 127 files | [`lint.txt`](lint.txt) | 126 → 127 files; 0/0 → 0/0 |
| tests | pass | 812 passed, 1 skipped, 0 failed, 813 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 771 → 813 cases; passed 770 → 812; skipped 1 → 1; failed 0 → 0 |
| perf | pass | 28 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | 18 → 28 scenarios (ten new `rows*` scenarios, below) |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | max CCN 15 → 19, warnings 0 → 3, band files 1 → 1 |

Complexity, from `manifest.json`'s `suites.complexity` and the footer of [`complexity.txt`](complexity.txt):

| Metric | Value |
|---|---|
| Total NLOC | 28817 |
| Functions | 3697 |
| Avg NLOC / function | 7.3 |
| Avg CCN | 2.6 |
| Max CCN | 19 |
| Avg tokens / function | 68.6 |
| Warnings (CCN > 15) | 3 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 1 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

The complexity figures are sighted: `blindFiles` is 0 and `crashedFiles` is 0, so every file was measured. The suite's status is `pass` (complexity never fails a run), but the three warnings are real readings. They are regressions against the previous run, not newly measured functions: that run was sighted too and measured each of them at or under the threshold ([`../20261207-095823/complexity.txt`](../20261207-095823/complexity.txt): `RC.Profit` 12, `PR.Lines` 13).

The one skipped test case is the same as last run's, carrying its reason (`tests.txt`, line 749: *diagnostics contract: an addon that opts out lands the report and leaves logging off*). TradeCraft keeps the default, so the case does not apply and a sibling case holds the behavior. It is a pre-existing condition, not a regression, and it is counted in neither passed nor failed.

## What moved

- **lint:** 0/0 → 0/0; files 126 → 127. Still clean, scope unchanged (`.luacheckrc` excludes `libs/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `_dev/`, `tests/_kit/`; see `RESULTS.md`, `## Lint`).
- **tests:** 771 → 813 cases (+42), all passing apart from the one standing skip. The 57 commits since `fa17fed` cover the TC fixes, the LibKa0s#133 re-vendor adoption, the settings rework and the doc syncs.
- **perf:** 18 → 28 scenarios. The ten new scenarios are the recipe-row paint pairs (`rowsOff`/`On`, `rowsHoldings*`, `rowsHoldingsMiss*`, `rowsFdb*`, `rowsFdbMiss*`), from TC-28's "measure the row paint with ForeverDB". The 18 carried scenarios keep their `api/iter` figures exactly ([`perf.txt`](perf.txt) against [`../20261207-095823/perf.txt`](../20261207-095823/perf.txt)). Their `ms/iter` rose across the board (for example `treeRefreshOff` 0.46044 → 0.63559, `recipeIndexBuild` 5.88560 → 9.70760). This run waited for a slot while seven other bounded runs held the machine, and the runner's own footnote says timings are for orientation within a run, never across runs, so the rise is not read as a regression. `bytes/iter` moved by small amounts both ways (`treeRefreshOff` 14216.5 → 11442.0, `barRefresh200Off` 104530.3 → 94786.6, `recipeIndexBuild` 1274016.6 → 1137797.4).
- **complexity:** NLOC 27564 → 28817, functions 3568 → 3697, avg NLOC 7.2 → 7.3, avg CCN 2.5 → 2.6, avg tokens 68.0 → 68.6, max CCN 15 → 19, warnings 0 → 3. The averages rose slightly, so the addon got a little denser and not just bigger. That rise is about the three functions below. Band files 1 → 1 (`modules/RecipeList.lua`, 1024 → 1072 LOC), over-cap 0 → 0.

## Complexity watch list

**Functions `lizard` warned on:**

| Function | CCN | Location | Disposition |
|---|---|---|---|
| `RC.Profit` | 16 | `modules/RecipeCard.lua` (277–295) | **Peel next** (newly crossed, 12 → 16 with the TC-28 memo, `842cd08`). Dense nil-guarding, not tangled flow: hoist the cache-version check and the auction-or-vendor pick into locals. Owed before the tag |
| `PR.Lines` | 16 | `modules/Probe.lua` (147–166) | **Peel next** (newly crossed, 13 → 16 with the TC-34 re-hook lines, `4d5bdc4`). Guarding, a run of `x and y or z` fallbacks: fold the two `NS.RecipeList` counter reads into one guarded helper. Owed before the tag |
| `(anonymous)` | 19 | `tests/test_schema.lua` (133–171) | **Peel next** (newly crossed: the "every schema row has defaults + enUS" case body, whose function-tooltip branch came with the LibKa0s#133 adoption, `6b17736`). Nested loops and per-row guards in a test body: split the defaults-tree walk and the desc/enUS check into local helpers. Owed before the tag |

**Files by `layout-§1` band:**

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `modules/RecipeList.lua` | 1072 | **Peel next** (carried from review 2026-12-07, plan G4): split the row tooltip into its own module. It was at 1024 after the C05 extraction and has grown 48 lines since |

Line ranges are from [`complexity.txt`](complexity.txt). None of the entries is an **Accepted** carried across release runs, so no disposition has reached the three-release limit.

## Actions

1. `modules/RecipeCard.lua`, `RC.Profit`: hoist the memo's version check and the best-source pick into locals to bring CCN to 15 or below. New here (no deviation ID or review finding owns it). Blocks the tag.
2. `modules/Probe.lua`, `PR.Lines`: fold the guarded `NS.RecipeList.Rehooks` / `RehookCapped` reads into one helper. New here. Blocks the tag.
3. `tests/test_schema.lua`, the "every schema row has defaults + enUS" case: split its body into local helpers. New here. Blocks the tag.
4. `modules/RecipeList.lua`: the row-tooltip peel already owed under review 2026-12-07 plan G4. The file keeps growing (1024 → 1072), so this is worth doing before it gets near the cap.
