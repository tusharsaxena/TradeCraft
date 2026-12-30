# Test and sim mode re-look, 2026-12-30: the fix list

IDs are this bundle's. Every row applies to **Forever**, the only client.

## P1: wrong or unsafe

None.

## P2: player-visible gaps

| ID | Gap | Cells | Kind | Files | Characterization test (red without the fix) | Smoke |
|---|---|---|---|---|---|---|
| TS-1 | **The sample says two things about one recipe.** Bronze Tube's card reads `Not learned` and names who teaches it (TB-02), while the Used in tab under Bronze Bar and Weak Flux lists Bronze Tube as `Known`, with `0` under Can (`modules/TestMode.lua`, `LISTS`). Fix: both rows become not learned, with no count, as `NS.ReagentCard.UsedIn` hands them for a live unlearned recipe. | N12 | data | `modules/TestMode.lua` | `test mode: Used in calls the sample recipe not learned, as its card does`: both rows' cells read `Not learned` and `-` (red: `Known`) | **TEST-12**, new |

## P3: depth

| ID | Gap | Kind | Files |
|---|---|---|---|
| TS-2 | The docs for TS-1. | doc | `docs/data-flow.md`, `docs/testing.md`, `docs/smoke-tests.md`, `docs/test-cases.md`, the README's Tests badge, `docs/ARCHITECTURE.md`'s list of frozen stores |

## Left for later

| ID | Gap | Why |
|---|---|---|
| TS-3 (`SIM:2026-12-14:TS-6`) | A vendor's price is plain text (`2c`) in an item tooltip (`modules/Tooltip.lua:109`, `:172`), in a Recipe tree row's tooltip and footer and in the shopping list, and coin icons on the reagent badges, the cards and the recipe list. The samples match their renderers. Carried from 2026-12-14 (TS-6), 2026-12-16 (TS-8) and 2026-12-26 (TS-4). | It changes what the addon draws, so the owner rules. If accepted, `Format.Money` gives way to `Format.Coins` in those renderers and in the three sample lines of `modules/TestMode.lua`. |

## Settled, no longer carried

| Gap | Decision |
|---|---|
| The sample card's invented thresholds (2026-12-09 TS-14, carried since) | Not taken, for good. The game's own thresholds for Bronze Tube turn orange and yellow at the same skill (105), so a sample that used them would lose the orange band from the skill bar. The invented 105, 125, 145, 165 show all four bands, start at the real 105 and are labeled invented in the code. |
| The older empty states and the tree's rarer notes (2026-12-09 to 2026-12-26) | Stay with their suite cases and smoke rows, by the same bundles' choice of no state word. |

## Not proposed, with the reason

| Cells | Why |
|---|---|
| N9, N10, N11 | A second sample recipe or a `/tc test` state word would show the same one-row section with other words, or without it. Nothing there can be placed, sized or colored apart. The suites pin each, and the owner signed off CARD-24 to CARD-26 on 2026-12-30. |
| N5, N6 | Test mode exists to show the full bar and the account mode; a disabled side or an empty bar is what the player already has without it. |
| N13, N15 | An event and a data rule; there is no simulator (`docs/scope.md`). |

## Trade-offs weighed

- **Which side of the contradiction moves.** Making the card a learned one again would hide Taught by, which has no
  other place in test mode. The two Used in rows move instead; `Known` still shows on the other reagents' rows (Smelt
  Copper, Smelt Tin, Smelt Bronze).
- **Test churn.** None: no existing case pinned those two rows' status.

## Side findings (reported, left alone)

- `docs/testing.md`'s `test_reagent_badges` row still says a rare drop reads `<0.1%`; since TC-144 it reads as a
  number such as `0.03%`. A docs sync's to fix.
- `docs/ARCHITECTURE.md`'s surface classification does not say how the mats bar is classed now that it can carry a title
  strip. It behaves as the tracker does (a HUD display, its test strip on its top edge), and today's audit raised
  nothing.
- Carried from 2026-12-26: *Add to shopping list* on a recipe acts on the real list while the shopping window shows the
  sample; the shopping window's minimize mark writes `shop.minimized` under test mode; the tracker's strip has no end mark.

## Upstream items

None.
