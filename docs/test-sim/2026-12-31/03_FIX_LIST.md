# Test and sim mode re-look, 2026-12-31: the fix list

IDs are this bundle's. Every row applies to **Forever**, the only client.

## P1: wrong or unsafe

None.

## P2: player-visible gaps

| ID | Gap | Cells | Kind | Files | Characterization test (red without the fix) | Smoke |
|---|---|---|---|---|---|---|
| TS-1 | **The sample shopping list is one 6c row.** It shows neither the Price column at the three coins its new 92 px width is estimated for, nor the grayed *not sold here* row. Fix: two more rows, Rune Thread x24 at 12g 34s 56c for Runecloth Bag, and Coarse Thread x4, not sold, for Fine Leather Boots. | P1, P2 | data | `modules/TestMode.lua`, `tests/perf_budgets.lua` | `test mode: the shopping sample shows a price over 10 gold and a row not sold here`, and `test mode: every sample shopping row is for a recipe that takes its item, by the amount it needs` (red: 3 rows expected, 1 drawn) | **TEST-2**, reworded, its Result cleared |

## P3: depth

| ID | Gap | Kind | Files |
|---|---|---|---|
| TS-2 | The docs for TS-1. | doc | `docs/data-flow.md`, `docs/testing.md`, `docs/smoke-tests.md`, `docs/test-cases.md`, the README's Tests badge, `docs/ARCHITECTURE.md`'s list of frozen stores, `docs/performance.md`'s frame count |

## Left for later

None. `SIM:2026-12-14:TS-6`, the last bundle's one open row, was approved and built (`169ed17`).

## Not proposed, with the reason

| Cells | Why |
|---|---|
| P8 | The preview stays up so it can be placed. Its duration shows on the first live toast (TRACK-17). |
| P9 | A sample row in the game's recipe list would be drawn over the player's own recipes. |
| P6 | Test mode ends when combat starts. |

## Trade-offs weighed

- **More rows against a state word.** Three rows still read at a glance and need no new word on `/tc test`, so the default
  sample grew.
- **Why 12g 34s 56c.** It is the price `C.SHOP_WINDOW`'s own comment sizes the column for.
- **Test churn.** One case moves: the sample window's row count (1 to 3) and total (6 to 123462 copper).

## Side findings (reported, left alone)

- Unticking a sample row is remembered until the shopping window next closes (`modules/ShoppingWindow.lua`, `onCheck`), so
  a player who had their own list open and lists the same item finds it unticked when test mode ends. The tick is one
  click away and nothing is bought by it.
- `modules/Tooltip.lua`: the debug step measured `TT.Lines` at CCN 17 and `memoLines` at 19, over the release limit of 15.
- Carried from 2026-12-26: *Add to shopping list* on a recipe acts on the real list while the shopping window shows the
  sample; the shopping window's minimize mark writes `shop.minimized` under test mode; the tracker's strip has no end mark.

## Upstream items

None.
