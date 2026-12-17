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
| [`20261217-222606`](20261217-222606/) | `75a808e` | clean | 2.0.0 → 2.1.0 | 0/0 | 133 | 898/1/899 | pass | 31931 | 4101 | 7.3 | 2.5 | 15 | 0 | **green** |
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

**899 cases** — 898 passed, 0 failed, 1 skipped. The generated inventory
[`20261217-222606/test-cases.md`](20261217-222606/test-cases.md) is the authority on which cases existed at this run;
`docs/test-cases.md` is that same list at HEAD.

Moved **817 → 899** since the previous run.

**1 case(s) reported a `skip`.** A skip is counted in the total and never in `passed`, and at
the release gate it is NOT EVALUATED rather than passed (`automated-tests-§3`).

## Lint

**0 warnings / 0 errors over 133 files** (`luacheck .`).

Read that figure with its scope attached: `.luacheckrc` excludes 6 path(s) from it — `libs/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `_dev/`, `tests/_kit/` —
so nothing under them is in the count above. A `0/0` that never moves is partly a statement about
what was never looked at, which is why the exclusions are NAMED here on every run rather than left
to whoever thinks to open `.luacheckrc`.

## Perf

**30 scenarios** from `tests/perf.lua`; the measurements are in
[`20261217-222606/perf.json`](20261217-222606/perf.json).

| `scenario` | `iters` | `ms/iter` | `api/iter` | `bytes/iter` |
|---|---|---|---|---|
| `treeRefreshOff` | 1000 | 0.48993 | 108.0 | 10167.8 |
| `treeRefreshOn` | 1000 | 0.44383 | 110.0 | 10158.0 |
| `barRefreshOff` | 1000 | 0.25190 | 8.0 | 15922.5 |
| `barRefreshOn` | 1000 | 0.24879 | 10.0 | 15922.5 |
| `settingsRead` | 10000 | 0.00046 | 0.0 | 0.0 |
| `bagStormOff` | 200 | 1.34390 | 214.0 | 38838.7 |
| `bagStormOn` | 200 | 1.44950 | 224.0 | 37750.4 |
| `treeBuild4Off` | 500 | 0.64518 | 90.0 | 2354.1 |
| `treeBuild4On` | 500 | 0.53965 | 92.0 | 2345.4 |
| `barRefresh200Off` | 200 | 1.37796 | 208.0 | 108738.9 |
| `barRefresh200On` | 200 | 1.30723 | 216.0 | 108739.6 |
| `barRelayout200Off` | 200 | 2.53132 | 151.0 | 12998.2 |
| `barRelayout200On` | 200 | 2.53589 | 153.0 | 13078.9 |
| `tooltipRefillOff` | 2000 | 0.08869 | 40.0 | 1040.3 |
| `tooltipRefillOn` | 2000 | 0.08888 | 50.0 | 1040.3 |
| `haveMatsPassOff` | 50 | 0.28024 | 440.0 | 33036.8 |
| `haveMatsPassOn` | 50 | 0.26298 | 446.0 | 33036.8 |
| `rowsOff` | 50 | 8.05004 | 3800.0 | 435555.6 |
| `rowsOn` | 50 | 8.12688 | 3800.0 | 433014.6 |
| `rowsHoldingsOff` | 50 | 13.13900 | 4200.0 | 81903.0 |
| `rowsHoldingsOn` | 50 | 11.75300 | 4200.0 | 83303.1 |
| `rowsHoldingsMissOff` | 20 | 23.71170 | 4207.0 | 438620.8 |
| `rowsHoldingsMissOn` | 20 | 23.90090 | 4211.0 | 434290.4 |
| `rowsFdbOff` | 50 | 7.83126 | 4400.0 | 82749.1 |
| `rowsFdbOn` | 50 | 7.08560 | 4400.0 | 85184.1 |
| `rowsFdbMissOff` | 20 | 19.14025 | 6390.0 | 485309.2 |
| `rowsFdbMissOn` | 20 | 21.83750 | 6390.0 | 494090.7 |
| `recipeIndexBuild` | 5 | 8.36200 | 0.0 | 1137797.4 |
| `bracketOff` | 100000 | 0.00006 | 0.0 | 0.0 |
| `bracketAbsent` | 100000 | 0.00001 | 0.0 | 0.0 |

`perf` never fails a run and never blocks a commit — it is recorded, read and compared, not
thresholded (`performance-§9`). It does gate the **tag** (`automated-tests-§3`).

## Complexity watch list

Current as of [`20261217-222606`](20261217-222606/) — **this run's measurement, not its diff.** Max CCN **15** across 4101
functions, **0** of them warned on; 2 file(s) in the 1000–1500 band and 0 over the 1500 cap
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
| 1000–1500 (on notice) | `core/Compat.lua` | 1133 | **Newly crossed** (998 LOC at the 2.0.0 release run): the EllesmereUI profession reads and write and ReloadUI (R9-TC3, R9-TC4), TomTom's waypoint (R8-TC3) and the row-menu hook (R9-TC1) added the lines. **Peel next**: move the other-addon reads (EllesmereUI, TomTom, Loot History, Syndicator, Auctionator) into a Compat family file loaded after this one, as `core/CompatMerchant.lua` was split out; 367 LOC under the cap |
| 1000–1500 (on notice) | `modules/RecipeList.lua` | 1315 | **Peel next** (carried from review 2026-12-07, plan G4, and from the 2.0.0 release run; grew 1072 → 1315 this cycle: the hover poll and SkillUps mouse fixes (TC-37, TC-38), the name colors (TC-39), the row menu (R9-TC1) and the EllesmereUI row modes (R9-TC3, R9-TC4)): split the row tooltip (THE ROW'S TOOLTIP: `tipTarget` to `rowLeave`, its bar, width and holdings helpers) into its own module. 185 LOC under the cap; second release run carrying the peel, so it is owed before the next one |

`lizard` counts every `and`/`or` short-circuit as a decision, so in Lua a run of
`t.k = rec.k or D.k` defaulting lines scores high with no visible branching at all: a large CCN
here usually means *this function defaults or guards a lot of fields* rather than *this function
is tangled*, and the two want different fixes (`performance-§10`).

