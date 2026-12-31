# 01 Inventory: Ka0s TradeCraft settings (2026-12-31, fourth)

Run by `/dev-copilot:wow-pre-release` because one Lua file changed after the last inventory. The standard's settings
section reads as it did then, so only what that file can affect was read again.

- **Addon:** TradeCraft 2.2.0 at `5825b4f`, branch `feat/2026-12-30-pre-release`
- **Standard:** v2.154.0
- **Vendored library:** LibKa0s v1.152.0
- **Clients:** Forever
- **Follows:** `docs/settings/2026-12-31-3/`, which read the whole panel at `cee2d58`
- **Sources:** the code. No screenshot was asked for or used
- **Baseline:** the suite under the Forever profile, 1152 passed, 0 failed, 1 skipped; lint 0 warnings, 0 errors; the
  category seed's gate OK

## What changed since

| Change | Commit | Does it touch the panel? |
|---|---|---|
| The recipe list starts no debug timer while TradeCraft is disabled (`noteRowsSoon` in `modules/RecipeList.lua`) | `a002052` | No. It adds one check of whether TradeCraft is running, reads no setting and draws nothing. The delay is still `PASS_DELAY`, 0.25 seconds, which *Fixed by design* covers |
| *Fixed by design* names the function or constant instead of a line number | `5825b4f` | Documentation only. See `02_FINDINGS.md` |

## Rows, elements and knobs

Nothing under `settings/`, `locales/` or `core/` changed since the last inventory, and neither did the vendored library.
Its 154 rows, its density counts and its text box check hold as written there. The change adds no element and no knob.
