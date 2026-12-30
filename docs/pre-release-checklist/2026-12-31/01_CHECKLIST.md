# TradeCraft: checklist, 2026-12-31

Moment: check. Standard v2.153.1. HEAD 6cc1ebd on feat/2026-12-30-pre-release.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current branch | pass | `git status --porcelain` empty (record left out); `git rev-list --count HEAD..origin/master` printed 0 after a fetch; on feat/2026-12-30-pre-release |
| releasing-§2.B2 | Newest LibKa0s | pass | `CLAUDE.md:51` v1.150.0 = newest tag v1.150.0; the payload test passes in the commit gate |
| releasing-§2.B3 | Standard reference | pass | TOC line, README badge and CLAUDE.md section all present; docs/forever-quirks.md stamped v2.153.1, the current version |
| releasing-§2.B4 | Four-suite battery | block | Commit gate at HEAD green: 1086 passed, 0 failed, 1 skipped, serial and in 16 shards; luacheck 0 warnings / 0 errors in 145 files; seed gate OK (11 tests). No release bundle for 2.3.0 (`holds --step tests --version 2.3.0`: "there is no release battery for 2.3.0"). Its trial was green; it waits for the 14 questions that block the release (listed below) |
| releasing-§2.B5 | Interface numbers | pass | `TradeCraft.toc:1` 16001 = the Forever number of clients-§1 and `forever=16001`, passed by the chain; the roster says Forever only, so there is no Retail number; README badge 1.60.1 matches |
| releasing-§2.B6 | Quirks catalog | pass | docs/forever-quirks.md present, v2.153.1; no docs/midnight-quirks.md, as a Forever-only addon should have |
| releasing-§2.B7 | Loads clean on each client | n/a | the roster's Clients value is Forever alone, so this dual-client check does not apply |
| releasing-§2.B8 | Smoke rows since the last release | block | 21 checks new since 2.2.0-release: 18 cleared, 3 blank (listed below) |
| releasing-§2.B9 | Critical and high bugs | pass | `gh issue list` with bug and severity:critical, then severity:high: both empty |
| releasing-§2.B10 | Upgrade test for the changed schema | n/a | the schema did not change: 7 at the tag and at HEAD (`core/Database.lua:6`), no migration file changed |
| releasing-§2.B11 | In-game capture for changed hot paths | block | the item tooltip's fill runs changed code since the tag (list below), and the newest capture, docs/perf-analysis/20261210-122656, is older. The last waiver ended with 2.2.0 |
| releasing-§2.B12 | Version named everywhere | owed | read after the bump; TOC and README are at 2.2.0 now |
| releasing-§2.B13 | Docs outside the README | block | seven open questions and one stale code comment (list below) |
| releasing-§2.B14 | CurseForge page | owed | docs/curseforge.json exists. Owed after the bump (`/dev-copilot:wow-update-curseforge-project apply`) |
| releasing-§2.B15 | Test and sim data | block | no release bundle yet, so no ANALYSIS.md section to read (see B4). The re-look itself is done: docs/test-sim/2026-12-30/03_FIX_LIST.md has no P1 row, and its gap was fixed in b7f7dc4 |
| releasing-§2.B16 | README check | pass | no finding: 263 lines, Usage 1362 words (counter rows below); H1, badges, links, slash parity, FAQ, Reporting a bug and Credits checked; no numbered list, table in Usage or angle-bracket placeholder |
| releasing-§2.B17 | Audit deviations, Medium and above | block | docs/audits/2026-12-30 against v2.153.1: one row open, TC-28 (High). `core/TradeCraft.lua:229` still calls `NS.ProfessionChoice.Login()` outside the stood-down check, and `modules/ProfessionChoice.lua:92` applies the choice. No commit claims it |
| releasing-§2.B18 | Debug coverage | block | docs/debug-coverage/2026-12-30 still covers the tree (`holds --step debug`: holds). 13 blocking rows are open, DC-1 to DC-13 (listed below) |
| releasing-§2.W1 | Older smoke debt | warn | 70 older checks not cleared: 61 blank, and 9 that say "Retired" with no Result line (listed below) |
| releasing-§2.W2 | Lesser bugs and enhancements | warn | no medium or low bug; one enhancement: #2, port to Retail when a ForeverDB-like source exists there (severity:low) |
| releasing-§2.W3 | Screenshots older than the look | warn | newest commit under media/screenshots/ is of 2026-12-27; later commits change what a player sees (list below). Showcase: captured at db04825 (2026-12-13), 88 UI commits since. Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots. |
| releasing-§2.W4 | Something for players changed | pass | `nothing_for_players` is false |
| releasing-§2.W5 | Seed lists | warn | `python3 tools/seeds/matcats.py status`: NEW 1.60.1.71619 (generated from 1.60.1.71139). The new build is frozen in docs/seed-research/2026-12-30-forever-matcats/ and adds six trade goods, one question each |
| releasing-§2.W6 | Low MUST deviations | warn | seven open rows: TC-28a and TC-29 to TC-34 (list below) |
| releasing-§2.W7 | Debug noise and small gaps | warn | ten open rows: two noisy, eight missing (list below). 36 or 37 lines in a normal session, 100 or 200 in 100 unchanged passes, 117 in the report |

## B4: the questions the battery waits for

`TC-28`, and the 13 debug rows under B18.

## B8: smoke rows with no result

All are new since 2.2.0-release and blank.

- CARD-22, `docs/smoke-tests.md:898`: a gathering node's required skill, read from ForeverDB
- TEST-12, `docs/smoke-tests.md:1378`: the sample Bronze Tube reads Not learned everywhere
- FADE-10, `docs/smoke-tests.md:1729`: the windows Tool window scale names, each opened

## B11: hot-path files

All files changed since the tag were compared with it, the vendored ones too. No `OnUpdate` handler and no combat event
handler changed. `modules/Tooltip.lua` itself is unchanged, but the item tooltip's fill (`write`, `modules/Tooltip.lua:349`)
builds its source line through code that changed:

- `modules/Classify.lua`: `addRows` and `nodeOf`, behind `Classify:Sources` and `Classify:Primary`. Sources are now described, filtered and merged by name for each item.
- `libs/LibKa0s/ForeverDBSources.lua` and `libs/LibKa0s/Recipes.lua` (vendored): `DescribeSources`, `ChanceText` and `GatherNode`, which that code calls.
- `core/Format.lua`: `Format.Percent`, the chance's text.
- `modules/RecipeCard.lua`: the zone lookup behind `RC.Gathered`, now over every spot of a merged node.

The fill keeps its lines per item and builds nothing from ForeverDB in combat, which limits the cost. It does not replace the capture.

Looked at and not counted as hot: the mats bar header and its switch, the Taught by row and the Tool window scale run on a click, a
selection or a window's show. `libs/LibKa0s/OptionsSkinPicker.lua` holds an `OnUpdate`, but its diff only scales the window.

## B13: doc findings

- `docs/automated-tests/README.md:22` names bump-version as the judge of the release gate: `STD:docs/automated-tests/README.md:evaluated by bump-version`
- `core/Compat.lua:338`, `modules/ReagentBadges.lua:47`, `tests/test_reagent_badges.lua:578` cite a section in an old form: `STD:comments:client-quirks §4`
- `docs/ARCHITECTURE.md:283` leaves docs/pre-release-checklist/ out of the frozen folders: `TC-31`
- `DEPENDENCIES.md:17` and docs/performance.md hold three old facts: `TC-34`
- `tests/run.lua:96` names a removed color token: `DOCS:tests/run.lua:tc.barNeedleGlow`
- `core/Compat.lua:162`: `Compat.PlainBool` has no caller: `DEAD:core/Compat.lua:Compat.PlainBool`
- `settings/Schema.lua:217`: `NS.ResolvePath` has no caller: `DEAD:settings/Schema.lua:NS.ResolvePath`
- `core/ForeverDBSetup.lua:8` says ForeverDB loads at the library's first lookup and that the Recipe tree is its first reader. It now loads idle after login, through the scheduler (`modules/Classify.lua:83`). No question holds this one yet.

Not counted: `TC-35` (a line citation that has moved) is an audit row of its own. `Compat.ItemUseText`, `Compat.AuctionatorLoaded` and
`MatsBar.MoveCategory` are called only by tests.

Checked with no finding: the paths comments and live docs name, relative links, the documentation map against the files, the case
count (1086) and the slash table. The docs step read the rest at 4d86a68; only README.md changed since.

## B16: Usage words

The recipe list 283, Reagent tags and item tooltips 110, The Recipe tree 177, The tree's card 221, The mats bar 262, The shopping list
and tracker 115, Test mode, skins and the minimap button 168, configuration line 26 (`README.md:177`), total 1362. The section is over the
1250 target and under the 1500 cap. Web links and images were not fetched.

## B18: debug rows that block

- `DEBUG:unsafe:core/TradeCraft.lua:OnSharedFeatureEvent`, `core/TradeCraft.lua:58`
- `DEBUG:missing:modules/Known.lua:Refresh`, `modules/Known.lua:58`
- `DEBUG:missing:modules/RecipeList.lua:Repaint`, `modules/RecipeList.lua:1209`
- `DEBUG:missing:modules/ReagentBadges.lua:paint`, `modules/ReagentBadges.lua:339`
- `DEBUG:missing:modules/Classify.lua:RequestSources`, `modules/Classify.lua:102`
- `DEBUG:missing:modules/RecipeTree.lua:hostShown`, `modules/RecipeTree.lua:679`
- `DEBUG:missing:modules/TreeView.lua:rebuild`, `modules/TreeView.lua:646`
- `DEBUG:missing:modules/Shopping.lua:Add`, `modules/Shopping.lua:158`
- `DEBUG:missing:modules/Shopping.lua:reconcile`, `modules/Shopping.lua:89`
- `DEBUG:missing:modules/Shopping.lua:autoOpen`, `modules/Shopping.lua:290`
- `DEBUG:missing:modules/ShoppingWindow.lua:buy`, `modules/ShoppingWindow.lua:393`
- `DEBUG:missing:modules/Tracker.lua:Check`, `modules/Tracker.lua:157`
- `DEBUG:missing:modules/MatsBar.lua:Refresh`, `modules/MatsBar.lua:738`

## W1: older smoke checks not cleared

All in `docs/smoke-tests.md`. TREE-5, MATS-1 to MATS-5, NAV-1, NAV-5 and NAV-7 are marked retired in their text; a `Result: retired` line on each would clear them.

- INSTALL: INSTALL-1 (:51), INSTALL-2 (:53), INSTALL-3 (:56)
- SLASH: SLASH-1 (:62), SLASH-2 (:64)
- TREE: TREE-1 (:68), TREE-2 (:73), TREE-3 (:75), TREE-4 (:76), TREE-5 (:78), TREE-6 (:80), TREE-7 (:85), TREE-8 (:90)
- MATS: MATS-1 (:705), MATS-2 (:706), MATS-3 (:707), MATS-4 (:708), MATS-5 (:709)
- NAV: NAV-1 (:716), NAV-2 (:717), NAV-3 (:724), NAV-4 (:726), NAV-5 (:734), NAV-6 (:736), NAV-7 (:743)
- CARD: CARD-1 (:744), CARD-2 (:751), CARD-3 (:767), CARD-4 (:773), CARD-5 (:777), CARD-6 (:783), CARD-7 (:794), CARD-8 (:805), CARD-9 (:812), CARD-10 (:819), CARD-11 (:826), CARD-12 (:840), CARD-13 (:852), CARD-14 (:858), CARD-15 (:861)
- PROBE: PROBE-1 (:927)
- DATA: DATA-1 (:938), DATA-2 (:948), DATA-3 (:951)
- ROWS: ROWS-1 (:956), ROWS-2 (:964), ROWS-3 (:967), ROWS-4 (:972), ROWS-5 (:976), ROWS-6 (:980), ROWS-8 (:999), ROWS-9 (:1005), ROWS-10 (:1010), ROWS-11 (:1018), ROWS-16 (:1051)
- BADGES: BADGES-1 (:1170)
- DIAG: DIAG-1 (:1386), DIAG-2 (:1392), DIAG-3 (:1395)
- TRACK: TRACK-1 (:1579), TRACK-2 (:1583), TRACK-3 (:1585), TRACK-4 (:1588), TRACK-5 (:1593), TRACK-6 (:1600), TRACK-7 (:1603), TRACK-8 (:1606), TRACK-9 (:1610)
- WAY: WAY-1 (:1647), WAY-2 (:1650)

## W3: commits that change what a player sees

- b8f60ba and 158ce47: the mats bar header with its Character and Account icons
- 2629173: Taught by on the recipe card
- 9558494: one row for nodes that share a name, and small chances shown as they are
- 79c7044: the Tool window scale setting
- bec2f23: upward flyouts clear the header

## W6: Low deviations

- TC-28a, `tests/test_disabled.lua`: no test logs in while the addon is disabled (goes with TC-28)
- TC-29, `core/Compat.lua:85`: the EllesmereUI ruling has no row in Documented deviations
- TC-30, `modules/ProfessionChooser.lua:255`: the chooser window does not fade
- TC-31, `docs/ARCHITECTURE.md:283`: a frozen folder is not named
- TC-32, `modules/MatsBarHeader.lua:115`: the header icons' tooltips open beside the bar
- TC-33, `tests/perf_budgets.lua:454`: no budget check for the Character and Account switch
- TC-34, `DEPENDENCIES.md:17`: three old facts

TC-35 breaks a SHOULD, so it is not in this count.

## W7: debug rows that do not block

- `DEBUG:missing:modules/RecipeList.lua:startJob`, `modules/RecipeList.lua:1061`
- `DEBUG:missing:modules/Holdings.lua:Source`, `modules/Holdings.lua:76`
- `DEBUG:missing:modules/ProfessionChoice.lua:MaybeAsk`, `modules/ProfessionChoice.lua:127`
- `DEBUG:missing:modules/Tooltip.lua:Attach`, `modules/Tooltip.lua:461`
- `DEBUG:missing:settings/Schema.lua:SchemaRuntime:bar.order`, `settings/Schema.lua:187`
- `DEBUG:missing:core/WaypointSetup.lua:To`, `core/WaypointSetup.lua:231`
- `DEBUG:missing:diagnostics:lists`, `modules/Diagnostics.lua:24`
- `DEBUG:noise:modules/RecipeList.lua:finish`, `modules/RecipeList.lua:1037`
- `DEBUG:noise:diagnostics:probe`, `modules/Diagnostics.lua:139`
- `DEBUG:missing:modules/Tooltip.lua:write`, `modules/Tooltip.lua:349`
