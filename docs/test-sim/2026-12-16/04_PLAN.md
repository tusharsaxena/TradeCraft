# Test and sim mode re-look, 2026-12-16: the plan (Phase 2b)

Files 01 to 03 are frozen from approval on; only this file's ledger moves. Branch:
`feat/2026-12-16-pre-release` (the run's branch, which takes precedence over `feat/<date>-test-sim`).
Client: **Forever** only (roster Clients `Forever`); there is no simulator, so test mode is the only
data source. Standard v2.134.0.

## The approved rows

TS-1 to TS-7, as `03_FIX_LIST.md` records them under *Owner approval* (the owner's "update test/sim
mode data (we'll be releasing changes soon)", 2026-12-16). TS-8 and TS-9 stay **DEFERRED** with the
reasons recorded there.

## The owner's answers

None asked: the run had no one to ask. `03_FIX_LIST.md`'s *Claude's calls* stand as the decisions.

## Claude's calls during execution

- **One commit per fix**, subject `TS2-<n>: ...` (TS2-1 is TS-1, and so on), each moving its ledger
  row. TS2-0 was the Phase 1 bundle.
- **TS-1's body offset** is the chooser's own: the strip's `onOffset` re-anchors the body under the
  chrome's top and re-sizes the window (`placeBody`), because a HUD chrome's `HeightFor` counts no
  strip and its `placeTop` is private to `TreeChrome`. `TreeChrome` is unchanged.
- **Smoke rows land with their fix**; the index rows and the *Pending sign-off* row land with TS-7.

## Gate

After each fix: `KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua
--jobs auto` (0 failed), `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0) and
`python3 tools/seeds/test_matcats.py`. Baseline before TS2-1: 893 passed, 0 failed, 1 skipped (894).
After TS2-7: 898 passed, 0 failed, 1 skipped (899); luacheck 0/0; the matcats gate OK.

## Ledger

| Fix | Item | Status | Commit | Notes |
|---|---|---|---|---|
| TS-1 | TS2-1 | Done | TS2-1 | `test_profession_choice`: the PREVIEW strip case, seen red (no strip); CHOOSE-9 |
| TS-2 | TS2-2 | Done | TS2-2 | `test_test_mode`: Weak Flux's header case, seen red (2s 50c); `test_prices`: `opts.price` wins, seen red; TEST-8 |
| TS-3 | TS2-3 | Done | TS2-3 | `test_test_mode`: the gathered tooltip sample's AH case, seen red (no AH); TEST-8's tooltip line; TEST-1's Copper Ore clause reworded, its Result cleared |
| TS-4 | TS2-4 | Done | TS2-4 | `test_waypoint`: an arrow already built stays dark under Chat only and TomTom loaded; pins existing behavior, seen red under the guard-removed `ShowSample` mutation (in a scratch copy). Phase 1 missed that the R8-TC3 case already pinned the never-built path (`test_waypoint:338-349`); the new case adds the built-arrow path. TEST-3 reworded, its Result cleared |
| TS-5 | TS2-5 | Done | TS2-5 | `test_fade`: test mode's shows and hides through the fader; pins existing behavior, seen red under a test-mode show around the fader (in a scratch copy); FADE-7 |
| TS-6 | TS2-6 | Done | TS2-6 | TEST-7 expects `AH` on the gathered tags and none on the vendor tag; its Result cleared. Smoke only, no case |
| TS-7 | TS2-7 | Done | TS2-7 | README test mode paragraph, `data-flow.md`'s Test mode, `module-map.md` (TestMode, ProfessionChooser), `testing.md` (five suite rows), the smoke index and a Pending sign-off row, `test-cases.md` and the badge regenerated (898), the ARCHITECTURE frozen-store list |
