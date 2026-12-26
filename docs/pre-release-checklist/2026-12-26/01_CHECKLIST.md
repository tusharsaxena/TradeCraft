# TradeCraft: checklist, 2026-12-26 (standard v2.142.0)

Last release: 2.1.0-release (2026-12-17), 84 commits since. HEAD 2a2f238 on master.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current default branch | pass | branch master = default; `git status --porcelain` empty (record left out); after `git fetch`, 0 behind origin/master (1 ahead: 2a2f238) |
| releasing-§2.B2 | Vendored LibKa0s is the newest tag | pass | CLAUDE.md:51 v1.142.0 = newest remote tag v1.142.0 (byte identity proved in Step 2's battery) |
| releasing-§2.B3 | Standard reference current | pass | three places present (TOC X-Standard, README badge, CLAUDE.md); docs/forever-quirks.md stamp v2.142.0 = current (a3f2154) |
| releasing-§2.B4 | Four-suite battery | owed — Step 2 | bump-version Step 2 runs the battery (both halves); the commit gate was not run here |
| releasing-§2.B5 | Interface numbers current | pass | TradeCraft.toc:1 `16001` + AllowLoadGameType camelot / ExcludeLoadGameType standard (Forever shape, toc-file-§3); 16001 = clients-§1 Forever row (clients.md:18); README badge Forever-1.60.1 matches (`badges_match` true) |
| releasing-§2.B6 | Quirks catalogs current | pass | docs/forever-quirks.md present, stamp v2.142.0; no docs/midnight-quirks.md (not expected, Clients forever) |
| releasing-§2.B7 | Dual-client loads clean | n/a | roster Clients is forever (single client) |
| releasing-§2.B8 | No smoke debt since last release | pass | 45 checks new since 2.1.0-release, all cleared (results dated 2026-12-18 to 2026-12-26); `smoke.blocking` empty |
| releasing-§2.B9 | No open critical/high bug | pass | `timeout 30 gh issue list --repo tusharsaxena/TradeCraft --state open --label bug --label severity:critical` and `severity:high`: both empty (rc 0) |
| releasing-§2.B10 | Changed schema has upgrade test | pass | NS.SCHEMA_VERSION 6 -> 7 (core/Database.lua:6), step `to = 7` sharedProvider; tests/test_database.lua:184 seeds `schemaVersion = 6` profiles with waypoint.provider, runs OnInitialize, asserts stamp 7 and each provider; must pass in Step 2's battery |
| releasing-§2.B11 | Changed hot paths have fresh capture | n/a — owner waived for this release | base 2.1.0-release (newest capture docs/perf-analysis/20261210-122656 predates the tag). modules/Tooltip.lua changes the item tooltip fill (4a0e330 roles; 62aa9a5, 8a9caa0 `ready()` and the stepped recipe-index warm). Owner ruling 2026-12-26 (CommonTasks docs/2026-12-26-RELEASE/00_PLAN.md): B11 waived for this release in TradeCraft, no fresh in-game capture |
| releasing-§2.B12 | Version named everywhere | owed — Step 4 | TOC 2.1.0 = at tag 2.1.0; bump not yet run |
| releasing-§2.B13 | No doc drift outside README | pass | report-only sync-docs analysis, this morning's full pass (clean) plus the delta since b7820a0: README Tests badge 1019 = docs/test-cases.md:1292 Total 1019 (test_test_mode 30 -> 32 with TS3's cases); docs/testing.md, docs/module-map.md, docs/data-flow.md and docs/ARCHITECTURE.md rows updated with the TS3 code (modules/TestMode.lua, MatsBar.lua, TrackerToast.lua); nothing to change |
| releasing-§2.B14 | CurseForge page matches repo | owed — after the bump | published (TradeCraft.toc X-Curse-Project-ID 1864888); docs/curseforge.json present at HEAD; `/dev-copilot:wow-update-curseforge-project apply` once the bump is on master and pushed (releasing-§4 step 6) |
| releasing-§2.B15 | Test and sim data re-looked at | owed — Step 1b | bump-version Step 1b records it in the release bundle's ANALYSIS.md |
| releasing-§2.B16 | README passes wow-readme check | pass | README.md 252 lines; counter: lead 0, The recipe list 283, Reagent tags and item tooltips 110, The Recipe tree 177, The tree's card 183, The mats bar 222, The shopping list and tracker 107, Test mode, skins and the minimap button 168, configuration line README.md:170 26, total 1276 (cap 1500); no table. Slash parity: `/tc config` in the configuration line (676795e); `probe` left to help by the owner's 2026-12-26 B16 ruling. Other rules as this morning's pass |
| releasing-§2.W1 | Older smoke debt | warn | 70 checks not new and not cleared (themes below) |
| releasing-§2.W2 | Open lesser bugs and enhancements | warn | bug+severity:medium 0, bug+severity:low 0; enhancement 2: #7 "Mats bar: add a header with a Character / Account mode toggle", #2 "Port TradeCraft to Retail when a ForeverDB-like data source exists for Retail" |
| releasing-§2.W3 | Screenshots older than the look | warn | newest media/screenshots/ commit 2026-12-13; visual commits since the tag listed below. Fix: `/dev-copilot:wow-screenshot-showcase` |
| releasing-§2.W4 | Nothing for players changed | pass | `pkgmeta.nothing_for_players` false |

No id in the fetched releasing-§2 is missing from or retired against the command's descriptions; none of its descriptions is stale.

## B11: hot-path files (owner waived for this release)

- modules/Tooltip.lua: the item tooltip fill through LibKa0s-TooltipBlock-1.0 (4a0e330 AppendRoles; 8a9caa0, 62aa9a5 `ready()` and the stepped index warm, paused in combat). Tooltip fill plus a per-frame job: hot path.
- libs/LibKa0s/TooltipBlock.lua, TooltipBlockRoles.lua, Stepper.lua, Recipes.lua (re-vendors v1.137.0 to v1.142.0): the code those call.
- libs/LibKa0s/DebugLogTiming.lua: the long-frame watch, set only while wanted (DebugLogTiming.lua:209): debug-only, n/a.
- modules/TestMode.lua, MatsBar.lua, TrackerToast.lua (TS3): test mode's samples and the toast preview, drawn only while test mode is on.

## B8: checks new since 2.1.0-release (all cleared)

45 checks, each `cleared`; ids in facts.json `smoke.since_tag`.

## W1: older open checks, by theme (70)

CARD 15, ROWS 11, TRACK 9, TREE 8, NAV 7, MATS 5, INSTALL 3, DATA 3, DIAG 3, SLASH 2, WAY 2, PROBE 1, BADGES 1. Full list in facts.json `smoke.older_open`.

## W3: visual commits since the tag, newer than 2026-12-13

5200c8b stacked counters; 8f34217, 1fc63e2, f4bea0d, cc37f0e mats bar counter, slot and flyout look; 7edcd11 slot account total and away look; de458b4 Locations drag list; 4b4d278 test-mode account sample; 1ab87f9 richer Ready to craft toast; 4a0e330 tooltip line roles; 337e7c9 Mats bar Order tab list; 9235c31 icon art cropped 0.08; 20ebfd0 test mode samples; plus re-vendors v1.137.0 to v1.142.0.
