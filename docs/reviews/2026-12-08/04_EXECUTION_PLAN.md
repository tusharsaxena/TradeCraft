# Execution plan: principal review, 2026-12-08

The changes are those in `02_PROPOSED_CHANGES.md`, and the findings those in `01_FINDINGS.md`. Each commit follows the `CLAUDE.md` green gate (`KA0S_KIT_CLIENT=forever lua tests/run.lua` with 0 failed, and `ka0s-bounded luacheck .` at 0/0). Each case added moves `docs/test-cases.md` and the README `Tests` badge in the same commit.

## Milestones

### M1: correctness (done when C-2 and C-4 are committed green)

| Task | Owner role | Implements | Files |
|---|---|---|---|
| T1 | lua-fixer | F-002 / C-2 | `modules/TreeModel.lua`, `modules/Shopping.lua`, `tests/test_shopping.lua`, `docs/test-cases.md`, `README.md` |
| T2 | lua-fixer | F-005 / C-4 | `modules/Shopping.lua`, `tests/test_shopping.lua`, `docs/known-limitations.md`, `docs/test-cases.md`, `README.md` |

### M2: performance (done when C-1, C-5 and C-7 are committed green and the `rowsFdb` scenario prints)

| Task | Owner role | Implements | Files |
|---|---|---|---|
| T3 | perf-engineer | F-001 / C-1 | `modules/RecipeCard.lua`, `tests/test_recipe_card.lua`, `tests/perf.lua`, `docs/performance.md`, `docs/test-cases.md`, `README.md` |
| T4 | perf-engineer | F-003 / C-5 | `modules/TreeCardList.lua`, `tests/test_tree_view.lua`, `docs/test-cases.md`, `README.md` |
| T5 | perf-engineer | F-007 / C-7 | `modules/RecipeList.lua`, `modules/ReagentBadges.lua`, `modules/TreeView.lua`, `modules/Tooltip.lua` |

### M3: diagnostics and hooks (done when C-3 and C-6 are committed green)

| Task | Owner role | Implements | Files |
|---|---|---|---|
| T6 | lua-fixer | F-004 / C-3 | `modules/Diagnostics.lua`, `modules/Shopping.lua`, `modules/Holdings.lua`, `tests/test_diagnostics.lua`, `docs/test-cases.md`, `README.md` |
| T7 | lua-fixer | F-006 / C-6 | `modules/RecipeList.lua`, `tests/test_recipe_list_tip.lua`, `docs/test-cases.md`, `README.md` |

### M4: upstream (cross-repo hand-off; done when the re-vendor commit lands here)

| Task | Owner role | Implements | Repo / files |
|---|---|---|---|
| T8 | library-maintainer | F-008 | LibKa0s: `LibKa0s/Skin.lua` (+ its docs and tests), minor bump, release tag |
| T9 | revendor | F-008 | TradeCraft: whole-folder re-vendor of `libs/LibKa0s/` and `tests/_kit/` (`/dev-copilot:wow-revendor-libka0s`), then `core/SkinSetup.lua` points `NS.SkinEscape` at the member |

T8 is an owner decision. Per the owner's 2026-12-08 instruction, it is recorded here for review, not filed as an issue. T9 waits on T8's tag.

## Critical-path and concurrency map

- `modules/Shopping.lua` is touched by T1, T2 and T6, so they **must serialize** (T1 → T2 → T6).
- `modules/RecipeList.lua` is touched by T5 and T7, so they **must serialize** (T5 → T7).
- `docs/test-cases.md` and `README.md` are touched by every task that adds a case (T1, T2, T3, T4, T6, T7). Each regenerates the inventory from `--list` at its own commit, so these **serialize at commit time** even when the code work runs in parallel.
- **Parallelizable** code work: T1 (TreeModel and Shopping) ‖ T3 (RecipeCard and perf) ‖ T4 (TreeCardList). Their source files are disjoint.
- T9 depends on T8 and is otherwise disjoint from M1 to M3, apart from `core/SkinSetup.lua`, which no other task touches.

## Checkpoints

1. **After M1:** run C-2 and C-4 in game (`03_SMOKE_TESTS.md`) before moving on. These are behavior changes to stored data (`db.char.shopping`).
2. **After T3:** read `tests/perf.lua`'s `rowsFdb` against `rowsOff` in the same run before committing the memo. Keep the numbers for `05_FINAL_SUMMARY.md`.
3. **Before T9:** confirm the LibKa0s tag exists and the vendor-sync case (`tests/test_vendor_sync.lua`) is green against it.

## Incremental commits

| Commit | Message |
|---|---|
| T1 | `fix: the shopping list walks the full makeable depth, not the Recipe tree's display depth (F-002)` |
| T2 | `fix: the shopping window's − hides an entry the bank and alts cover; only the bags remove (F-005)` |
| T3 | `perf: memoize the recipe-list row profit; rowsFdb offline scenario (F-001)` |
| T4 | `perf: the card list scroll drag repaints only on a changed offset (F-003)` |
| T5 | `perf: pre-built perf bracket bodies, no closure per call (F-007)` |
| T6 | `fix: /tc diagnostics reads the shopping list and the holdings source without acting (F-004)` |
| T7 | `fix: recipe-row hooks re-hook only on a dead chain, capped (F-006)` |
| T9 | `chore: re-vendor LibKa0s vX.Y.Z (Skin Escape); NS.SkinEscape onto it (F-008)` |
