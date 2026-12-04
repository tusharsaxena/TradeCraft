# Execution plan: Ka0s TradeCraft review, 2026-12-04

On `feat/2026-12-04-v0.1.0`. Every commit passes the gate (`KA0S_KIT_CLIENT=forever lua tests/run.lua`
0 failed, `ka0s-bounded luacheck .` 0/0, `ka0s-bounded lizard -C 15 -w core modules settings defaults
locales` clean). Every commit that moves the pass count regenerates `docs/test-cases.md` with `--list`
and moves the README `[tests]` badge in the same commit. Files stay CRLF (`.gitattributes`; the eol
suite checks it). There are no upstream milestones: nothing lands in `libs/` or `tests/_kit/`.

## Milestone R1: correctness (F-001, F-002), done when both throwaway repros are permanent green cases

| Task | Role | Findings / changes | Files |
|---|---|---|---|
| R1.1 | lua-fixer + test-author | F-001 / C-1 | `modules/Craftability.lua`, `modules/Tracker.lua`, `modules/TreeModel.lua` (`crafts`), `tests/test_craftability.lua`, `tests/test_tracker.lua`, `tests/test_tree_view.lua` |
| R1.2 | lua-fixer + test-author | F-002 / C-2 | `modules/TreeModel.lua` (`walk`, `leafWalk`), `tests/test_tree_model.lua` |

R1.1 and R1.2 both touch `modules/TreeModel.lua`, so they **serialize** (R1.1 first). Write each test
first and see it red: the review's scratch repros are the shapes to copy.

**Checkpoint after R1:** the full suite passes, and `tests/perf.lua` shows `haveMatsPass` and
`barRefresh200` unmoved within the run.

## Milestone R2: UX and lifecycle (F-003, F-006), done when the deferral and the lock repaint are pinned

| Task | Role | Findings / changes | Files |
|---|---|---|---|
| R2.1 | lua-fixer + test-author | F-003 / C-3 | `modules/Shopping.lua`, `tests/test_shopping.lua`, `tests/test_disabled.lua` (registration survey still empty) |
| R2.2 | lua-fixer | F-006 / C-6 | `core/TradeCraft.lua`, `tests/test_tracker.lua` |

R2.2 touches `tests/test_tracker.lua` after R1.1, so it runs after R1. R2.1 is **parallelizable**
with R2.2.

## Milestone R3: layering and wording (F-004, F-005), done when the flyout is T3 with a dismissal and the rows read true

| Task | Role | Findings / changes | Files |
|---|---|---|---|
| R3.1 | ux-cleanup | F-004 / C-4 | `core/Constants.lua`, `modules/MatsBarBar.lua`, `tests/test_matsbar.lua`, `tests/test_disabled.lua` |
| R3.2 | ux-cleanup | F-005 / C-5 | `settings/Pages.lua`, `locales/enUS.lua` |

R3.1 touches `tests/test_disabled.lua`, so it serializes after R2.1. R3.2 is **parallelizable**.

**Checkpoint after R3:** the owner rules on the T4 window strata note in C-4. Then hand
`03_SMOKE_TESTS.md` over with M9's in-game smoke list.

## Commit strategy (one per task)

- `fix(craft): the tracker and the tree footer count sub-crafts when one craft is already possible` (R1.1)
- `fix(tree): an unlearned maker's mats are not to buy, as the shopping list says` (R1.2)
- `fix(shopping): an add refused in combat lands when the fight ends` (R2.1)
- `fix(tracker): a profile switch repaints the lock mark` (R2.2)
- `fix(bar): the flyout is a HUD popup with an outside-click dismissal` (R3.1)
- `docs(settings): the tooltip rows describe the block as drawn` (R3.2)

Each message ends with the session's two attribution lines. Then a ledger commit in
`docs/superpowers/plans/2026-12-04-tradecraft.md` records "M9 review fixes" with the new pass count.
