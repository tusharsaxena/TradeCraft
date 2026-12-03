# Analysis — 20261204-043257

- **Addon:** Ka0s TradeCraft 0.1.0
- **Verdict:** green
- **Commit:** 3095787 (master)
- **Previous run:** none (the first record)

## Headline

The first record, over the born-compliant scaffold (the plan's M1), is green on all four suites under
the Forever kit profile: lint 0/0 over 55 files, 160 of 161 cases passed with one declared skip, five
offline perf scenarios, and no function above CCN 15 (max 14). It is a release-shaped run
(`--release 0.1.0`) on a clean tree, but the scaffold is not a release: the vendored LibKa0s payload
is a pre-release commit, and the tag waits for the plan's M10.

## Suites

| Suite | Status | Result | Artifact | Moved |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 55 files | [`lint.txt`](lint.txt) | first run |
| tests | pass | 160 passed, 1 skipped, 0 failed, 161 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | first run |
| perf | pass | 5 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | first run |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | first run |

| Metric | Value |
|---|---|
| Total NLOC | 3834 |
| Functions | 655 |
| Avg NLOC / function | 4.6 |
| Avg CCN | 2.0 |
| Max CCN | 14 (`layIcons`, `modules/MatsBar.lua`; also the fresh-instance factory `build`, `tests/loader.lua`) |
| Avg tokens / function | 37.9 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 0 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

The one skip is the kit's diagnostics-contract case for an addon that opts out of the report turning
logging on; this addon keeps the default, so the case above it holds the behavior. A skip is not a
pass at the release gate, and this one is a declared not-applicable rather than a missing tool.

`test_vendor_sync` compares rather than skips: its provenance pattern captures the commit
(46b24638) from CLAUDE.md's "v1.125.0 + 46b24638" line, which resolves in `../LibKa0s`, so both
payloads were byte-checked against it.

## What moved

Nothing to compare: this is the first run.

- **perf:** `treeRefreshOff` 1264 bytes and `treeRefreshOn` 1264 bytes an iteration (the placeholder
  body's text join on test mode's sample), `barRefreshOff` 5024 and `barRefreshOn` 5024 bytes (six
  sample icons laid out and their labels formatted), `settingsRead` 0 bytes. The Off and On rows sit
  within a fraction of a byte and two API calls (the bracket's two clock reads), which is the
  zero-overhead evidence for both brackets.
- **complexity:** `layIcons` (CCN 14) lays each category's icon, count and label from five settings;
  most of its score is the `and`/`or` guards on orientation, counts and labels. It is replaced by the
  bar and grid layouts in the plan's M6 (`modules/MatsBarBar.lua`, `modules/MatsBarGrid.lua`).

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|

None.

## Actions

1. Re-vendor LibKa0s from its release tag before v0.1.0 (the plan's M10) and return
   `tests/test_vendor_sync.lua` to the kit's default pattern in the same commit.
2. Watch `layIcons` (CCN 14) until the plan's M6 replaces it; split the label and count paint out if
   it grows before then.
