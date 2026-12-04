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
| [`20261204-203759`](20261204-203759/) | `9181b09` | clean | 0.1.0 → 0.2.0 | 0/0 | 103 | 577/3/580 | pass | 18990 | 2617 | 6.6 | 2.4 | 15 | 0 | **green** |
| [`20261204-120620`](20261204-120620/) | `bc903ba` | clean | 0.1.0 → 0.1.0 | 0/0 | 90 | 450/1/451 | pass | 14025 | 1961 | 6.3 | 2.4 | 15 | 0 | **green** |
| [`20261204-104810`](20261204-104810/) | `180a201` | clean | 0.1.0 → 0.1.0 | 0/0 | 90 | 448/1/449 | pass | 14014 | 1959 | 6.3 | 2.4 | 15 | 0 | **green** |
| [`20261204-043257`](20261204-043257/) | `3095787` | clean | 0.1.0 → 0.1.0 | 0/0 | 55 | 160/1/161 | pass | 3834 | 655 | 4.6 | 2.0 | 14 | 0 | **green** |

## Test suite

**580 cases** — 577 passed, 0 failed, 3 skipped. The generated inventory
[`20261204-203759/test-cases.md`](20261204-203759/test-cases.md) is the authority on which cases existed at this run;
`docs/test-cases.md` is that same list at HEAD.

Moved **451 → 580** since the previous run.

**3 case(s) reported a `skip`.** A skip is counted in the total and never in `passed`, and at
the release gate it is NOT EVALUATED rather than passed (`automated-tests-§3`).

## Lint

**0 warnings / 0 errors over 103 files** (`luacheck .`).

Read that figure with its scope attached: `.luacheckrc` excludes 6 path(s) from it — `libs/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `_dev/`, `tests/_kit/` —
so nothing under them is in the count above. A `0/0` that never moves is partly a statement about
what was never looked at, which is why the exclusions are NAMED here on every run rather than left
to whoever thinks to open `.luacheckrc`.

## Perf

**18 scenarios** from `tests/perf.lua`; the measurements are in
[`20261204-203759/perf.json`](20261204-203759/perf.json).

| `scenario` | `iters` | `ms/iter` | `api/iter` | `bytes/iter` |
|---|---|---|---|---|
| `treeRefreshOff` | 1000 | 0.21313 | 56.0 | 6201.4 |
| `treeRefreshOn` | 1000 | 0.20009 | 58.0 | 6201.6 |
| `barRefreshOff` | 1000 | 0.07716 | 0.0 | 3161.0 |
| `barRefreshOn` | 1000 | 0.07110 | 2.0 | 3189.2 |
| `settingsRead` | 10000 | 0.00046 | 0.0 | 0.0 |
| `bagStormOff` | 200 | 0.42077 | 221.0 | 34642.4 |
| `bagStormOn` | 200 | 0.42910 | 229.0 | 36183.1 |
| `treeBuild4Off` | 500 | 0.29428 | 68.0 | 3630.6 |
| `treeBuild4On` | 500 | 0.27652 | 70.0 | 3645.6 |
| `barRefresh200Off` | 200 | 0.88315 | 207.0 | 57218.9 |
| `barRefresh200On` | 200 | 0.82605 | 213.0 | 57219.1 |
| `tooltipRefillOff` | 2000 | 0.12700 | 70.0 | 2720.3 |
| `tooltipRefillOn` | 2000 | 0.12290 | 80.0 | 2720.3 |
| `haveMatsPassOff` | 50 | 0.23946 | 440.0 | 33148.8 |
| `haveMatsPassOn` | 50 | 0.24192 | 446.0 | 33148.8 |
| `recipeIndexBuild` | 5 | 6.50460 | 0.0 | 1911474.2 |
| `bracketOff` | 100000 | 0.00006 | 0.0 | 0.0 |
| `bracketAbsent` | 100000 | 0.00001 | 0.0 | 0.0 |

`perf` never fails a run and never blocks a commit — it is recorded, read and compared, not
thresholded (`performance-§9`). It does gate the **tag** (`automated-tests-§3`).

## Complexity watch list

Current as of [`20261204-203759`](20261204-203759/) — **this run's measurement, not its diff.** Max CCN **15** across 2617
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
| 1000–1500 (on notice) | `tests/test_matsbar.lua` | 1103 | newly crossed (v0.2.0's M7); accepted, case count rather than tangle; split the slot and tooltip cases into their own suite before 1300 |

`lizard` counts every `and`/`or` short-circuit as a decision, so in Lua a run of
`t.k = rec.k or D.k` defaulting lines scores high with no visible branching at all: a large CCN
here usually means *this function defaults or guards a lot of fields* rather than *this function
is tangled*, and the two want different fixes (`performance-§10`).

