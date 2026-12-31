# Test and sim mode re-look, 2026-12-31 (second run): inventory

Run by `/dev-copilot:wow-test-sim-mode-data release orchestrated` (dev-copilot 3.2.0) as the `sim` step of
`/dev-copilot:wow-pre-release`, on branch `feat/2026-12-30-pre-release`.

**Focus.** The last re-look is `docs/test-sim/2026-12-31/` (frozen; TS-1 and TS-2 landed at `53c04e8`). This file records
what moved from there to `826df64`; everything older is as that bundle and the five before it list it.

| Commit | Change | Surface |
|---|---|---|
| `5d526f2` SB-SET | New category name is a plain box with its own Add button again; LibKa0s v1.152.0 | the settings pages (no sample) |
| `74bb08c` TC-40 | A Professions window first opened while disabled registers no callback until the addon stands up | none drawn while disabled |
| `fc8ead6` | `memoLines` and `TT.Lines` split for the complexity limit; the sample branch still runs first | the item tooltip, same lines |
| `5f82d59` DC-1, DC-2 | A debug line and a report line when a fight hides the tracker; the unreadable reagent list said once | the debug log and the report only |

`modules/TestMode.lua`, the settings schema, `defaults/`, `core/Constants.lua` and the TOC have no change in that range.

- **Standard:** v2.154.0 (2026-12-31), read from the sibling `WowAddonStandards` checkout, clean and at
  `git ls-remote origin master` (`e0d5927`). `preview-mode` last changed in v2.151.0, before the last bundle's v2.153.1.
  What v2.154.0 adds is the save box for an addon's own windows (standalone-windows, options-ui-§36, anti-pattern #151).
- **Sim major:** not consumed. `docs/scope.md`: no simulator; preview-mode, *The in-game simulator*, is a MAY.
- **Provenance:** `CLAUDE.md` names LibKa0s v1.152.0, above every binding tag preview-mode names. Its payload change in
  the range is the save box files alone: no strip, toast or fade moved.
- **Clients:** `forever` (`roster_clients.py TradeCraft`). One client column.
- **Deviations read:** `docs/ARCHITECTURE.md`, `## Documented deviations`; none covers a test-mode sample.

## 1.1 What the addon draws (the rows that changed)

| Row | Feature or state | Source |
|---|---|---|
| Q1 | The item tooltip's block, after the split | `modules/Tooltip.lua` (`TT.Lines`, `liveLines`, `memoKey`) |
| Q2 | The recipe marks and reagent badges after the window was first opened disabled, then enabled | `modules/RecipeList.lua`, `modules/ReagentBadges.lua` (`Hook`) |
| Q3 | The tracker hidden for a fight, and the log and report saying so | `modules/Tracker.lua` (`wanted`, `HiddenWhy`) |

**Event-driven features new since the last bundle:** none.

## 1.2 Inventory of test and sim data (groups A to H)

Unchanged since `docs/test-sim/2026-12-31/01_INVENTORY.md` except:

- **A. Test mode.** The data sets are unchanged. `TT.Lines` asks `NS.TestMode.TooltipLines` before any live read, and the
  memo's key still carries test mode. `TR.HiddenWhy` answers nil in test mode, so the sample never logs a hidden list.
- **B. Unlock preview.** None. **C. Simulator.** None. **D. One-shot previews.** The chooser's rows, unchanged.
- **E. Sample people.** None.
- **F. Suites.** New cases in `tests/test_tooltip.lua` (Q1), `tests/test_disabled.lua` (Q2) and
  `tests/test_debug_trace.lua` (Q3). `tests/test_test_mode.lua` is unchanged and passes.
- **G. Smoke rows.** DIAG-12 is new and unsigned. TEST-2, TEST-12, TEST-13, SHOP-19 and TRACK-15 to TRACK-17 are still
  unsigned.
- **H. Docs.** `docs/data-flow.md`, `docs/module-map.md`, `docs/testing.md` and the README's test mode paragraph still
  describe what the code does.

## 1.4 The client split and currency

Forever only; `## Interface: 16001`. No sample changed, so no game content id did. Suite cases still pair the sample
shopping rows and the Used in rows with the vendored Forever recipe table.

## 1.5 Secret values and combat

Forever has no secret values. Test mode ends when combat starts and refuses during it, unchanged; suite cases hold both.
The tracker hidden in a fight cannot show in test mode; suite cases drive it, and TRACK-16 and DIAG-12 check it in game.

## 1.7 The baseline

At `826df64`, through `ka0s-bounded`:

- `KA0S_KIT_CLIENT=forever lua tests/run.lua --jobs 4`: **1152 passed, 0 failed, 1 skipped** (1153).
- `luacheck .`: **0 warnings / 0 errors** in 148 files.
- `python3 tools/seeds/test_matcats.py`: OK (11 tests).
