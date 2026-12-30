Status: awaiting rulings
Lenses: coverage, layout, words

# 04 Plan: Ka0s TradeCraft settings (2026-12-30)

## Rulings

| Decision | Question id | Ruling | Date |
|---|---|---|---|
| D-1 | `SETTINGS:gap:modules/TreeChrome.lua:window-scale` | pending | |
| D-2 | `SETTINGS:gap:modules/Tracker.lua:opacity-and-combat` | pending | |
| D-3 | `SETTINGS:gap:modules/TrackerToast.lua:duration-and-place` | pending | |
| D-4 | `SETTINGS:gap:modules/RecipeList.lua:row-parts` | pending | |
| D-5 | `SETTINGS:gap:modules/ReagentBadges.lua:badges` | pending | |
| D-6 | `SETTINGS:gap:modules/Tooltip.lua:lines` | pending | |
| D-7 | `SETTINGS:gap:docs/settings-panel.md:fixed-by-design` | pending | |
| D-8 | `SETTINGS:move:bar/Look` | pending | |
| D-9 | `SETTINGS:words:all/page-names` | pending | |
| D-10 | `SETTINGS:words:all/defaults` | pending | |
| D-11 | `SETTINGS:words:general/Master controls` | pending | |
| D-12 | `SETTINGS:words:tree/Recipe tree` | pending | |
| D-13 | `SETTINGS:words:bar/Layout` | pending | |
| D-14 | `SETTINGS:words:bar/Look` | pending | |

## Final layout

Written from the rulings, starting from the target panel in `03_PROPOSAL.md`.

## Claude's calls

Settled here because each follows a written rule and no player would choose differently:

- The default line is stamped with `defaultAfter`, so the library works it out and it follows a changed default.
- The new number and name rows on the Counts and names tab keep their stored paths.
- Tracker opacity stops at 10%.
- No scale is offered for the toast, since its duration and place cover what a player would reach for.

## Ledger

Items are cut when the rulings are in. One item is one commit, and each commit keeps the gate green.

| Item | From | What | State |
|---|---|---|---|
| SET-01 | D-1 | Three window scales | waiting |
| SET-02 | D-2 | Tracker opacity and Hide in combat | waiting |
| SET-03 | D-3 | Toast duration and place | waiting |
| SET-04 | D-4 | Recipe row switches | waiting |
| SET-05 | D-5 | Source badges switch | waiting |
| SET-06 | D-6 | Tooltip line switches | waiting |
| SET-07 | D-8 | Counts and names tab and the grid note | waiting |
| SET-08 | D-12, D-13, D-14 | Labels, needs tails and the two missing dims | waiting |
| SET-09 | D-10 | Default lines and shared tooltip words | waiting |
| SET-10 | D-9, D-11 | Page names, Defaults tooltips and the reset popup | waiting |
| SET-11 | D-7 | Fixed by design table | waiting |
