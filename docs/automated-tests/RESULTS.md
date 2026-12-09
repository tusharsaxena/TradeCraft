# Automated test results

<!-- Regenerated whole by tests/_kit/run-automated-tests.sh on every run. -->
<!-- This file is OVERWRITTEN IN PLACE — the git history of this one path is the trend line. -->
<!-- Everything here is generated EXCEPT the watch list's Disposition column. -->

One row per run. The frozen evidence for each is in the dated folder beside this file;
the analysis of a given run is its `ANALYSIS.md`.

**`lint` and `tests` gate the run and gate the commit** (`testing-§4`).
**`perf` and `complexity` never fail a run and never block a commit** — they are recorded,
read and compared, not thresholded (`performance-§9`, `performance-§10`).

**The tag is gated on all four suites at `pass`, plus zero functions above CCN 15**
(`automated-tests-§3`, *The release gate*), evaluated by `/dev-copilot:bump-version` from the
`manifest.json` the release run writes — not by this script, whose exit code is unchanged.

A `skip` is a suite that did not run at all. It is never a pass, and at the release gate it is
**NOT EVALUATED** rather than passed: install the tool and re-run. A `—` is a suite that was
not selected, which is a different fact again.

The **Tests** cell reads `passed/skipped/total`.

**Commit** is the short sha the run measured and **Tree** is whether that tree was clean at the
time. Both are read from git by the runner; neither is ever typed. A **dirty** row measured bytes
that no sha can bring back, so it is kept as an experiment honestly labeled rather than dropped —
and a release record is refused outright on a dirty tree, so no release row can be one.

A row reading `unknown` in both cells was recorded before the runner emitted them. That is what
the record holds about those runs — it is not `clean`, and it is not reconstructed from git
archaeology, for the same reason a skip is never a pass (`automated-tests-§4`).

| Run | Commit | Tree | Version | Lint w/e | Files | Tests | Perf | NLOC | Funcs | Avg NLOC | Avg CCN | Max CCN | CCN warn | Verdict |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| [`20261209-192220`](20261209-192220/) | `881fdbd` | clean | 0.2.0 | 0/0 | 127 | 812/1/813 | pass | 28817 | 3697 | 7.3 | 2.6 | 19 | 3 | **green** |
| [`20261207-095823`](20261207-095823/) | `fa17fed` | clean | 0.2.0 | 0/0 | 126 | 770/1/771 | pass | 27564 | 3568 | 7.2 | 2.5 | 15 | 0 | **green** |
| [`20261205-144629`](20261205-144629/) | `3f820d3` | clean | 0.2.0 | 0/0 | 119 | 691/1/692 | pass | 24743 | 3220 | 7.1 | 2.5 | 15 | 0 | **green** |
| [`20261205-023503`](20261205-023503/) | `a1a1e7b` | clean | 0.2.0 | 0/0 | 115 | 641/1/642 | pass | 22454 | 2986 | 6.9 | 2.5 | 15 | 0 | **green** |
| [`20261204-212117`](20261204-212117/) | `b85f5d7` | clean | 0.2.0 → 0.2.0 | 0/0 | 103 | 583/1/584 | pass | 19074 | 2622 | 6.6 | 2.4 | 15 | 0 | **green** |
| [`20261204-203759`](20261204-203759/) | `9181b09` | clean | 0.1.0 → 0.2.0 | 0/0 | 103 | 577/3/580 | pass | 18990 | 2617 | 6.6 | 2.4 | 15 | 0 | **green** |
| [`20261204-120620`](20261204-120620/) | `bc903ba` | clean | 0.1.0 → 0.1.0 | 0/0 | 90 | 450/1/451 | pass | 14025 | 1961 | 6.3 | 2.4 | 15 | 0 | **green** |
| [`20261204-104810`](20261204-104810/) | `180a201` | clean | 0.1.0 → 0.1.0 | 0/0 | 90 | 448/1/449 | pass | 14014 | 1959 | 6.3 | 2.4 | 15 | 0 | **green** |
| [`20261204-043257`](20261204-043257/) | `3095787` | clean | 0.1.0 → 0.1.0 | 0/0 | 55 | 160/1/161 | pass | 3834 | 655 | 4.6 | 2.0 | 14 | 0 | **green** |

## Test suite

**813 cases** — 812 passed, 0 failed, 1 skipped. The generated inventory
[`20261209-192220/test-cases.md`](20261209-192220/test-cases.md) is the authority on which cases existed at this run;
`docs/test-cases.md` is that same list at HEAD.

Moved **771 → 813** since the previous run.

**1 case(s) reported a `skip`.** A skip is counted in the total and never in `passed`, and at
the release gate it is NOT EVALUATED rather than passed (`automated-tests-§3`).

## Lint

**0 warnings / 0 errors over 127 files** (`luacheck .`).

Read that figure with its scope attached: `.luacheckrc` excludes 6 path(s) from it — `libs/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `_dev/`, `tests/_kit/` —
so nothing under them is in the count above. A `0/0` that never moves is partly a statement about
what was never looked at, which is why the exclusions are NAMED here on every run rather than left
to whoever thinks to open `.luacheckrc`.

## Perf

**28 scenarios** from `tests/perf.lua`; the measurements are in
[`20261209-192220/perf.json`](20261209-192220/perf.json).

| `scenario` | `iters` | `ms/iter` | `api/iter` | `bytes/iter` |
|---|---|---|---|---|
| `treeRefreshOff` | 1000 | 0.63559 | 108.0 | 11442.0 |
| `treeRefreshOn` | 1000 | 0.64124 | 110.0 | 11441.6 |
| `barRefreshOff` | 1000 | 0.36535 | 8.0 | 14582.9 |
| `barRefreshOn` | 1000 | 0.29380 | 10.0 | 14583.9 |
| `settingsRead` | 10000 | 0.00075 | 0.0 | 0.0 |
| `bagStormOff` | 200 | 1.99828 | 223.0 | 61328.5 |
| `bagStormOn` | 200 | 1.76629 | 233.0 | 58502.7 |
| `treeBuild4Off` | 500 | 0.65292 | 90.0 | 3912.7 |
| `treeBuild4On` | 500 | 0.72549 | 92.0 | 3889.3 |
| `barRefresh200Off` | 200 | 4.29507 | 357.0 | 94786.6 |
| `barRefresh200On` | 200 | 4.04998 | 365.0 | 94794.4 |
| `tooltipRefillOff` | 2000 | 0.09582 | 40.0 | 1040.3 |
| `tooltipRefillOn` | 2000 | 0.10039 | 50.0 | 1040.3 |
| `haveMatsPassOff` | 50 | 0.39634 | 440.0 | 33036.8 |
| `haveMatsPassOn` | 50 | 0.36276 | 446.0 | 33036.8 |
| `rowsOff` | 50 | 11.14988 | 3800.0 | 377738.7 |
| `rowsOn` | 50 | 11.36918 | 3800.0 | 380059.3 |
| `rowsHoldingsOff` | 50 | 18.18778 | 4200.0 | 492931.6 |
| `rowsHoldingsOn` | 50 | 16.26702 | 4200.0 | 489722.1 |
| `rowsHoldingsMissOff` | 20 | 32.77900 | 4207.0 | 295910.5 |
| `rowsHoldingsMissOn` | 20 | 30.01720 | 4211.0 | 300732.2 |
| `rowsFdbOff` | 50 | 9.90186 | 4400.0 | 29559.8 |
| `rowsFdbOn` | 50 | 10.24726 | 4400.0 | 26981.9 |
| `rowsFdbMissOff` | 20 | 28.29235 | 6390.0 | 248441.1 |
| `rowsFdbMissOn` | 20 | 26.57540 | 6390.0 | 249458.0 |
| `recipeIndexBuild` | 5 | 9.70760 | 0.0 | 1137797.4 |
| `bracketOff` | 100000 | 0.00007 | 0.0 | 0.0 |
| `bracketAbsent` | 100000 | 0.00002 | 0.0 | 0.0 |

`perf` never fails a run and never blocks a commit — it is recorded, read and compared, not
thresholded (`performance-§9`). It does gate the **tag** (`automated-tests-§3`).

## Complexity watch list

Current as of [`20261209-192220`](20261209-192220/) — **this run's measurement, not its diff.** Max CCN **19** across 3697
functions, **3** of them warned on; 1 file(s) in the 1000–1500 band and 0 over the 1500 cap
(`layout-§1`).

Every row below is generated from this run's own `lizard` output. **The `Disposition` column is
the one authored cell in this file** (`automated-tests-§4`, *the one boundary*): it is carried
forward verbatim while its entry is unchanged, and left **blank** when the entry is new — a blank
cell is this file saying something crossed and nobody has ruled on it yet.

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|
| `RC.Profit` | 16 | `modules/RecipeCard.lua` | **Peel next** (newly crossed, 12 → 16 with the TC-28 memo, `842cd08`): dense nil-guarding (`facts and facts.made`, `k.auction and k.auction.profit or nil`), not tangled flow. Hoist the cache-version check and the auction-or-vendor pick into locals. Owed before the tag (zero above CCN 15) |
| `PR.Lines` | 16 | `modules/Probe.lua` | **Peel next** (newly crossed, 13 → 16 with the TC-34 re-hook lines, `4d5bdc4`): guarding, a run of `x and y or z` fallbacks, not tangled flow. Hoist the two `NS.RecipeList` counter reads into one guarded helper. Owed before the tag |
| `(anonymous)` | 19 | `tests/test_schema.lua` | **Peel next** (newly crossed: the "every schema row has defaults + enUS" case body, whose function-tooltip branch arrived with LibKa0s#133 adoption, `6b17736`): nested loops and per-row guards in a test body. Split the defaults-tree walk and the desc/enUS check into local helpers. Owed before the tag |

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `modules/RecipeList.lua` | 1072 | **Peel next** (newly crossed): split the row tooltip (THE ROW'S TOOLTIP: `tipTarget` to `rowLeave`, its bar, width and holdings helpers) into its own module. The file was at 1024 after the C05 `rowEnter` extraction (review 2026-12-07, plan G4) and has grown to 1072 since (TC-34 re-hook guard, the settings rework); still under the cap, the peel is still owed |

`lizard` counts every `and`/`or` short-circuit as a decision, so in Lua a run of
`t.k = rec.k or D.k` defaulting lines scores high with no visible branching at all: a large CCN
here usually means *this function defaults or guards a lot of fields* rather than *this function
is tangled*, and the two want different fixes (`performance-§10`).

