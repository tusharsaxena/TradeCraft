# 01 Inventory: Ka0s TradeCraft settings (2026-12-31)

A follow-up to the review of 2026-12-30, run by `/dev-copilot:wow-pre-release` because the code changed after that
inventory. Only what the changed files can affect was read again.

- **Addon:** TradeCraft 2.2.0 at `a508637`, branch `feat/2026-12-30-pre-release`
- **Standard:** v2.153.1
- **Vendored library:** LibKa0s v1.151.1 (a local tag, not pushed yet)
- **Clients:** Forever
- **Follows:** `docs/settings/2026-12-30/`, read at `a4908ed`. Every row, element and value not named below stands as it lists it
- **Sources:** the schema as the headless harness loads it, and the code. No screenshot was asked for or used

## What changed since

From `a4908ed` to `169ed17`, the last commit before this step:

| Change | Commit | Does it touch the panel? |
|---|---|---|
| LibKa0s v1.151.0 and v1.151.1: save boxes, and unsaved text dropped with its profile | `509a885`, `df979d7` | No row's type, range or default changed |
| New category name is a save box with Add inside it | `bb64fda` | One editor on Mats Bar > Items > My categories. It writes the same `bar.custom` and is refused in combat as before |
| A disabled TradeCraft leaves EllesmereUI's Profession Tabs alone | `7fbd5e8` | No. *Enable Ka0s TradeCraft* writes the choice back when it is turned on |
| The profession window chooser fades | `db7508d` | No row. *Fade windows and displays* and its two durations now cover it |
| The mats bar header's tooltips open centered above their icons | `c3acfca` | No |
| Vendor prices in coins; the shopping list's price column is 92 px, was 80 | `169ed17` | No. The column is part of the window's fixed layout |
| Test mode calls Bronze Tube not learned in Used in too | `b7f7dc4` | No |
| Two unused names removed | `621b5bd`, `8c02e6e` | No |

This step's own work, the nine commits from `dfc1147` to `a508637`, built the rulings of 2026-12-30.

## Rows added by the rulings

Twelve stored paths. No stored path moved.

| Page > tab > section | Path | Label | Default | Min / max / step | Dims while |
|---|---|---|---|---|---|
| Recipe List > Recipe list > Recipe rows | `list.profit` | Show profit per craft | on | | the pips are off |
| the same | `list.diffColors` | Color names by difficulty | on | | the pips are off |
| Recipe List > Recipe list > Reagents | `list.badges` | Show source badges | on | | |
| Recipe Tree > Recipe tree > Window | `tree.scale` | Recipe tree scale | 1 | 0.5 / 2 / 0.05 | |
| Tooltips > General | `tooltip.source` | Show where it comes from | on | | the block is off |
| the same | `tooltip.usedIn` | Show recipes that use it | on | | the block is off |
| Shopping and Tracker > Shopping list | `shop.scale` | Shopping list scale | 1 | 0.5 / 2 / 0.05 | |
| Shopping and Tracker > Tracker | `tracker.toastDuration` | Toast duration (seconds) | 8 | 2 / 30 / 1 | the toast is off |
| the same | `tracker.hideInCombat` | Hide in combat | off | | |
| the same | `tracker.scale` | Tracker scale | 1 | 0.5 / 2 / 0.05 | |
| the same | `tracker.alpha` | Tracker opacity | 1 | 0.1 / 1 / 0.05 | |
| none, drawn by no control | `tracker.toastPoint` | none | top, 160 px down | | written by a drag in test mode |

## Density

The ceiling is 12 rows to a section and 6 sections to a tab (options-ui-§34). Counted from the loaded schema.

| Page | Tab | Rows by section |
|---|---|---|
| General | Master controls, Window | 9 and 2 buttons; 4 |
| Recipe List | Recipe list | Recipe rows 6, Reagents 1 |
| Recipe Tree | Recipe tree | Window 5, What it shows 2, Sources 2 |
| Mats Bar | General | 1, then Visibility 3 and the Opacity mirror |
| Mats Bar | Layout | Bar 8 and the Scale mirror, Flyout 8 (one of the two layouts hides some) |
| Mats Bar | Look | Backdrop and border 10, Flyout 10 and a note that shows under the grid, Slots 11 |
| Mats Bar | Counts and names | 2, then Bags count 12, Account total 12, Category names 5 |
| Mats Bar | Items, Order | 6 headed editors; 1 list |
| Tooltips | General | 4 |
| Shopping and Tracker | Shopping and tracker | Shopping list 2, Tracker 6 |

No section is over the ceiling. The two that were on 2026-12-30, Slots at 17 and Bags count at 13, are not any more.
