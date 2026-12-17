# Analysis — 20261217-222606

- **Addon:** TradeCraft 2.0.0 → 2.1.0 (release run, `manifest.json` `"release": "2.1.0"`)
- **Verdict:** green
- **Commit:** 75a808e (feat/2026-12-17-release-2.1.0)
- **Previous run:** 20261210-234344 (cb806d4)

## Headline

Green on all four suites. This is the release run for 2.1.0, at a clean `75a808e`; the manifest still reads `addonVersion` 2.0.0 because the gate runs before any file is bumped. Lint is 0/0 over 133 files, 898 passed / 1 skipped / 0 failed of 899, perf `pass` on 30 scenarios, and complexity at 0 warnings with max CCN 15, `blindFiles` 0 and `crashedFiles` 0 ([`manifest.json`](manifest.json)). The six release-gate conditions hold. This was the second gate run of the day: the first was refused on six functions above CCN 15 (see *What moved*). Two files now sit in the 1000–1500 band, one of them newly crossed; neither blocks the tag, and both carry a peel.

## Suites

Every row links its artifact. The run used the **`forever`** kit profile, the only profile a Forever-only addon runs, so no Retail run was made (`clients-§6`).

| Suite | Status | Result | Artifact | Moved since 20261210-234344 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 133 files | [`lint.txt`](lint.txt) | files 127 → 133 |
| tests | pass | 898 passed, 1 skipped, 0 failed, 899 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 817 → 899 cases |
| perf | pass | 30 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | api/iter moved in 2 scenarios; bytes/iter moved in several (below) |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | grew with the code; avg CCN down |

**Complexity is reported in full.** Every value comes from `manifest.json`'s `suites.complexity`.

| Metric | Value |
|---|---|
| Total NLOC | 31931 |
| Functions | 4101 |
| Avg NLOC / function | 7.3 |
| Avg CCN | 2.5 |
| Max CCN | 15 |
| Avg tokens / function | 68.9 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 2 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

The run is sighted. Three functions sit at the maximum, CCN 15, at the threshold and not over it ([`complexity.txt`](complexity.txt)): `spotsOf` (`core/WaypointSetup.lua:102-118`), `memoLines` (`modules/Tooltip.lua:283-293`) and `rollupText` (`modules/TreeView.lua:511-531`).

**tests: one standing skip.** [`tests.txt`](tests.txt) line 833: `diagnostics contract: an addon that opts out lands the report and leaves logging off`. It skips because this addon keeps the default (`Kit.diagnostics.enablesLogging` is not false). It is the same single skip as in earlier rows of `RESULTS.md`, and it is counted in neither passed nor failed.

## What moved

104 commits separate this run from the previous one (`cb806d4` → `75a808e`), the whole 2.0.0 → 2.1.0 cycle: the recipe-row click, tooltip and name-color fixes (TC-37, TC-38, TC-39), coin prices on the reagent badges (TC-5), the minimize fold (MIN-TC), the window fade (FF-2, FF-3), owner feedback rounds 8 and 9 (AH prices, the reagent header, the waypoint provider, the row menu, the renamed buttons, the EllesmereUI chooser), re-vendors to LibKa0s v1.132.0, v1.133.0, v1.134.0 and v1.135.0, two test/sim passes (TS, TS2), doc syncs and smoke records.

**The first gate run was refused.** The first `--release 2.1.0` run on 2026-12-17 was green on all four suites but carried six functions above CCN 15, which the release gate refuses. The record is in Ka0sAddonsCommonTasks `docs/2026-12-17-RELEASE_2_1_0/inputs/gate-run-1-refused/TradeCraft/`. One commit cleared it before this run:

- `75a808e` REL-FIX: split CCN>15 functions for the 2.1.0 gate. `columnEntry` (16, `core/Compat.lua`), `PR.Lines` (20, `modules/Probe.lua`), `Prices.SourceText` (16, `modules/Prices.lua`), `hostShown` (17, `modules/RecipeTree.lua`), `pollHover` (16, `modules/RecipeList.lua`) and the card-header case in `tests/test_recipe_card_layout.lua` (16) each had a branch moved into a named helper. Behavior unchanged.

- **lint:** 0/0, over 133 files (was 127). The exclusions are unchanged (`libs/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `_dev/`, `tests/_kit/`).
- **tests:** 817 → 899 cases, 816 → 898 passed, 1 skipped, 0 failed. The growth is the cycle's features and the two test/sim passes (fade, minimize, row menu, chooser, waypoint provider, prices). [`test-cases.md`](test-cases.md) matches `docs/test-cases.md` at HEAD byte for byte.
- **perf:** still 30 scenarios. api/iter moved only in `barRelayout200Off` (150 → 151) and `barRelayout200On` (152 → 153). bytes/iter moved in both directions: down in `treeRefreshOff` (11408.4 → 10167.8), `barRefreshOff` (16980.3 → 15922.5), `treeBuild4Off` (3794.9 → 2354.1), `barRelayout200Off` (16594.8 → 12998.2) and `rowsHoldingsOff` (489376.0 → 81903.0); up in `rowsOff` (379735.8 → 435555.6), `rowsHoldingsMissOff` (299840.2 → 438620.8), `rowsFdbOff` (26614.6 → 82749.1) and `rowsFdbMissOff` (242610.0 → 485309.2), with the `On` twins moving the same way. Every scenario stayed under its ceiling, which is what the perf gate reads. The row scenarios cover the recipe-row paint that TC-37 to TC-39 and R9-TC3/TC4 reworked. Timings are for orientation only and are not compared across runs.
- **complexity:** NLOC 28989 → 31931 and functions 3727 → 4101, from the new code. Avg NLOC 7.3 unchanged, avg CCN 2.6 → 2.5, avg tokens 68.5 → 68.9, max CCN 15 unchanged, 0 warnings. Band files 1 → 2: `core/Compat.lua` newly crossed.

## Complexity watch list

**Functions `lizard` warned on:**

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

**Files by `layout-§1` band:**

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `core/Compat.lua` | 1133 | **Newly crossed** (998 LOC at the 2.0.0 release run): the EllesmereUI profession reads and write and ReloadUI (R9-TC3, R9-TC4), TomTom's waypoint (R8-TC3) and the row-menu hook (R9-TC1) added the lines. **Peel next**: move the other-addon reads (EllesmereUI, TomTom, Loot History, Syndicator, Auctionator) into a Compat family file loaded after this one, as `core/CompatMerchant.lua` was split out; 367 LOC under the cap |
| 1000–1500 (on notice) | `modules/RecipeList.lua` | 1315 | **Peel next** (carried from review 2026-12-07, plan G4, and from the 2.0.0 release run; grew 1072 → 1315 this cycle): split the row tooltip (`tipTarget` to `rowLeave`, its bar, width and holdings helpers) into its own module. 185 LOC under the cap; second release run carrying the peel, so it is owed before the next one |

The functions table is empty by construction, since the release gate holds zero CCN > 15. Neither file is carried as *Accepted*, so no entry has reached three consecutive Accepted release runs.

## Preview and simulation data

- **Answer:** Refreshed
- **Asked:** 2026-12-17, by `/dev-copilot:bump-version` (owner answer given in conversation, for all 21 addons)
- **Files reviewed:**
  - Test-mode data: `modules/TestMode.lua`; `core/Constants.lua` (matched by `TIP_SAMPLE`, a tooltip-width sample string; kept as discovery found it); `modules/ProfessionChooser.lua` (the `SAMPLES` table, the chooser cards' preview rows, new in R9-TC4)
  - Simulator scenarios: none (no `LibKa0s-Sim-1.0` consumer and no sim file)
  - Suites: `tests/test_test_mode.lua` (by its name match; no file matched the `test_*preview*`, `test_*testmode*`, `test_*sim*` or `sim_support.lua` patterns)
  - Dropped from the heuristic's list: `media/screenshots/showcase/social-preview.png` (a showcase image, matched on its name only)
- **Commits since the previous release touching them:** 11 (since tag `2.0.0-release`), against 25 that touched `core/`, `modules/` or `settings/`, of 70 in total
- **Note:** Refreshed by the 2026-12-16 pre-release test/sim pass (`docs/test-sim/2026-12-16/`): 62f787d (TS2-0, the re-look), d29909b and 7df1688 (TS2-1, the chooser's PREVIEW strip), 918d4b1 (TS2-2), 608c15e (TS2-3), 6a35f67 (TS2-4), e0d7891 (TS2-5), 19c01a3 (TS2-6) and 5663642 (TS2-7, docs). The 2026-12-14 pass (`docs/test-sim/2026-12-14/`, TS-1 to TS-5) covered the badge prices, the name colors and the fold earlier in the cycle.

## Showcase

Showcase: captured at db04825 (2026-12-13), 28 UI commits since. Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots.

## Actions

1. `core/Compat.lua` (1133 LOC, newly in the band): peel the other-addon reads into a Compat family file. New here; does not block the tag.
2. `modules/RecipeList.lua` (1315 LOC): the row-tooltip peel owed under review 2026-12-07 plan G4, now carried across two release runs while the file grew 243 lines. Does not block the tag.
3. Refresh the CurseForge screenshots with `/dev-copilot:wow-screenshot-showcase`: 28 UI commits landed after the 2026-12-13 captures. New here; not a gate.
