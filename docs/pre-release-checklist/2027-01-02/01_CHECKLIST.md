# TradeCraft: release checklist, 2027-01-02

Last release: 2.2.0-release (2026-12-26), 121 commits since, merges included. HEAD d3916ffc on feat/2026-12-30-pre-release. Moment: check. Standard v2.154.0.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current branch | pass | `git status --porcelain` empty; after `git fetch`, `git rev-list --count HEAD..origin/master` prints 0; on feat/2026-12-30-pre-release |
| releasing-§2.B2 | Newest LibKa0s | pass | `CLAUDE.md:51` v1.152.0 = newest tag v1.152.0; the payload test passed in the commit gate (B4) |
| releasing-§2.B3 | Standard reference | pass | TOC line, README badge and CLAUDE.md section all present; docs/forever-quirks.md stamped v2.154.0, the current version |
| releasing-§2.B4 | Four-suite battery | pass | The gate at HEAD d3916ffc, in a clone of that commit: Total: 0 warnings / 0 errors in 148 files; Forever 1155 passed, 0 failed, 1 skipped, 1156 total (4 shards). The battery, docs/automated-tests/20270101-113540 for 2.3.0, still covers the tree (`holds --step tests` prints `holds`): only documents changed since |
| releasing-§2.B5 | Interface numbers | pass | `TradeCraft.toc:1` 16001 = the Forever number of clients-§1 and `forever=16001`, passed by the chain; the roster says Forever only, so there is no Retail number; README badge 1.60.1 matches |
| releasing-§2.B6 | Quirks catalog | pass | docs/forever-quirks.md present, v2.154.0; no docs/midnight-quirks.md, as a Forever-only addon should have |
| releasing-§2.B7 | Loads clean on each client | n/a | the roster's Clients value is Forever alone, so this dual-client check does not apply |
| releasing-§2.B8 | Smoke rows since the last release | pass | `smoke.blocking` is empty: 60 checks new or reworded since 2.2.0-release, all cleared. The last 26 were marked in 481e89b, "pass (the owner's word, 2027-01-01)" (listed below) |
| releasing-§2.B9 | Critical and high bugs | pass | `gh issue list` with bug and severity:critical, then severity:high: both empty |
| releasing-§2.B10 | Upgrade test for a changed schema | n/a | the schema did not change: 7 at the tag and at HEAD (`core/Database.lua:6`), no migration file changed |
| releasing-§2.B11 | In-game capture for changed hot paths | block (waived by the owner 2027-01-01: "skip perf". No further reason given.) | the item tooltip's fill changed since the tag (list below), and the newest capture, docs/perf-analysis/20261210-122656 (334708c, 2026-12-10), is older. The waiver is in attempt.json (4e338f2), so this does not stop the release |
| releasing-§2.B12 | Version named everywhere | owed | read after the bump; TOC and README are at 2.2.0 now |
| releasing-§2.B13 | Docs outside the README | pass | The sync-docs analysis was run over the whole addon again on 2027-01-02. What it found wrong in the live docs is fixed in the commits named below the table. Stale code comments: ruled by the owner 2027-01-02: leave (LibKa0s#193) |
| releasing-§2.B14 | CurseForge page | owed | docs/curseforge.json exists. Owed after the bump (`/dev-copilot:wow-update-curseforge-project apply`) |
| releasing-§2.B15 | Test and sim data | pass | docs/automated-tests/20270101-113540/ANALYSIS.md, *Preview and simulation data*: Current. docs/test-sim/2026-12-31-3/03_FIX_LIST.md: nothing to fix, so no P1 row. Only comments in two core files changed since that look |
| releasing-§2.B16 | README check | pass | No finding. Its changed lines were read against the code. 265 lines, Usage 1457 words (cap 1500), no sub-section over 300 |
| releasing-§2.B17 | Audit deviations, Medium and above | pass | docs/audits/2026-12-31-4 against v2.154.0: one such row, TC-41 (Medium), closed by a002052; `modules/RecipeList.lua:1149` checks `running()` before it starts the timer |
| releasing-§2.B18 | Debug coverage | pass | docs/debug-coverage/2026-12-31-3 covers the tree (`holds --step debug`: holds) and has no open row. Its one unsafe line is in the library and is counted under W7 |
| releasing-§2.W1 | Older smoke debt | warn | 72 older checks not cleared: 63 blank, and 9 that say "Retired" with no Result line (listed below) |
| releasing-§2.W2 | Lesser bugs and enhancements | warn | no medium or low bug; one enhancement: #2, port to Retail when a ForeverDB-like source exists there (severity:low) |
| releasing-§2.W3 | Screenshots older than the look | warn | newest commit under media/screenshots/ is of 2026-12-27; later commits change what a player sees (list below). Showcase: captured at db04825 (2026-12-13), 120 UI commits since. Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots. |
| releasing-§2.W4 | Something for players changed | pass | `nothing_for_players` is false |
| releasing-§2.W5 | Seed lists | pass | `python3 tools/seeds/matcats.py status`: CURRENT 1.60.1.71619 |
| releasing-§2.W6 | Low MUST deviations | pass | none open: TC-41a closed by a002052 (`tests/test_disabled.lua:756`), TC-42 closed by 5825b4f (`docs/settings-panel.md:320`) |
| releasing-§2.W7 | Debug noise and small gaps | warn | no open row in the addon; two wait for LibKa0s (below). 85 lines in a normal session, 200 in 100 unchanged passes, 65 in the report |

## What changed since the last record (2027-01-01, at ae7cf0bb)

Only documents. Every row but B1, B4, B13 and B16 is carried, and the facts behind them were read again for this record.

- d3916ff Docs: last sync before 2.3.0 (the README names Tool window scale)
- 5fd20ab Docs: last sync before 2.3.0 (the remembered close, the tree's marks and hairline, the launcher menu and the smoke count)

## The last docs sync

- d3916ff Docs: last sync before 2.3.0 (the README names Tool window scale)
- 5fd20ab Docs: last sync before 2.3.0 (the remembered close, the tree's marks and hairline, the launcher menu and the smoke count)

Left by the owner until after 2.3.0, LibKa0s#193: `core/WaypointSetup.lua:8` and `core/ForeverDBSetup.lua:8` (say 12 MB, now 17.5), `modules/RecipeTree.lua:82` and `:261`, `settings/RowMakers.lua:4`, `tests/test_recipe_card.lua:5`, and comments in `defaults/Profile.lua`

# The lists of the last record, carried

Where these name a count, a line or a HEAD, they speak of ae7cf0bb.

## B8: smoke rows the owner passed on 2027-01-01

These were blank at the third check of the day. Each now reads `pass (the owner's word, 2027-01-01)`.

- TREE-38, `docs/smoke-tests.md:322`: the Recipe tree scale (new since tag)
- BAR-18, `docs/smoke-tests.md:416`: the Mats Bar page's six tabs (reworded, so its old result was cleared) (id line changed since tag)
- BAR-55, `docs/smoke-tests.md:707`: the header's tooltips sit above their icons (new since tag)
- BAR-56, `docs/smoke-tests.md:710`: the Counts and names tab (new since tag)
- CARD-22, `docs/smoke-tests.md:914`: a gathering node's required skill, read from ForeverDB (new since tag)
- ROWS-24, `docs/smoke-tests.md:1132`: the profit and the name colors, each on its own switch (new since tag)
- CHOOSE-10, `docs/smoke-tests.md:1189`: disabled, EllesmereUI's option is left alone (new since tag)
- BADGES-11, `docs/smoke-tests.md:1258`: Show source badges (new since tag)
- PANEL-6, `docs/smoke-tests.md:1286`: the settings pages' words (new since tag)
- TEST-12, `docs/smoke-tests.md:1422`: the sample Bronze Tube reads Not learned everywhere (new since tag)
- TEST-13, `docs/smoke-tests.md:1427`: the toast is placed in test mode (new since tag)
- DIAG-6, `docs/smoke-tests.md:1460`: the diagnostics report in the console (reworded, so its old result was cleared) (id line changed since tag)
- DIAG-8, `docs/smoke-tests.md:1472`: the Professions window's trace (new since tag)
- DIAG-9, `docs/smoke-tests.md:1479`: the shopping list's trace (new since tag)
- DIAG-10, `docs/smoke-tests.md:1483`: the tracker's and the mats bar's trace (new since tag)
- DIAG-11, `docs/smoke-tests.md:1487`: the report's lists (new since tag)
- DIAG-12, `docs/smoke-tests.md:1490`: the tracker hidden by a fight (new since tag)
- TOOLTIP-8, `docs/smoke-tests.md:1549`: each tooltip line on its own switch (new since tag)
- SHOP-19, `docs/smoke-tests.md:1656`: prices in coins everywhere (new since tag)
- SHOP-20, `docs/smoke-tests.md:1663`: the shopping list scale (new since tag)
- TRACK-14, `docs/smoke-tests.md:1736`: the tracker scale (new since tag)
- TRACK-15, `docs/smoke-tests.md:1740`: the tracker opacity (new since tag)
- TRACK-16, `docs/smoke-tests.md:1745`: Hide in combat (new since tag)
- TRACK-17, `docs/smoke-tests.md:1750`: the toast's duration and place (new since tag)
- FADE-10, `docs/smoke-tests.md:1840`: the windows Tool window scale names, each opened (new since tag)
- FADE-11, `docs/smoke-tests.md:1845`: the TradeCraft or EllesmereUI chooser fades (new since tag)

## B11: hot-path files

Every Lua file changed since the tag was compared with it, the vendored ones too. The item tooltip's fill (`write`, `modules/Tooltip.lua`)
runs changed code:

- `modules/Tooltip.lua`: `TT.Lines`, `liveLines`, `memoLines` and `memoKey`. Each line has its own switch, and the key that stores the lines now holds eight parts.
- `modules/Classify.lua`: `addRows` and `nodeOf`, which describe and merge the sources by name.
- `core/Format.lua`: `Format.Percent`, and prices now go through `Format.Coins`.
- `libs/LibKa0s/ForeverDBSources.lua`, `libs/LibKa0s/Recipes.lua` and `libs/LibKa0s/TooltipBlockRoles.lua` (vendored), which that code calls.

The lines are stored per item, and nothing is built from ForeverDB in combat, which limits the cost. That does not replace the capture, which the owner waived for this release.

Looked at and not counted as hot:

- `modules/Tracker.lua`, `OnTrackerCombat`: new, on the start and the end of a fight. It repaints once at each, and only with Hide in combat on.
- `modules/RecipeList.lua`: the recipe rows' `OnUpdate` poll did not change. Its new debug timer starts only while logging is on (`modules/RecipeList.lua:1149`).
- `libs/LibKa0s/OptionsSkinPicker.lua` holds an `OnUpdate`, but its diff only scales the window.

## B13: what was read

- `docs/known-limitations.md:214` now names docs/automated-tests/20270101-035944 without calling it the last record. Its two figures, 108 calls for
  `treeRefreshOff` and 90 for `treeBuild4Off`, match that record's perf.txt, and docs/automated-tests/20270101-113540 reads the same.
- A search of the live docs for a record, battery or run called the last, latest or newest found no other stale one.

Since the second check (e0449aa) only that file changed (`git diff --stat e0449aa..HEAD`), so the third check read that change and made that search. The
rest stands from the day's earlier checks, which read everything else with no finding. Some exports are called only by tests, `Compat.ItemUseText`,
`Compat.AuctionatorLoaded` and `MatsBar.MoveCategory` among them; as in the earlier records, they are not counted.

Since the third check (d77a3f9) the only live doc that changed is docs/smoke-tests.md, and only its `Result:` text
(`git diff --stat 30c7ac4..HEAD`, the checklist record and the attempt file aside), so no doc claim moved.

## B16: Usage words

The recipe list 295, Reagent tags and item tooltips 133, The Recipe tree 177, The tree's card 221, The mats bar 272, The shopping list
and tracker 125, Test mode, skins and the minimap button 195, configuration line 26 (`README.md:179`), total 1444. The section is over the
1250 target and under the 1500 cap. Web links and images were not fetched.
The README has not changed since the first check of the day, which read it in full; the counts are the third check's.

## W1: older smoke checks not cleared

All in `docs/smoke-tests.md`. TREE-5, MATS-1 to MATS-5, NAV-1, NAV-5 and NAV-7 are marked retired in their text; a `Result: retired` line on
each would clear them. PROBE-YIELD (:947) is blank too; the helper does not count it, because its id has no number.

- INSTALL: INSTALL-1 (:51), INSTALL-2 (:53), INSTALL-3 (:56)
- SLASH: SLASH-1 (:62), SLASH-2 (:64)
- TREE: TREE-1 (:68), TREE-2 (:73), TREE-3 (:75), TREE-4 (:76), TREE-5 (:78), TREE-6 (:80), TREE-7 (:85), TREE-8 (:90)
- BAR: BAR-25 (:489)
- MATS: MATS-1 (:721), MATS-2 (:722), MATS-3 (:723), MATS-4 (:724), MATS-5 (:725)
- NAV: NAV-1 (:732), NAV-2 (:733), NAV-3 (:740), NAV-4 (:742), NAV-5 (:750), NAV-6 (:752), NAV-7 (:759)
- CARD: CARD-1 (:760), CARD-2 (:767), CARD-3 (:783), CARD-4 (:789), CARD-5 (:793), CARD-6 (:799), CARD-7 (:810), CARD-8 (:821), CARD-9 (:828), CARD-10 (:835), CARD-11 (:842), CARD-12 (:856), CARD-13 (:868), CARD-14 (:874), CARD-15 (:877)
- PROBE: PROBE-1 (:943)
- DATA: DATA-1 (:954), DATA-2 (:964), DATA-3 (:967)
- ROWS: ROWS-1 (:972), ROWS-2 (:980), ROWS-3 (:983), ROWS-4 (:988), ROWS-5 (:992), ROWS-6 (:996), ROWS-8 (:1015), ROWS-9 (:1021), ROWS-10 (:1026), ROWS-11 (:1034), ROWS-16 (:1067)
- BADGES: BADGES-1 (:1197)
- TEST: TEST-2 (:1344)
- DIAG: DIAG-1 (:1436), DIAG-2 (:1442), DIAG-3 (:1445)
- TRACK: TRACK-1 (:1671), TRACK-2 (:1675), TRACK-3 (:1677), TRACK-4 (:1680), TRACK-5 (:1685), TRACK-6 (:1692), TRACK-7 (:1695), TRACK-8 (:1698), TRACK-9 (:1702)
- WAY: WAY-1 (:1758), WAY-2 (:1761)

## W3: commits that change what a player sees

- b8f60ba and 158ce47: the mats bar header with its Character and Account icons
- 2629173: Taught by on the recipe card
- 9558494: one row for nodes that share a name, and small chances shown as they are
- 79c7044 and 44f0800: the Tool window scale, and a scale each for the Recipe tree, the shopping list and the tracker
- d542b6c, 786bd8c, 47823a2, 4458bfc and d5013aa: the tracker's opacity, the toast, and the switches for row parts, badges and tooltip lines
- dfc1147 and a508637: the Counts and names tab, and the settings pages' new wording
- 169ed17: vendor prices in coins in tooltips, the tree and the shopping list
- db7508d: the profession chooser fades

## W7: debug rows left for LibKa0s

Both are named in docs/debug-coverage/2026-12-31-3/03_FIX_LIST.md and need a library release, not a change here.

- `DEBUG:unsafe:LibKa0s/DebugLogTiming.lua:OpenTimer`, `libs/LibKa0s/DebugLogTiming.lua:121`: builds its texts while logging is off. Filed as LibKa0s#184, open.
- `DEBUG:noise:LibKa0s/OptionsWidgets.lua:throttledCommit`: a drag in a color picker writes many lines
