# Ka0s TradeCraft: debug coverage, plan, 2026-12-31 (second)

Status: closed

Both questions are saved in `docs/pre-release-checklist/attempt.json` under the debug step.

## Ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:missing:modules/RecipeList.lua:stand-up` | 2026-12-31, yes, as recommended | a recipe list the client refuses to hook at an enable says so, and its marks are not counted; a schematic form the client refuses to hook at an enable says so, once per enable | none, it takes a client patch | 80930e2 |
| DC-2 | `DEBUG:missing:settings/PageMatsBarItems.lua:addCategory` | 2026-12-31, yes, as recommended | a category of the player's own that is refused has its reason in the log too | none | 80930e2 |

**DC-1's words differ from the proposal.** The fix list said that no mark is drawn in that state. The new test shows otherwise: each
repaint still marks the rows on screen, and only rows laid out later stay plain. So the lines read `[List] row marks unavailable on
new rows: the client took no row hook` and `[List] rows not counted: no row hook, marks at a repaint only`. The tags' line is as proposed.

## Counts

| | Before | After |
|---|---|---|
| Lines in a normal session | 85 | 85 |
| Lines in a steady state of 100 passes | 200, all from 4d | 200, all from 4d |
| Lines in the diagnostics report | 65 | 65 |
| Lines that name the refused hooks (7b) | 0 | 2, and one that says why no rows are counted |

The same session was played again after both rows: `docs/debug-coverage/2026-12-31-3/`, which also says what its step 7b changed.
