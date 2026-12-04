# Final summary: v0.2.0 review fixes (written as if every change landed and every smoke row passed)

## Headline

The v0.2.0 release candidate's principal review found no Critical or High defects. It found one real
functional slip: closing test mode's sample Recipe tree used to turn off the player's docked tree. This
cycle fixes it with two pinning tests. It also makes the item-tooltip hook cheaper when nothing of ours
owns the tooltip, names the last literal frame level, tidies two names, makes both tree windows obey the
lock the same way, and adds offline perf scenarios for the Mats tree and the Auctionator-priced recipe
card. The release record is regenerated at the tip with the vendored library compared, and the two
library seams the addon worked around are fixed upstream and re-vendored.

## Counts

Critical fixed: 0, High fixed: 0, Medium fixed: 2 (F-001, F-002), Low fixed: 8 (F-003 to F-010).
Deferred: none. If R5's upstream releases have not shipped yet, F-009, F-010 and F-005's kit half stay
open as register rows until the next re-vendor.

## Changes by theme

### A. Test mode never moves a stored preference

- **What changed:** a hide of the window that test mode put up writes nothing, so Escape or the close
  mark on the sample no longer clears `tree.open`. A player show during test mode makes the close count
  again.
- **Why it mattered:** players previewing the addon, the first-run skin picker included, could silently
  lose the docked tree.
- **IDs:** F-001 / C-1.
- **Files:** `modules/RecipeTree.lua`, `tests/test_recipe_tree.lua`, `docs/test-cases.md`, `README.md`.

### B. The release record measures what gets tagged

- **What changed:** the release record was regenerated at the tip with `../LibKa0s` present.
  `test_vendor_sync` compared the restored icons and passed.
- **Why it mattered:** the old record was five commits behind and skipped the vendored-payload gate.
- **IDs:** F-002 / C-2.
- **Files:** `docs/automated-tests/` (generated).

### C. Cheaper dormant paths and measured new paths

- **What changed:** the tooltip refill check now exits first while stood down or when nothing of ours
  owns a tooltip. Two perf scenarios were added (`matsTreeBuild`, `treeBuild4Auction`), plus a
  foreign-owner arm on `tooltipRefill`.
- **Why it mattered:** the hook runs on every item tooltip in the game, and two new paths had no number.
- **IDs:** F-003, F-004 / C-3, C-4.
- **Files:** `modules/Tooltip.lua`, `tests/perf.lua`, `docs/performance.md`.

### D. Conventions and names

- **What changed:** `LAYERS.LEVEL.SLOT_TEXT` was added. `TreeCard`'s local alias is now `Card`.
  `RT.Hook` is now `RT.BuildFollower`. The Recipe tree's drag stop honors the lock. The kit follow-up for
  the suite's frame fidelity is named.
- **IDs:** F-005 to F-008 / C-5 to C-8.
- **Files:** `core/Constants.lua`, `modules/MatsBarSlot.lua`, `modules/TreeCard.lua`,
  `modules/TreeChrome.lua`, `modules/RecipeTree.lua`, `tests/tree_env.lua`, `tests/test_recipe_tree.lua`.

### E. Upstream (LibKa0s), then the re-vendor

- **What changed:** `WidgetsHeader` gained `SetTip`, the Tooltip placement record moved to a side table,
  and the kit gained frame fidelity. This addon re-vendored, replaced `dock.__tip`, and retired both
  register rows.
- **IDs:** F-009, F-010, F-005 / T8-T11.
- **Files:** `libs/LibKa0s/` and `tests/_kit/` (copied whole), `CLAUDE.md`, `docs/ARCHITECTURE.md`,
  `modules/RecipeTree.lua`.

## API / behavior changes

- Closing test mode's sample Recipe tree no longer changes whether the docked tree opens with the
  Professions window.
- No slash verb, schema path, SavedVariables key, binding name or message was added, renamed or removed.
- `NS.RecipeTree.Hook` is renamed `NS.RecipeTree.BuildFollower`. This is an internal member, read by the
  file itself and the suites.

## Saved-variable / migration notes

None. `tree.open` keeps its shape and default, and no migration is needed.

## Deprecated-API migrations

None.

## Performance impact

Measured figures only, filled from the R3 run. Two numbers are expected:
- The api/iter delta of `tooltipRefill`'s foreign-owner arm, before and after C-3.
- The new `matsTreeBuild` and `treeBuild4Auction` Off/On figures, as a baseline.

Never compare these across runs or machines.

## Test and complexity movement

- Pass count: 579 → 581 (the two C-1 cases). `docs/test-cases.md` and the README badge moved in the C-1
  commit.
- Scenarios are not counted as cases.
- Expected watch-list movement: none, to be confirmed by the release regeneration.

## Known follow-ups

- `tests/test_matsbar.lua` (1103 lines) is on notice. Its watch-list disposition says to split the slot
  and tooltip cases before 1300.
- `C.SKILL_THRESHOLD_FIELDS` stays empty until `/tc probe` (CARD-1) names the client's fields in game.
- `C.NAV.SHOW_IN_PROFESSIONS` stays on unless NAV-6 sees taint.

## Verification evidence

- `docs/reviews/2026-12-04-v0.2.0/03_SMOKE_TESTS.md`, with its sign-off table filled.
- The v0.2.0 block of `docs/smoke-tests.md`, signed off.
- The commit range from T1 to T11 on `feat/2026-12-04-v0.2.0-feedback`.

## Suggested commit message / PR description

```
v0.2.0 review fixes: test mode leaves tree.open alone, lighter tooltip hook, perf evidence

- fix(tree): closing test mode's sample Recipe tree (Escape or its close mark) no longer
  writes tree.open = false, so the docked tree still opens with the Professions window (F-001)
- perf(tooltip): the item-tooltip refill exits before any client read while stood down or
  when nothing of ours owns the tooltip (F-003)
- test(perf): Mats tree build and the Auctionator-priced recipe card scenarios (F-004)
- refactor: named slot-text frame level (F-006), TreeCard alias and RT.BuildFollower (F-007)
- fix(tree): a locked Recipe tree's drag stop writes no point (F-008)
- release record regenerated at the tip with ../LibKa0s present; vendor sync compared (F-002)
- re-vendor LibKa0s: HeaderButtons SetTip, Tooltip side record, kit frame fidelity (F-009, F-010, F-005)

Tests: 579 -> 581. Review bundle: docs/reviews/2026-12-04-v0.2.0/.
```
