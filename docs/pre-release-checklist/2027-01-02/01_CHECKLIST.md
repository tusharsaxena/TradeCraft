# TradeCraft: release checklist, 2027-01-02

HEAD 1a7c6249 on master. Moment: after-bump. Standard v2.154.0. Carried rows speak of the commit they were read at, and their lists are in the ready record: `git show 85421fba^:docs/pre-release-checklist/2027-01-02/01_CHECKLIST.md`.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current branch | pass | `git status --porcelain` empty; on master; HEAD and origin/master are both 1a7c6249 after `git fetch` |
| releasing-§2.B2 | Newest LibKa0s | pass | carried from the ready record of 2027-01-02: `CLAUDE.md:51` v1.152.0 = newest tag v1.152.0; the payload test passed in the commit gate (B4) |
| releasing-§2.B3 | Standard reference | pass | carried from the ready record of 2027-01-02: TOC line, README badge and CLAUDE.md section all present; docs/forever-quirks.md stamped v2.154.0, the current version |
| releasing-§2.B4 | Four-suite battery | pass | The gate on this tree, in a clone (85421fba, the same tree as HEAD): Total: 0 warnings / 0 errors in 148 files; 1155 passed, 0 failed, 1 skipped, 1156 total (4 shards), run alone twice; the first run, under the load of four other addons, had one failure, a time budget (testModeStart 33.7 ms of 32; 12.7 to 14.2 ms in three runs alone). The battery docs/automated-tests/20270101-113540 for 2.3.0 still covers it (`holds --step tests` prints `holds`) |
| releasing-§2.B5 | Interface numbers | pass | carried from the ready record of 2027-01-02: `TradeCraft.toc:1` 16001 = the Forever number of clients-§1 and `forever=16001`, passed by the chain; the roster says Forever only, so there is no Retail number; README badge 1.60.1 matches |
| releasing-§2.B6 | Quirks catalog | pass | carried from the ready record of 2027-01-02: docs/forever-quirks.md present, v2.154.0; no docs/midnight-quirks.md, as a Forever-only addon should have |
| releasing-§2.B7 | Loads clean on each client | n/a | carried from the ready record of 2027-01-02: the roster's Clients value is Forever alone, so this dual-client check does not apply |
| releasing-§2.B8 | Smoke rows since the last release | pass | carried from the ready record of 2027-01-02: `smoke.blocking` is empty: 60 checks new or reworded since 2.2.0-release, all cleared. The last 26 were marked in 481e89b, "pass (the owner's word, 2027-01-01)" (listed below) |
| releasing-§2.B9 | Critical and high bugs | pass | `gh issue list --repo tusharsaxena/TradeCraft --state open --label bug` with `severity:critical`, then `severity:high`: both list nothing |
| releasing-§2.B10 | Upgrade test for a changed schema | n/a | carried from the ready record of 2027-01-02: the schema did not change: 7 at the tag and at HEAD (`core/Database.lua:6`), no migration file changed |
| releasing-§2.B11 | In-game capture for changed hot paths | block (waived by the owner 2027-01-01: "skip perf". No further reason given.) | carried from the ready record of 2027-01-02: the item tooltip's fill changed since the tag (list below), and the newest capture, docs/perf-analysis/20261210-122656 (334708c, 2026-12-10), is older. The waiver is in attempt.json (4e338f2), so this does not stop the release |
| releasing-§2.B12 | Version named everywhere | pass | `TradeCraft.toc` and the README Version History top row (2027-01-02) say 2.3.0, and so does `core/Namespace.lua:10` |
| releasing-§2.B13 | Docs outside the README | pass | Only the files changed since the ready record were looked at, 5 of them: each change is the version number (and its release date), the README row. None misstates the code |
| releasing-§2.B14 | CurseForge page | pass | The live project, read on authors.curseforge.com after the last save, against master at 1a7c6249: all 19 fields `same` (`preview` false) |
| releasing-§2.B15 | Test and sim data | pass | carried from the ready record of 2027-01-02: docs/automated-tests/20270101-113540/ANALYSIS.md, *Preview and simulation data*: Current. docs/test-sim/2026-12-31-3/03_FIX_LIST.md: nothing to fix, so no P1 row. Only comments in two core files changed since that look |
| releasing-§2.B16 | README check | pass | carried from the ready record of 2027-01-02: No finding. Its changed lines were read against the code. 265 lines, Usage 1457 words (cap 1500), no sub-section over 300 |
| releasing-§2.B17 | Audit deviations, Medium and above | pass | carried from the ready record of 2027-01-02: docs/audits/2026-12-31-4 against v2.154.0: one such row, TC-41 (Medium), closed by a002052; `modules/RecipeList.lua:1149` checks `running()` before it starts the timer |
| releasing-§2.B18 | Debug coverage | pass | carried from the ready record of 2027-01-02: docs/debug-coverage/2026-12-31-3 covers the tree (`holds --step debug`: holds) and has no open row. Its one unsafe line is in the library and is counted under W7 |
| releasing-§2.W1 | Older smoke debt | warn | carried from the ready record of 2027-01-02: 72 older checks not cleared: 63 blank, and 9 that say "Retired" with no Result line (listed below) |
| releasing-§2.W2 | Lesser bugs and enhancements | warn | carried from the ready record of 2027-01-02: no medium or low bug; one enhancement: #2, port to Retail when a ForeverDB-like source exists there (severity:low) |
| releasing-§2.W3 | Screenshots older than the look | warn | carried from the ready record of 2027-01-02: newest commit under media/screenshots/ is of 2026-12-27; later commits change what a player sees (list below). Showcase: captured at db04825 (2026-12-13), 120 UI commits since. Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots. |
| releasing-§2.W4 | Something for players changed | pass | carried from the ready record of 2027-01-02: `nothing_for_players` is false |
| releasing-§2.W5 | Seed lists | pass | carried from the ready record of 2027-01-02: `python3 tools/seeds/matcats.py status`: CURRENT 1.60.1.71619 |
| releasing-§2.W6 | Low MUST deviations | pass | carried from the ready record of 2027-01-02: none open: TC-41a closed by a002052 (`tests/test_disabled.lua:756`), TC-42 closed by 5825b4f (`docs/settings-panel.md:320`) |
| releasing-§2.W7 | Debug noise and small gaps | warn | carried from the ready record of 2027-01-02: no open row in the addon; two wait for LibKa0s (below). 85 lines in a normal session, 200 in 100 unchanged passes, 65 in the report |

## B13: the files changed since the ready record

- `README.md`
- `TradeCraft.toc`
- `core/Namespace.lua`
- `docs/smoke-tests.md`
- `tests/wow_mock.lua`
