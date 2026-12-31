# 01 Inventory: Ka0s TradeCraft settings (2026-12-31, second)

A follow-up to the review of 2026-12-31, run by `/dev-copilot:wow-pre-release` because the code changed after that
inventory. Only what the changed files can affect was read again.

- **Addon:** TradeCraft 2.2.0 at `fc8ead6`, branch `feat/2026-12-30-pre-release`
- **Standard:** v2.153.1
- **Vendored library:** LibKa0s v1.152.0 (a local tag, not pushed yet)
- **Clients:** Forever
- **Follows:** `docs/settings/2026-12-31/`, read at `a508637`, and through it `docs/settings/2026-12-30/`. Every row,
  element and value not named below stands as those two list it
- **Sources:** the code, read as a diff from `8b7a857`, the commit that closed the last bundle. No screenshot was asked
  for or used
- **Baseline:** the suite under the Forever profile, 1150 passed, 0 failed, 1 skipped; lint 0 warnings, 0 errors; the
  category seed's gate OK

## What changed since

| Change | Commit | Does it touch the panel? |
|---|---|---|
| New category name is a plain box with its own Add button beside it again, with LibKa0s v1.152.0 | `5d526f2` | One editor on Mats Bar > Items > My categories. It writes the same `bar.custom`, by Enter or Add, and is refused in combat as before. The locale string Saved left with the save box |
| The library's Options files go back to their text before the save box | `5d526f2` | No row's type, range or default changed |
| Debug lines for the data core, the Professions window, the tree, the shopping list, the tracker and the mats bar | `03adc49` to `772a8a8`, `c489570` | No. A new `format` in `settings/Schema.lua` words a table value for the log only |
| Three items get a category of their own in the shipped seed | `2058da4` | No. *Category for an item* still overrides any of them |
| Test mode's shopping list shows two more rows | `53c04e8` | No |
| A Professions window first opened while TradeCraft is disabled registers nothing | `74bb08c` | No |
| The item tooltip's lines and their memo split into smaller functions | `fc8ead6` | No. *Show where it comes from*, *Show recipes that use it* and *Hold Shift for detail* are read as before, and the memo's key still holds all three |

## Rows

No row was added, removed, moved or re-worded, and no stored path moved. Of the files under `settings/`, only
`OptionsSetup.lua` (three stand-ins removed), `PageMatsBarItems.lua` (the box above) and `Schema.lua` (the log's words)
changed, so the row list and the density table of `docs/settings/2026-12-31/01_INVENTORY.md` hold: no section is over 12
rows and no tab over 6 sections (options-ui-§34).

## New values in the code

| Element | Where | Value | Mark |
|---|---|---|---|
| Items one debug line lists before "and N more" | `core/DebugLogSetup.lua`, `NS.DebugList` | 12 | n/a: the debug log's own text, no display |
| Length of a table value in a debug line | `settings/Schema.lua`, `TEXT_MAX` | 200 characters | n/a: the same |
