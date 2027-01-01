# Test and sim mode re-look, 2026-12-31 (third run): inventory

Run by `/dev-copilot:wow-test-sim-mode-data release orchestrated` (dev-copilot 3.2.0) as the `sim` step of
`/dev-copilot:wow-pre-release`, on branch `feat/2026-12-30-pre-release`.

**Focus.** The last re-look is `docs/test-sim/2026-12-31-2/` (frozen, nothing to fix). This file records what moved
from its commit (`cd8248c`) to `a8fdb89`; everything older is as that bundle and the ones before it list it.

| Commit | Change | Surface |
|---|---|---|
| `a002052` TC-41 | The recipe list's debug timer starts only while TradeCraft is enabled | none drawn |
| `80930e2` DC-1 | A row or form hook the client refuses at an enable writes a debug line | the debug log only |
| `80930e2` DC-2 | A refused category name, or a category change in combat, writes a debug line beside its chat line | the debug log only |

The files are `modules/RecipeList.lua`, `modules/ReagentBadges.lua` and `settings/PageMatsBarItems.lua`.
`modules/TestMode.lua`, `core/`, `defaults/`, `locales/`, `libs/` and the TOC have no change in that range.

- **Standard:** v2.154.0 (2026-12-31), read from the sibling `WowAddonStandards` checkout, clean and at
  `git ls-remote origin master` (`e0d5927`). It is the version the last bundle graded against.
- **Sim major:** not consumed. `docs/scope.md`: no simulator; preview-mode, *The in-game simulator*, is a MAY.
- **Provenance:** `CLAUDE.md` names LibKa0s v1.152.0, unchanged.
- **Clients:** `forever` (`roster_clients.py TradeCraft`). One client column.

## 1.1 What the addon draws (the rows that changed)

None. No surface, rendering option or event-driven feature was added, changed or removed.

## 1.2 Inventory of test and sim data (groups A to H)

Unchanged since the last bundle except:

- **F. Suites.** Three new cases in `tests/test_debug_trace.lua` and one new step in `tests/test_disabled.lua`, all of
  them about the debug log or its timer. `tests/test_test_mode.lua` is unchanged and passes.
- **G. Smoke rows.** None added or reworded. TEST-2, TEST-12, TEST-13, SHOP-19, TRACK-15 to TRACK-17 and DIAG-12 are
  still unsigned.

## 1.4 The client split and currency

Forever only; `## Interface: 16001`. No sample changed, so no game content id did.

## 1.5 Secret values and combat

Unchanged: Forever has no secret values, and test mode ends when combat starts and refuses during it.

## 1.7 The baseline

At `a8fdb89`, through `ka0s-bounded`:

- `KA0S_KIT_CLIENT=forever lua tests/run.lua --jobs 4`: **1155 passed, 0 failed, 1 skipped** (1156).
- `luacheck .`: **0 warnings / 0 errors** in 148 files.
- `python3 tools/seeds/test_matcats.py`: OK (11 tests).
