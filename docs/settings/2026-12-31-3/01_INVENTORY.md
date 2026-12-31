# 01 Inventory: Ka0s TradeCraft settings (2026-12-31, third)

Run by `/dev-copilot:wow-pre-release` because code changed after the last inventory. The standard's settings section
changed too, so the whole panel was read again and not only the changed files.

- **Addon:** TradeCraft 2.2.0 at `cee2d58`, branch `feat/2026-12-30-pre-release`
- **Standard:** v2.154.0
- **Vendored library:** LibKa0s v1.152.0
- **Clients:** Forever
- **Follows:** `docs/settings/2026-12-31-2/`, read at `fc8ead6`, and through it `docs/settings/2026-12-31/` and
  `docs/settings/2026-12-30/`
- **Sources:** the schema and the store's defaults as the headless harness loads them, and the code. No screenshot was
  asked for or used
- **Baseline:** the suite under the Forever profile, 1152 passed, 0 failed, 1 skipped; lint 0 warnings, 0 errors; the
  category seed's gate OK

## What changed since

| Change | Commit | Does it touch the panel? |
|---|---|---|
| The tracker says in the debug log, once per fight, that Hide in combat took it down, and the diagnostics report gives the same reason | `5f82d59` | No. `tracker.hideInCombat` is read as before, and the list shows and hides at the same moments |
| An unreadable reagent list is logged once, not at every repaint | `5f82d59` | No |
| The standard's new options-ui-§36: a settings page has no save box | v2.154.0 | No. See below |

## Rows

The harness lists 154 rows with a stored path over the six pages, and one note. Read again, each with its label, tooltip,
default, range and dimming:

- No row was added, removed, moved or re-worded since `docs/settings/2026-12-31/01_INVENTORY.md`, so its row list and
  density table hold: no section is over 12 rows and no tab over 6 sections (options-ui-§34).
- Every row's default is the store's own default. Three have no plain stored value to compare, by design: Debug
  console, Test mode, and Minimap button, which reads the stored hidden flag the other way round. No stored default
  is without a row.
- Every number has a least value, a most value and a step. The longest label has 37 characters, under the budget of 40.
- Every row that dims for another row names it in its tooltip. Two dim for another addon and say so in their own words:
  Count the bank and alts, and Profession window. The two fade sliders keep the library's words.

## Text boxes (options-ui-§36)

One text box is on a settings page: New category name on Mats Bar > Items (`settings/PageMatsBarItems.lua:298`). It is
AceGUI's own EditBox, stores on Enter, and has no save state. The Add button beside it makes the category, which is the
form the owner had put back on 2026-12-31 (`5d526f2`). TradeCraft's own windows have no text box.

## New values in the code

None.
