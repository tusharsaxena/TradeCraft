# Final summary: Ka0s TradeCraft review, 2026-12-04

*Written as if every change in `02_PROPOSED_CHANGES.md` had landed and every check in
`03_SMOKE_TESTS.md` had passed. Until then it is the target, not a record.*

## Headline

The review found one functional bug. A tracked recipe never announced it was ready when the bags
could make some crafts directly and known sub-recipes the rest, and the Mats tree's footer read
"+0" for the same reason. After the fixes, the tracker, the footer and the shopping list agree on
what can be made and what must be bought. A shopping add clicked in combat lands when the fight ends,
as its chat line says. The mats-bar flyout follows the layering ladder and closes on an outside
click. Two settings rows describe the tooltip as it is drawn.

## Counts

High fixed: 1 (F-001). Medium fixed: 2 (F-002, F-003). Low fixed: 3 (F-004, F-005, F-006). None
deferred. The T4 window strata note under C-4 is an owner ruling, not a finding.

## Changes by theme

### A: one "crafts possible" answer (F-001 / C-1)

- **What changed:** `NS.Craft:Possible` gives the total crafts with sub-crafts. The tracker's ready
  check and the tree footer's "after sub-crafts" read it. The pips are unchanged.
- **Why it mattered:** the ready toast is the tracker's main signal, and it was silent in the most
  common partial-stock case.
- **Files:** `modules/Craftability.lua`, `modules/Tracker.lua`, `modules/TreeModel.lua`, three suites.

### B: unlearned makers (F-002 / C-2)

- **What changed:** the roll-up and the tracker's progress treat an unlearned sub-recipe as a leaf, as
  the shopping list already did.
- **Why it mattered:** the footer advertised vendor mats that its own "+ Shopping list" refused.
- **Files:** `modules/TreeModel.lua`, `tests/test_tree_model.lua`.

### C: say what happens (F-003 / C-3, F-005 / C-5)

- **What changed:** a combat-refused add is queued and replayed on `PLAYER_REGEN_ENABLED` (dropped by
  the stand-down). The tooltip rows are reworded.
- **Files:** `modules/Shopping.lua`, `settings/Pages.lua`, `locales/enUS.lua`, tests.

### D: layering and profile hygiene (F-004 / C-4, F-006 / C-6)

- **What changed:** the flyout is at `LAYERS.STRATA.HUD_POPUP`, with a `GLOBAL_MOUSE_DOWN` dismissal
  held only while open. A profile switch repaints the tracker.
- **Files:** `core/Constants.lua`, `modules/MatsBarBar.lua`, `core/TradeCraft.lua`, tests.

## API / behavior changes

- New internal `NS.Craft:Possible(recipeID)`.
- New `C.LAYERS.STRATA.HUD_POPUP`.
- The shopping add in combat is deferred, not dropped.
- Two locale strings are reworded.
- No new slash verbs, settings rows, SavedVariables keys or migrations. `NS.SCHEMA_VERSION` stays 1.

## Saved-variable / migration notes

None.

## Deprecated-API migrations

None.

## Performance impact

To be filled from the `03_SMOKE_TESTS.md` capture and today's `tests/perf.lua`. Expected: the
`tracker` and `tree` buckets rise by one simulation per tracked recipe per bag generation, and
`haveMatsPass` and `barRefresh200` are unmoved. No estimate is recorded here.

## Test and complexity movement

The review measured 434 passed / 1 skipped / 435 total. The proposed changes add about 11 cases (C-1 3,
C-2 1, C-3 2, C-4 2, C-6 1, plus the disabled-survey extensions). `docs/test-cases.md` and the README
badge move with each commit. Watch-list movement in `RESULTS.md` waits for the M9 automated-test
record and the release regeneration. Today's max CCN is 15, at the threshold, so C-1 and C-4 must not
push a function over it.

## Known follow-ups

- The owner rules whether the Mats tree window and the shopping window are on-demand T4 windows
  (`HIGH`) or persistent ones (`MEDIUM`).
- M10: LibKa0s `master` is at v1.126.0, which the tradecraft branch does not contain. Rebase before
  the tag, and keep DIAG_MINOR above master's.

## Verification evidence

`03_SMOKE_TESTS.md` with its sign-off table filled in, and the commit range of milestones R1-R3 on
`feat/2026-12-04-v0.1.0`.

## Suggested PR description block

```
Review fixes (docs/reviews/2026-12-04):
- F-001: tracker toast and tree footer count sub-crafts when one craft is already possible
- F-002: roll-up/tracker treat an unlearned maker as a leaf, matching the shopping list
- F-003: a shopping add refused in combat lands when combat ends
- F-004: mats-bar flyout at HUD_POPUP strata with a GLOBAL_MOUSE_DOWN dismissal
- F-005: tooltip settings rows describe the block as drawn
- F-006: profile switch repaints the tracker lock mark
```
