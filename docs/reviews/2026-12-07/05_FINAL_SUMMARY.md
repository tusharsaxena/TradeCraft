# Final summary: 2026-12-07 review fixes

This summary is written as if every change landed and every smoke row passed.

## Headline

The main fix stops the shopping list from deleting entries the player still needs. That used to happen after a bank withdraw or when *Count the bank and alts* was turned back on. Now only items that are actually in the bags take an entry off.

The bank and alt counts also stand down with the addon, and they pick up a data addon that becomes ready late. The commit gate is green again. Two tooltip functions that had grown past the complexity threshold are split. The three color-escape builders become one. The bank-and-alts setting names its source, and a perf scenario now measures the recipe-list paint with a data addon installed.

## Counts

Critical fixed: 0, High fixed: 1 (F-001), Medium fixed: 4 (F-002 to F-005), Low fixed: 7 (F-006 to F-012).

Upstream: F-013 is handed to WowAddonStandards and lands there, not here.

Deferred: none. C-10 may land as a spec note instead of a dynamic tooltip, if the row maker takes no function desc.

## Changes by theme

### A. Shopping entries leave only when the bags cover them

- **What changed:** an entry the bank or an alt covers now stays stored and hidden until the bags hold the need. The bank and alt answers never outlive a bag generation. An unreadable "who am I" from a data addon counts nothing elsewhere.
- **Why it mattered:** the list is player data, and it was being deleted by a timing gap between two data sources.
- **IDs:** F-001 and F-007, implemented as C-1.
- **Files:**
  - `modules/Shopping.lua`
  - `modules/Holdings.lua`
  - `tests/test_shopping.lua`
  - `tests/test_holdings.lua`
  - `docs/test-cases.md`
  - `README.md`

### B. Holdings stands down and catches late sources

- **What changed:** at stand-down, the Loot History and Syndicator callbacks are unregistered. A source that becomes ready late is hooked on its first read. Opening a profession while TradeCraft is disabled no longer arms a timer.
- **Why it mattered:** slash-commands-§7 (a disabled addon is not running). Without the late hook, counts went stale for Syndicator users.
- **IDs:** F-003, F-004 and F-006, implemented as C-3, C-4 and C-6.
- **Files:**
  - `modules/Holdings.lua`
  - `modules/RecipeTree.lua`
  - `tests/test_disabled.lua`
  - `tests/test_holdings.lua`
  - `docs/test-cases.md`
  - `README.md`

### C. Smaller tooltip code, one color escape

- **What changed:** `rowEnter` and `TR.CountText` were split into named helpers. `NS.SkinEscape` replaced three local builders. The separator now uses a real locale key.
- **IDs:** F-005, F-008 and F-009, implemented as C-5, C-8 and C-9.
- **Files:**
  - `core/SkinSetup.lua`
  - `modules/RecipeList.lua`
  - `modules/TreeCard.lua`
  - `modules/TreeRows.lua`
  - `locales/enUS.lua`

### D. Docs, UX text and measurement

- **What changed:** the hub links the sweep plan, and the gate is green. The setting names its source. A `rowsHoldings` perf scenario was added. The scope doc no longer calls bank and alt counts out of scope.
- **IDs:** F-002, F-010, F-011 and F-012, implemented as C-2, C-10, C-11 and C-12.
- **Files:**
  - `docs/ARCHITECTURE.md`
  - `docs/superpowers/plans/2026-12-07-review-sweep.md`
  - `settings/Pages.lua`
  - `tests/perf.lua`
  - `docs/performance.md`
  - `docs/scope.md`

## API and behavior changes

- Shopping entries covered only by the bank or alts stay stored and hidden instead of being deleted.
- The *Count the bank and alts* tooltip text changes.
- There are no new slash verbs, settings or events.

## Saved variables and migration

- `db.char.shopping[i].bagsN` is a new optional field, read as `need` when it is absent.
- There is no schema step, and `NS.SCHEMA_VERSION` stays at 4.

## Deprecated-API migrations

None.

## Performance impact

The new `rowsHoldingsOff/On` scenario will have its figures recorded in the next automated-test bundle. No number is claimed here.

## Test and complexity movement

- Run cases go from 754 to **760** (+6, with 1 skipped).
- `docs/test-cases.md` and the README badge moved in each commit that added cases.
- The next release's complexity run is expected to clear `rowEnter` (CCN 24) and `TR.CountText` (CCN 21) from the watch list.

## Known follow-ups

- **F-013:** the WowAddonStandards roster row lands upstream.
- **Optional:** an additive LibKa0s `Skin` escape member, so collection addons stop hand-building `|cff` escapes.

## Verification evidence

- `docs/reviews/2026-12-07/03_SMOKE_TESTS.md`, with its sign-off table filled.
- The commit range on branch `review/2026-12-07-sweep`.

## Suggested PR description

```
Review sweep 2026-12-07: shopping-list data loss, Holdings stand-down, tooltip refactors

- fix(shop): only the bags take a shopping entry off; holdings answers never outlive a bag
  generation; an unknown "me" counts nothing elsewhere (F-001, F-007)
- fix(holdings): hook a late data addon on first read; unregister its callbacks on the
  stand-down; no follower timer while stood down (F-003, F-004, F-006)
- refactor: one skin color escape; rowEnter and TR.CountText under CCN 15; a real separator
  key (F-005, F-008, F-009)
- docs/ux/perf: hub links the sweep plan (gate green), the setting names its source, a
  Holdings row-paint scenario, scope doc updated (F-002, F-010, F-011, F-012)

Tests: 754 -> 760 (docs/test-cases.md and badge moved with each change). luacheck 0/0.
Upstream: F-013 (TradeCraft row in WowAddonStandards ADDONS.md).
```
