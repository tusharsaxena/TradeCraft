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
| [`20261226-113229`](20261226-113229/) | `2a2f238` | clean | 2.1.0 → 2.2.0 | 0/0 | 140 | 1019/1/1020 | pass (budgets 37/37) | 36210 | 4629 | 7.4 | 2.5 | 15 | 0 | **green** |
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

**1020 cases** — 1019 passed, 0 failed, 1 skipped. The generated inventory
[`20261226-113229/test-cases.md`](20261226-113229/test-cases.md) is the authority on which cases existed at this run;
`docs/test-cases.md` is that same list at HEAD.

Moved **899 → 1020** since the previous run.

**1 case(s) reported a `skip`.** A skip is counted in the total and never in `passed`, and at
the release gate it is NOT EVALUATED rather than passed (`automated-tests-§3`).

## Lint

**0 warnings / 0 errors over 140 files** (`luacheck .`).

Read that figure with its scope attached: `.luacheckrc` excludes 6 path(s) from it — `libs/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `_dev/`, `tests/_kit/` —
so nothing under them is in the count above. A `0/0` that never moves is partly a statement about
what was never looked at, which is why the exclusions are NAMED here on every run rather than left
to whoever thinks to open `.luacheckrc`.

## Perf

**30 scenarios** from `tests/perf.lua`; the measurements are in
[`20261226-113229/perf.json`](20261226-113229/perf.json).

| `scenario` | `iters` | `ms/iter` | `api/iter` | `bytes/iter` |
|---|---|---|---|---|
| `treeRefreshOff` | 1000 | 0.62355 | 108.0 | 6872.5 |
| `treeRefreshOn` | 1000 | 0.65472 | 110.0 | 6826.9 |
| `barRefreshOff` | 1000 | 0.45245 | 8.0 | 8855.6 |
| `barRefreshOn` | 1000 | 0.44762 | 10.0 | 8856.7 |
| `settingsRead` | 10000 | 0.00055 | 0.0 | 0.0 |
| `bagStormOff` | 200 | 1.74141 | 210.0 | 33008.3 |
| `bagStormOn` | 200 | 1.81112 | 220.0 | 32159.8 |
| `treeBuild4Off` | 500 | 0.79242 | 90.0 | 31078.6 |
| `treeBuild4On` | 500 | 0.73577 | 92.0 | 31078.1 |
| `barRefresh200Off` | 200 | 1.80906 | 208.0 | 111077.7 |
| `barRefresh200On` | 200 | 1.77874 | 216.0 | 111077.7 |
| `barRelayout200Off` | 200 | 3.85620 | 151.0 | 132852.7 |
| `barRelayout200On` | 200 | 4.00223 | 153.0 | 132855.0 |
| `tooltipRefillOff` | 2000 | 0.13646 | 40.0 | 1040.4 |
| `tooltipRefillOn` | 2000 | 0.15299 | 50.0 | 1040.4 |
| `haveMatsPassOff` | 50 | 0.34212 | 440.0 | 33036.8 |
| `haveMatsPassOn` | 50 | 0.36676 | 446.0 | 33047.1 |
| `rowsOff` | 50 | 11.49494 | 3800.0 | 406112.9 |
| `rowsOn` | 50 | 12.86400 | 3800.0 | 403759.4 |
| `rowsHoldingsOff` | 50 | 18.51920 | 4200.0 | 62528.2 |
| `rowsHoldingsOn` | 50 | 18.26866 | 4200.0 | 65747.2 |
| `rowsHoldingsMissOff` | 20 | 31.29165 | 4207.0 | 358717.2 |
| `rowsHoldingsMissOn` | 20 | 34.84970 | 4211.0 | 355482.2 |
| `rowsFdbOff` | 50 | 10.22920 | 4400.0 | 52871.2 |
| `rowsFdbOn` | 50 | 10.26754 | 4400.0 | 55323.9 |
| `rowsFdbMissOff` | 20 | 32.03850 | 6390.0 | 417126.0 |
| `rowsFdbMissOn` | 20 | 32.79470 | 6390.0 | 413849.9 |
| `recipeIndexBuild` | 5 | 9.92660 | 0.0 | 3126212.8 |
| `bracketOff` | 100000 | 0.00008 | 0.0 | 0.0 |
| `bracketAbsent` | 100000 | 0.00002 | 0.0 | 0.0 |

**Frame budgets: 37 of 37 checks within budget** (`performance-§13`; the kit's
`perf_budget.lua`: ms against the budget times the machine factor, the other figures against
their ceilings).

| Check | Kind | Result | Figures |
|---|---|---|---|
| `treeFirstOpen` | open | ok | `ms=6.545/100 bytes=1243063/1259800 api=625/631 rows=11/11 fdbLoads=0/0 frames=69/70` |
| `treeRepaint` | repaint | ok | `ms=2.629/32 bytes=129309/130600 api=187/189 rows=11/11 fdbLoads=0/0 frames=0/0` |
| `treeHide` | frame | ok | `ms=0.867/32 bytes=11928/12200 api=0/0 fdbLoads=0/0 frames=0/0` |
| `treeReopen` | frame | ok | `ms=3.992/32 bytes=143769/145000 api=190/194 rows=11/11 fdbLoads=0/0 frames=0/0` |
| `treeSelect` | transition | ok | `ms=3.595/32 bytes=291490/297400 api=222/227 fdbLoads=0/0 frames=12/12` |
| `treeUsedInTab` | transition | ok | `ms=5.495/32 bytes=923622/943200 api=164/168 rows=6/6 fdbLoads=0/0 frames=4/4` |
| `treeSourcesTab` | transition | ok | `ms=0.932/32 bytes=23969/24500 api=22/23 rows=3/3 fdbLoads=0/0 frames=0/0` |
| `treeNodeFold` | transition | ok | `ms=0.965/32 bytes=42850/43800 api=90/92 rows=11/11 fdbLoads=0/0 frames=0/0` |
| `treeQty` | transition | ok | `ms=2.116/32 bytes=141620/143200 api=206/209 rows=11/11 fdbLoads=0/0 frames=0/0` |
| `treeDetailsFold` | transition | ok | `ms=1.271/32 bytes=50508/51500 api=94/96 fdbLoads=0/0 frames=0/0` |
| `treeFloat` | transition | ok | `ms=2.538/32 bytes=126753/127100 api=188/190 fdbLoads=0/0 frames=0/0` |
| `treeDock` | transition | ok | `ms=2.543/32 bytes=127377/128500 api=188/190 fdbLoads=0/0 frames=0/0` |
| `treeMinimize` | transition | ok | `ms=0.741/32 bytes=12873/16800 api=2/3 fdbLoads=0/0 frames=0/0` |
| `treeMatView` | transition | ok | `ms=3.814/32 bytes=337271/340700 api=137/140 rows=1/1 fdbLoads=0/0 frames=0/0` |
| `treeBagRebuild` | frame | ok | `ms=4.591/32 bytes=266140/268700 api=397/401 rows=11/11 fdbLoads=0/0 frames=0/0` |
| `shopAddFirst` | frame | ok | `ms=0.039/32 bytes=1620/1700 api=9/10 fdbLoads=0/0 frames=0/0` |
| `shopFirstOpen` | open | ok | `ms=2.256/100 bytes=457366/461500 api=163/164 rows=2/2 fdbLoads=0/0 frames=29/29` |
| `shopRepaint` | repaint | ok | `ms=0.548/32 bytes=12417/12700 api=29/30 rows=2/2 fdbLoads=0/0 frames=0/0` |
| `shopReopen` | frame | ok | `ms=0.280/32 bytes=9803/10000 api=25/26 rows=2/2 fdbLoads=0/0 frames=0/0` |
| `trackerFirstOpen` | open | ok | `ms=2.157/100 bytes=432431/435900 api=205/207 rows=7/7 frames=27/27` |
| `trackerAdd` | frame | ok | `ms=1.384/32 bytes=164125/167000 api=160/164 rows=37/37 frames=8/8` |
| `trackerRecheck11` | frame | ok | `ms=1.482/32 bytes=119665/125400 api=44/45 rows=37/37 frames=0/0` |
| `trackerRepaint` | repaint | ok | `ms=0.253/32 bytes=3931/4100 api=0/0 rows=37/37 frames=0/0` |
| `trackerBandFold` | transition | ok | `ms=1.017/32 bytes=46248/50400 api=107/110 rows=37/37 frames=0/0` |
| `reportDiagnostics` | frame | ok | `ms=2.482/32 bytes=371692/412300 api=86/195 frames=17/17 lines=110/112` |
| `reportProbe` | frame | ok | `ms=0.210/32 bytes=28600/58800 api=0/76 frames=0/0 lines=74/75` |
| `chooserFirstOpen` | open | ok | `ms=1.917/100 bytes=453243/459600 api=153/157 frames=32/32` |
| `testModeStart` | frame | ok | `ms=20.098/32 bytes=5801596/5893900 api=1381/1497 frames=163/166` |
| `flyoutFirstOpen` | open | ok | `ms=2.746/100 bytes=851133/856000 api=420/490 rows=15/15 frames=61/62` |
| `flyoutReopen` | transition | ok | `ms=0.394/32 bytes=23181/26900 api=13/14 rows=15/15 frames=0/0` |
| `barRelayout200` | repaint | ok | `ms=5.577/32 bytes=289042/340600 api=152/156 frames=0/0` |
| `settingsItemsFirst` | open | ok | `ms=4.726/100 bytes=2018776/2057600 api=183/186 frames=34/34 widgets=149/149` |
| `settingsOrderTab` | transition | ok | `ms=2.890/32 bytes=797846/814800 api=131/135 frames=44/45 widgets=5/5` |
| `settingsItemsTab` | transition | ok | `ms=4.541/32 bytes=1432216/1459300 api=121/124 frames=0/0 widgets=140/140` |
| `haveMatsPass` | step | ok | `ms=1.516/10 bytes=412800/421700 api=852/865 steps=10/10 frames=1/1` |
| `recipeIndexWarm` | frame | ok | `ms=9.248/32 bytes=3135032/3249100 api=5/6 rows=2494/2543 frames=1/1` |
| `recipeIndexSteps` | step | ok | `ms=5.212/10 bytes=3125776/3187300 api=2/2 steps=2/10 frames=0/0` |

`perf` never fails a run and never blocks a commit — it is recorded, read and compared, not
thresholded (`performance-§9`). It does gate the **tag** (`automated-tests-§3`).

## Complexity watch list

Current as of [`20261226-113229`](20261226-113229/) — **this run's measurement, not its diff.** Max CCN **15** across 4629
functions, **0** of them warned on; 3 file(s) in the 1000–1500 band and 0 over the 1500 cap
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
| 1000–1500 (on notice) | `core/Compat.lua` | 1159 | **Peel next** (second release run in the band; 1133 at 2.1.0 → 1159, the #141 shared provider list and the account holdings reads): move the other-addon reads (EllesmereUI, TomTom, Loot History, Syndicator, Auctionator) into a Compat family file loaded after this one, as `core/CompatMerchant.lua` was split out; 341 LOC under the cap |
| 1000–1500 (on notice) | `modules/RecipeList.lua` | 1315 | **Already tracked as review 2026-12-07 G4** (third release run carrying the peel, anti-pattern #53; unchanged at 1315 since 2.1.0): split the row tooltip (`tipTarget` to `rowLeave`, its bar, width and holdings helpers) into its own module; owed, reported with this release |
| 1000–1500 (on notice) | `tests/test_matsbar_look.lua` | 1236 | **Newly crossed** (446 at 2.1.0): the mats-bar look cases of ML-01 to ML-05 and MS-01; **Accepted** — case count, not tangle (one feature's suite); 264 LOC under the cap, split the counter cases (ML-01, MS-01) into their own suite before it passes 1400 |

`lizard` counts every `and`/`or` short-circuit as a decision, so in Lua a run of
`t.k = rec.k or D.k` defaulting lines scores high with no visible branching at all: a large CCN
here usually means *this function defaults or guards a lot of fields* rather than *this function
is tangled*, and the two want different fixes (`performance-§10`).

