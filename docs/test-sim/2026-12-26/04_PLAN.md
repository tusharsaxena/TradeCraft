# Test and sim mode re-look, 2026-12-26: Phase 2 plan and ledger

Approved fix rows, per the run lead's recorded go-ahead under the owner's "use your best judgement for this, dont wait
for my approval" (Ka0sAddonsCommonTasks `docs/2026-12-26-RELEASE/TEST_SIM_RULINGS.md`). Files 01 to 03 are frozen;
only the ledger below moves. Branch: `feat/2026-12-26-release` (the release run's branch takes precedence over
`feat/<date>-test-sim`). Commits start `TS3-<n>: `.

## Rulings

| ID | Ruling | Notes |
|---|---|---|
| TS-1 | Taken | D1: expose the live weigh as `NS.MatsBar.Weigh` and keep `BarModel`'s own loop. |
| TS-2 | Taken | D2: sample skill 120, confirmed against Bronze Tube's thresholds in the vendored `libs/LibKa0s/RecipesForever.lua` (`r(3938, 202, 1, 105, 155, ...)`: yellow 105, gray 155, green 130 by the midpoint), so Yellow and a 70% skill-up. |
| TS-3 | Taken | The docs for TS-1 and TS-2. |
| TS-4 | Deferred | Carried over (D3): an older renderer, unchanged by this release. |
| TS-5 | Deferred | Carried over (D3): the 2026-12-09 reason stands. |

## Claude's calls

- TS-1's sample splits: each item's `n` stays its bags count and a new `at` table holds the other locations
  (Peacebloom `{ bank = 6 }`, Earthroot `{ bank = 12 }`, Briarthorn `{ mail = 5 }`, Wild Steelbloom `{ bank = 6 }`,
  Kingsblood `{ altBags = 3 }`, Copper Ore `{ altBank = 12 }`, Bronze Bar `{ bank = 8 }`, Linen `{ altBank = 142 }`).
  Every total and rank under the default list equals the old constants, so TEST-9's expectations stand and no MA-06
  case moved. Only Kingsblood sits in an alt's bags in Herb, so unticking *Alts' bags* drops Herb by exactly 3.
- A sample mat held only in unticked locations is dropped, as the live model drops it; the items sort with
  `NS.MatsBar.SortItems(items, "count")` (the live rank comparator), which leaves the default order unchanged.
- TS-2: `TT.Model` reads `payload.skill` only when `payload.test` is set and the skill is a number; a live card
  always reads `Compat.ProfessionSkill`.

## Ledger

| ID | Status | Commit |
|---|---|---|
| TS-1 | Done | TS3-1 + TS3-2 + TS3-3 (this run's commit) |
| TS-2 | Done | TS3-1 + TS3-2 + TS3-3 (this run's commit) |
| TS-3 | Done | TS3-1 + TS3-2 + TS3-3 (this run's commit) |

## Smoke rows

- New: **TEST-10** (Result blank).
- Changed: **TRACK-11** gained the preview card's sample-skill clause; its Result was cleared (the expectation
  changed). Both are on the *Pending sign-off* table.
