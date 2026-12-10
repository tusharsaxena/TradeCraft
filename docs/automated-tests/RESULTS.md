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
| [`20261210-234344`](20261210-234344/) | `cb806d4` | clean | 0.2.0 → 2.0.0 | 0/0 | 127 | 816/1/817 | pass | 28989 | 3727 | 7.3 | 2.6 | 15 | 0 | **green** |
| [`20261209-220036`](20261209-220036/) | `fca9994` | clean | 0.2.0 | 0/0 | 127 | 812/1/813 | pass | 28834 | 3703 | 7.3 | 2.6 | 15 | 0 | **green** |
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

**817 cases** — 816 passed, 0 failed, 1 skipped. The generated inventory
[`20261210-234344/test-cases.md`](20261210-234344/test-cases.md) is the authority on which cases existed at this run;
`docs/test-cases.md` is that same list at HEAD.

Moved **813 → 817** since the previous run.

**1 case(s) reported a `skip`.** A skip is counted in the total and never in `passed`, and at
the release gate it is NOT EVALUATED rather than passed (`automated-tests-§3`).

## Lint

**0 warnings / 0 errors over 127 files** (`luacheck .`).

Read that figure with its scope attached: `.luacheckrc` excludes 6 path(s) from it — `libs/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `_dev/`, `tests/_kit/` —
so nothing under them is in the count above. A `0/0` that never moves is partly a statement about
what was never looked at, which is why the exclusions are NAMED here on every run rather than left
to whoever thinks to open `.luacheckrc`.

## Perf

**30 scenarios** from `tests/perf.lua`; the measurements are in
[`20261210-234344/perf.json`](20261210-234344/perf.json).

| `scenario` | `iters` | `ms/iter` | `api/iter` | `bytes/iter` |
|---|---|---|---|---|
| `treeRefreshOff` | 1000 | 0.87432 | 108.0 | 11408.4 |
| `treeRefreshOn` | 1000 | 0.75461 | 110.0 | 11345.2 |
| `barRefreshOff` | 1000 | 0.41305 | 8.0 | 16980.3 |
| `barRefreshOn` | 1000 | 0.39642 | 10.0 | 17005.5 |
| `settingsRead` | 10000 | 0.00105 | 0.0 | 0.0 |
| `bagStormOff` | 200 | 2.38716 | 214.0 | 40163.5 |
| `bagStormOn` | 200 | 2.06943 | 224.0 | 39074.5 |
| `treeBuild4Off` | 500 | 0.87024 | 90.0 | 3794.9 |
| `treeBuild4On` | 500 | 0.86602 | 92.0 | 3792.4 |
| `barRefresh200Off` | 200 | 2.06373 | 208.0 | 108738.5 |
| `barRefresh200On` | 200 | 2.01806 | 216.0 | 108739.2 |
| `barRelayout200Off` | 200 | 3.77021 | 150.0 | 16594.8 |
| `barRelayout200On` | 200 | 4.62167 | 152.0 | 15505.9 |
| `tooltipRefillOff` | 2000 | 0.13650 | 40.0 | 1040.3 |
| `tooltipRefillOn` | 2000 | 0.14170 | 50.0 | 1040.3 |
| `haveMatsPassOff` | 50 | 0.40848 | 440.0 | 33036.8 |
| `haveMatsPassOn` | 50 | 0.46848 | 446.0 | 33036.8 |
| `rowsOff` | 50 | 13.08896 | 3800.0 | 379735.8 |
| `rowsOn` | 50 | 14.17602 | 3800.0 | 377326.6 |
| `rowsHoldingsOff` | 50 | 22.89960 | 4200.0 | 489376.0 |
| `rowsHoldingsOn` | 50 | 19.75626 | 4200.0 | 492629.5 |
| `rowsHoldingsMissOff` | 20 | 38.25700 | 4207.0 | 299840.2 |
| `rowsHoldingsMissOn` | 20 | 40.76695 | 4211.0 | 295088.5 |
| `rowsFdbOff` | 50 | 12.49082 | 4400.0 | 26614.6 |
| `rowsFdbOn` | 50 | 11.38572 | 4400.0 | 29187.7 |
| `rowsFdbMissOff` | 20 | 40.10860 | 6390.0 | 242610.0 |
| `rowsFdbMissOn` | 20 | 33.69640 | 6390.0 | 246184.3 |
| `recipeIndexBuild` | 5 | 14.88060 | 0.0 | 1137797.4 |
| `bracketOff` | 100000 | 0.00009 | 0.0 | 0.0 |
| `bracketAbsent` | 100000 | 0.00002 | 0.0 | 0.0 |

`perf` never fails a run and never blocks a commit — it is recorded, read and compared, not
thresholded (`performance-§9`). It does gate the **tag** (`automated-tests-§3`).

## Complexity watch list

Current as of [`20261210-234344`](20261210-234344/) — **this run's measurement, not its diff.** Max CCN **15** across 3727
functions, **0** of them warned on; 1 file(s) in the 1000–1500 band and 0 over the 1500 cap
(`layout-§1`).

Every row below is generated from this run's own `lizard` output. **The `Disposition` column is
the one authored cell in this file** (`automated-tests-§4`, *the one boundary*): it is carried
forward verbatim while its entry is unchanged, and left **blank** when the entry is new — a blank
cell is this file saying something crossed and nobody has ruled on it yet.

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `modules/RecipeList.lua` | 1072 | **Peel next** (carried from review 2026-12-07, plan G4; 1072 LOC, unchanged since the previous run): split the row tooltip (THE ROW'S TOOLTIP: `tipTarget` to `rowLeave`, its bar, width and holdings helpers) into its own module. The file was at 1024 after the C05 `rowEnter` extraction (review 2026-12-07, plan G4) and has grown to 1072 since (TC-34 re-hook guard, the settings rework); still under the cap, the peel is still owed |

`lizard` counts every `and`/`or` short-circuit as a decision, so in Lua a run of
`t.k = rec.k or D.k` defaulting lines scores high with no visible branching at all: a large CCN
here usually means *this function defaults or guards a lot of fields* rather than *this function
is tangled*, and the two want different fixes (`performance-§10`).

