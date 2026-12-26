# TradeCraft: checklist, 2026-12-26 (standard v2.142.0)

Last release: 2.1.0-release (2026-12-17), 86 commits since. HEAD 5c97a2e on master (the record commit of an earlier re-check; the code is c4787cd "Release 2.2.0"). Re-run after the bump (c4787cd, merged and pushed), the owner's 2.2.0 ruling and both CurseForge sync passes.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current default branch | pass | branch master = default; `git status --porcelain` empty (record left out); after `git fetch`, 0 ahead / 0 behind origin/master |
| releasing-§2.B2 | Vendored LibKa0s is the newest tag | pass | CLAUDE.md:51 v1.142.0 = newest remote tag v1.142.0; byte identity proved by the commit gate (B4) |
| releasing-§2.B3 | Standard reference current | pass | three places present (TOC X-Standard, README badge, CLAUDE.md); docs/forever-quirks.md stamp v2.142.0 = current |
| releasing-§2.B4 | Four-suite battery | pass | check: `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua` 1019 passed, 0 failed, 1 skipped (1020); `ka0s-bounded luacheck .` 0 warnings / 0 errors in 140 files; `python3 tools/seeds/test_matcats.py` 11 tests OK. bump: docs/automated-tests/20261226-113229/manifest.json (committed in c4787cd, run at 2a2f238, release 2.2.0) verdict green, lint/tests/perf/complexity all `pass`, complexity warnings 0, maxCcn 15, blindFiles 0 |
| releasing-§2.B5 | Interface numbers current | pass | TradeCraft.toc:1 `16001` + AllowLoadGameType camelot / ExcludeLoadGameType standard (Forever shape, toc-file-§3); 16001 = clients-§1 Forever row; README badge Forever-1.60.1 matches (`badges_match` true) |
| releasing-§2.B6 | Quirks catalogs current | pass | docs/forever-quirks.md present, stamp v2.142.0; no docs/midnight-quirks.md (not expected, Clients forever) |
| releasing-§2.B7 | Dual-client loads clean | n/a | roster Clients is forever (single client) |
| releasing-§2.B8 | No smoke debt since last release | pass | 45 checks new since 2.1.0-release, all cleared; `smoke.blocking` empty |
| releasing-§2.B9 | No open critical/high bug | pass | `timeout 30 gh issue list --repo tusharsaxena/TradeCraft --state open --label bug --label severity:critical` and `severity:high`: both empty (rc 0) |
| releasing-§2.B10 | Changed schema has upgrade test | pass | NS.SCHEMA_VERSION 6 -> 7 (core/Database.lua:6), step `to = 7` sharedProvider; tests/test_database.lua:184 seeds `schemaVersion = 6` profiles with waypoint.provider, runs OnInitialize, asserts stamp 7 and each provider; passes in B4 |
| releasing-§2.B11 | Changed hot paths have fresh capture | n/a — owner waived for this release | base 2.1.0-release (newest capture docs/perf-analysis/20261210-122656 predates the tag). modules/Tooltip.lua changes the item tooltip fill (4a0e330 roles; 62aa9a5, 8a9caa0 `ready()` and the stepped recipe-index warm). Since the morning's run only 2a2f238 (modules/TrackerToast.lua, TT.Model's head and detail line split into locals) touched addon Lua: the toast's model, built on a craft event, not a hot handler. Owner ruling 2026-12-26 (CommonTasks docs/2026-12-26-RELEASE/00_PLAN.md): B11 waived for this release in TradeCraft |
| releasing-§2.B12 | Version named everywhere | pass | TradeCraft.toc `## Version: 2.2.0`; README.md Version History top row `2.2.0 | 2026-12-26`; core/Namespace.lua `NS.version = "2.2.0"`; docs/smoke-tests.md footer example `v2.2.0`; tests/wow_mock.lua `Version = "2.2.0"`; no README version badge; `git grep 2.1.0` outside history rows and frozen bundles: none |
| releasing-§2.B13 | No doc drift outside README | pass | report-only sync-docs analysis: the morning's pass (clean) plus the delta 1704119..c4787cd (2a2f238, c4787cd), then 5c97a2e (docs/pre-release-checklist/2026-12-26/ only): local helpers in modules/TrackerToast.lua and tests/perf_budgets.lua, no doc names or cites them (`git grep 'TrackerToast.lua:[0-9]'` none); README Tests badge 1019 = docs/test-cases.md:1292 Total 1019 = gate total; version strings rolled by the bump; nothing to change |
| releasing-§2.B14 | CurseForge page matches repo | pass | published (TradeCraft.toc:15 X-Curse-Project-ID 1864888); docs/curseforge.json present at HEAD. Ka0sAddonsCommonTasks docs/2026-12-26-RELEASE/CF_SYNC.md: the lead ran `/dev-copilot:wow-update-curseforge-project apply` for every published addon after the push; this addon's save PUT answered 200 with the 2.2.0 row and its public page shows 2.2.0 dated 2026-12-26; name, slug and summary equal the repo; no other managed source changed since the 2026-12-24/25 sync. Its *Second pass* section: this addon was already at 2.2.0 and its README has not changed since the first pass (only docs/pre-release-checklist/ did), so every published page names 2.2.0. No browser opened by this run (one browser, the lead's) |
| releasing-§2.B15 | Test and sim data re-looked at | pass | docs/automated-tests/20261226-113229/ANALYSIS.md:98-112 "Preview and simulation data", Answer: Refreshed (2026-12-26 re-look, docs/test-sim/2026-12-26/, 20ebfd0) |
| releasing-§2.B16 | README passes wow-readme check | pass | README.md 253 lines; the bump added only the 2.2.0 Version History row (`- ` items, `<br>` only, no placeholder); Usage counter unchanged from the morning: lead 0, The recipe list 283, Reagent tags and item tooltips 110, The Recipe tree 177, The tree's card 183, The mats bar 222, The shopping list and tracker 107, Test mode, skins and the minimap button 168, configuration line README.md:170 26, total 1276 (cap 1500); Tests badge 1019 = test-cases Total. Other rules as the morning's pass |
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
- modules/TrackerToast.lua (2a2f238): TT.Model's headline and detail line split into locals, behavior unchanged.

## B8: checks new since 2.1.0-release (all cleared)

45 checks, each `cleared`; ids in facts.json `smoke.since_tag`.

## W1: older open checks, by theme (70)

CARD 15, ROWS 11, TRACK 9, TREE 8, NAV 7, MATS 5, INSTALL 3, DATA 3, DIAG 3, SLASH 2, WAY 2, PROBE 1, BADGES 1. Full list in facts.json `smoke.older_open`.

## W3: visual commits since the tag, newer than 2026-12-13

5200c8b stacked counters; 8f34217, 1fc63e2, f4bea0d, cc37f0e mats bar counter, slot and flyout look; 7edcd11 slot account total and away look; de458b4 Locations drag list; 4b4d278 test-mode account sample; 1ab87f9 richer Ready to craft toast; 4a0e330 tooltip line roles; 337e7c9 Mats bar Order tab list; 9235c31 icon art cropped 0.08; 20ebfd0 test mode samples; plus re-vendors v1.137.0 to v1.142.0.
