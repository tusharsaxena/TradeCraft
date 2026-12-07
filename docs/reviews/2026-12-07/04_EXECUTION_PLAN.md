# Execution plan: 2026-12-07 review fixes

Every commit must pass the gate first: `KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed) and `ka0s-bounded luacheck .` (0/0). Every commit that adds a case regenerates `docs/test-cases.md` with `--list` and moves the README badge in the same commit.

## M1: Green gate (done when the suite shows 0 failed at the tip)

| Task | Role | Implements | Files |
|---|---|---|---|
| T1 | docs-sync | F-002 / C-2 | `docs/ARCHITECTURE.md`, `docs/superpowers/plans/2026-12-07-review-sweep.md` (CRLF on disk) |

**Checkpoint 1:** the gate is green before any code change.

## M2: Shopping and Holdings correctness (done when the C-1 and C-4 cases pass and the scratch repro is green)

| Task | Role | Implements | Files |
|---|---|---|---|
| T2 | lua-fixer | F-001, F-007 / C-1 | `modules/Shopping.lua`, `modules/Holdings.lua`, `tests/test_shopping.lua`, `tests/test_holdings.lua`, `docs/test-cases.md`, `README.md` |
| T3 | lua-fixer | F-004 / C-4 | `modules/Holdings.lua`, `tests/test_holdings.lua`, `docs/test-cases.md`, `README.md` |

## M3: Stand-down (done when the C-3 and C-6 cases pass)

| Task | Role | Implements | Files |
|---|---|---|---|
| T4 | lua-fixer | F-003 / C-3 | `modules/Holdings.lua`, `tests/test_disabled.lua` or `tests/test_holdings.lua`, `docs/test-cases.md`, `README.md` |
| T5 | lua-fixer | F-006 / C-6 | `modules/RecipeTree.lua`, `tests/test_disabled.lua`, `docs/test-cases.md`, `README.md` |

**Checkpoint 2:** a human runs smoke rows C-1, C-3 and C-4 in client before the refactors start.

## M4: Maintainability (done when the gate is green with no count change)

| Task | Role | Implements | Files |
|---|---|---|---|
| T6 | lua-refactorer | F-008 / C-8 | `core/SkinSetup.lua`, `modules/RecipeList.lua`, `modules/TreeCard.lua`, `modules/TreeRows.lua` |
| T7 | lua-refactorer | F-005 / C-5 | `modules/RecipeList.lua`, `modules/TreeRows.lua` |
| T8 | locale | F-009 / C-9 | `locales/enUS.lua`, `modules/RecipeList.lua` |

## M5: UX, perf and docs (done when the gate is green and the perf runner shows the new scenario)

| Task | Role | Implements | Files |
|---|---|---|---|
| T9 | ux-cleanup | F-010 / C-10 | `settings/Pages.lua`, `locales/enUS.lua` (or the spec, if the row maker takes no function desc) |
| T10 | perf-author | F-011 / C-11 | `tests/perf.lua`, `docs/performance.md` |
| T11 | docs-sync | F-012 / C-12 | `docs/scope.md` |

## M6: Upstream handoff (done when the WowAddonStandards release lists TradeCraft)

| Task | Role | Implements | Repo |
|---|---|---|---|
| T12 | standards-maintainer | F-013 | WowAddonStandards `standards/ADDONS.md`. Cross-repo. **No TradeCraft file changes.** |

The exit criterion is a WowAddonStandards release that has the row, followed by a re-run of the cross-addon pass from the collection root. There is no re-vendor commit, because nothing under `libs/` changes.

## Concurrency map

- T2 → T3 → T4 run **in series**: all three edit `modules/Holdings.lua`, and T2, T3, T4 and T5 all move `docs/test-cases.md` and `README.md`.
- T5 runs after T4, because both touch `tests/test_disabled.lua` and the inventory.
- T6 → T7 → T8 run **in series**: all three edit `modules/RecipeList.lua`, and T6 and T7 both edit `modules/TreeRows.lua`.
- T9 also edits `locales/enUS.lua`, so it runs after T8.
- T10 and T11 have file sets disjoint from M4, so they **can run in parallel** with M4.
- T12 is in another repo and can run in parallel with everything.
- T1 goes first.

## Commit strategy (one commit per task)

1. `docs: link the review-sweep plan in the hub (F-002)`
2. `fix(shop): only the bags take a shopping entry off; holdings answers never outlive a bag generation (F-001, F-007)`
3. `fix(holdings): hook a data addon on first read, bump on a source change (F-004)`
4. `fix(holdings): unregister the data addons' callbacks on the stand-down (F-003)`
5. `fix(tree): no timer from the follower while stood down (F-006)`
6. `refactor: one skin color escape (F-008)`
7. `refactor(list,tree): split the row tooltip and the Have chip under CCN 15 (F-005)`
8. `fix(locale): a real separator key for the elsewhere prefix (F-009)`
9. `feat(settings): the bank and alts setting names its source (F-010)`
10. `test(perf): the Holdings-active row paint scenario (F-011)`
11. `docs(scope): bank and alt counts are in scope now (F-012)`

Each message ends with the session's attribution lines.
