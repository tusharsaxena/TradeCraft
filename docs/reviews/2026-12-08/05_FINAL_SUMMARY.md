# Final summary: principal review, 2026-12-08

*Written assuming every check in `03_SMOKE_TESTS.md` passed and the tasks in `04_EXECUTION_PLAN.md` landed.*

## Headline

This cycle fixed two correctness gaps in the shopping list and one in diagnostics, and cut the recipe list's per-row pricing cost. First, the list now finds every vendor mat a recipe needs, whatever depth the Recipe tree is set to draw. Second, its − button follows the rule the 2026-12-07 sweep set: only the bags remove an entry, and the bank and alts only hide one. Third, `/tc diagnostics` reads without changing anything. On performance, the row profit is computed once per input change instead of on every scroll and bag update, and an offline scenario now measures it with ForeverDB loaded. Three hygiene fixes tidy the scroll-bar drag, the row hooks and the perf brackets. One library suggestion (a skin-token color escape) is recorded for the owner, not filed.

## Counts

`Critical fixed: 0, High fixed: 0, Medium fixed: 2, Low fixed: 5`

Deferred: **F-008** (`[upstream]`, LibKa0s), until the owner rules on the additive Skin member and a LibKa0s tag ships.

## Changes by theme

### A: price a recipe once per input change

- **What changed:** the recipe-list row profit (and its tooltip lines) reads a memo keyed on ForeverDB widening, the zone and the recipe facts. A new offline scenario, `rowsFdb`, repaints 200 rows with ForeverDB loaded.
- **Why it mattered:** each row paint re-ranked every reagent's vendors, with map reads and table allocations, on every scroll and every bag, known-recipe or holdings repaint.
- **Findings / changes:** F-001 / C-1.
- **Files:** `modules/RecipeCard.lua`, `tests/test_recipe_card.lua`, `tests/perf.lua`, `docs/performance.md`, `docs/test-cases.md`, `README.md`.

### B: the shopping list walks the full makeable depth

- **What changed:** `+ Shopping list` builds its walk at `NS.Craft.MAX_DEPTH`. *Sub-recipe depth* now affects only what the Recipe tree draws.
- **Why it mattered:** a lowered display depth silently dropped deeper vendor mats from the list.
- **Findings / changes:** F-002 / C-2.
- **Files:** `modules/TreeModel.lua`, `modules/Shopping.lua`, `tests/test_shopping.lua`, `docs/test-cases.md`, `README.md`.

### C: diagnostics read without acting

- **What changed:** the report reads the stored shopping list's size and the holdings source through side-effect-free accessors.
- **Why it mattered:** the report could reconcile and shrink the stored list and arm a timer, which contradicted its own contract.
- **Findings / changes:** F-004 / C-3.
- **Files:** `modules/Diagnostics.lua`, `modules/Shopping.lua`, `modules/Holdings.lua`, `tests/test_diagnostics.lua`, `docs/test-cases.md`, `README.md`.

### D: one removal rule for the shopping list

- **What changed:** the window's − removes an entry only when the bags cover it. When the bank and alts cover it, the entry hides.
- **Why it mattered:** a − click on a stale bank count could delete an entry still short in the bags.
- **Findings / changes:** F-005 / C-4.
- **Files:** `modules/Shopping.lua`, `docs/known-limitations.md`, `tests/test_shopping.lua`, `docs/test-cases.md`, `README.md`.

### E: hygiene

- **What changed:** the scroll drag repaints only on a changed offset. A recipe-row hook is re-made only when its chain is dead, with a cap. Five perf brackets take pre-built bodies.
- **Why it mattered:** these removed per-frame repaints while a button is held, possible stacked hooks, and per-call allocations under a dormant bracket (performance-§2).
- **Findings / changes:** F-003 / C-5, F-006 / C-6, F-007 / C-7.
- **Files:** `modules/TreeCardList.lua`, `modules/RecipeList.lua`, `modules/ReagentBadges.lua`, `modules/TreeView.lua`, `modules/Tooltip.lua`, `tests/test_tree_view.lua`, `tests/test_recipe_list_tip.lua`, `docs/test-cases.md`, `README.md`.

## API / behavior changes

- `NS.TreeModel:Build(root, qty, opts)` gains an optional `opts.maxDepth`. Existing callers are unchanged.
- New read-only accessors: `NS.Shopping:StoredCount()` and `NS.Holdings:CurrentSource()`.
- Shopping window −: an entry the bank and alts cover now hides instead of being deleted.
- No slash verb, schema row, setting default, SavedVariables key or locale key is renamed or removed. C-2 may add one chat line if the capped note ships.

## Saved-variable / migration notes

None. `db.char.shopping` keeps its shape (`need`, `n`, `bagsN`, `for`). `NS.SCHEMA_VERSION` stays 4.

## Deprecated-API migrations

None. No deprecated call was found in the scoped source.

## Performance impact

To be filled from measured numbers only: today's `rowsOff` against the new `rowsFdb`, before and after C-1 in one `tests/perf.lua` run, and the `rows` bucket figures from C-1's frozen `docs/perf-analysis/` capture. If those runs are not made, leave this section empty rather than estimating.

## Test and complexity movement

- Pass count: 772 → 778 (one case each from C-1, C-2, C-3, C-4, C-5 and C-6). `docs/test-cases.md` and the README badge moved in each case's own commit.
- Complexity: no watch-list entry today (0 functions above CCN 15). `hookRow` and `TM:Build` gain a branch each. The next release regeneration of `docs/automated-tests/RESULTS.md` confirms they stay under 15.

## Known follow-ups

- **F-008:** LibKa0s-Skin-1.0 `Escape` member. This is the owner's call, recorded here per the 2026-12-08 instruction (no issue filed). Re-vendor once released.
- **Auctionator staleness under the C-1 memo:** bounded to one Professions-window visit. Noted in `docs/known-limitations.md`.
- **C-6** stays unverified in-game until a second row-hooking addon is available (smoke C-6).

## Verification evidence

- `03_SMOKE_TESTS.md`, with its sign-off table filled.
- The commit range for T1 to T7 on `feat/2026-12-08-collection-sweep`, and T9 after the LibKa0s tag.

## Suggested commit message / PR description

```
Review 2026-12-08: shopping list depth and removal, row-profit memo, diagnostics purity

- fix: the shopping list walks the full makeable depth, not the Recipe tree's
  display depth (F-002)
- fix: the shopping window's − hides an entry the bank and alts cover; only the
  bags remove (F-005)
- perf: memoize the recipe-list row profit; rowsFdb offline scenario (F-001)
- perf: card list scroll drag repaints only on a changed offset (F-003)
- perf: pre-built perf bracket bodies (F-007)
- fix: /tc diagnostics reads without acting (F-004)
- fix: recipe-row hooks re-hook only on a dead chain, capped (F-006)

Deferred: F-008 (upstream LibKa0s Skin Escape; recorded for owner review, no issue filed).
Bundle: docs/reviews/2026-12-08/
```
