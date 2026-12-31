# Test and sim mode re-look, 2026-12-31 (second run): the fix list

Nothing to fix.

## Left for later

None. No row of an earlier bundle is open.

## Not proposed, with the reason

The last bundle's three rows stand, each with its reason there: the toast's duration (P8), recipe row parts turned off
(P9) and the tracker hidden in combat (P6).

## Side findings (reported, left alone)

- Closed since the last bundle: `TT.Lines` and `memoLines` were over the complexity limit; `fc8ead6` split them.
- Carried from the last bundle: unticking a sample shopping row is remembered until the shopping window next closes; *Add
  to shopping list* on a recipe acts on the real list while the window shows the sample; the shopping window's minimize
  mark writes `shop.minimized` under test mode; the tracker's strip has no end mark.

## Upstream items

None.
