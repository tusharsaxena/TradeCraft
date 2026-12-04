# Execution plan: v0.2.0 review fixes, 2026-12-04

The finding and change IDs refer to `01_FINDINGS.md` and `02_PROPOSED_CHANGES.md`. Work on the branch
`feat/2026-12-04-v0.2.0-feedback`. No merge or tag happens without the owner's go-ahead (plan ruling 5).
Gate every commit on `KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed) and
`ka0s-bounded luacheck .` (0/0).

## Milestones

### R1: Pre-merge fix (F-001)

**Done when:** C-1 has landed with its two cases, `docs/test-cases.md` and the README badge read 581,
and the gate is green.

| Task | Role | Implements | Files |
|---|---|---|---|
| T1 | test-author, then lua-fixer | F-001 / C-1 (test first: the new case goes red against today's code) | `modules/RecipeTree.lua`, `tests/test_recipe_tree.lua`, `docs/test-cases.md`, `README.md` (badge) |

**Checkpoint A:** the owner runs C-1's smoke steps and the v0.2.0 smoke block. This is the
pre-existing merge prerequisite (`docs/smoke-tests.md:624`).

### R2: Low-risk cleanups (F-003, F-006, F-007, F-008)

These are optional before the merge and fine right after it.

**Done when:** C-3, C-6, C-7 and C-8 have landed, the gate is green, and the count is unchanged (581).

| Task | Role | Implements | Files |
|---|---|---|---|
| T2 | lua-perf | F-003 / C-3 | `modules/Tooltip.lua` |
| T3 | ux-cleanup | F-006 / C-6 | `core/Constants.lua`, `modules/MatsBarSlot.lua` |
| T4 | lua-refactorer | F-007 / C-7 | `modules/TreeCard.lua`, `modules/RecipeTree.lua`, `modules/TreeChrome.lua` (header line), `tests/test_recipe_tree.lua` (and any suite calling `RecipeTree.Hook`) |
| T5 | lua-fixer | F-008 / C-8 | `modules/RecipeTree.lua`, `tests/test_recipe_tree.lua` |

### R3: Perf evidence (F-004)

**Done when:** the two scenarios run Off and On, and `docs/performance.md` lists them.

| Task | Role | Implements | Files |
|---|---|---|---|
| T6 | perf-author | F-004 / C-4, plus C-3's foreign-owner arm | `tests/perf.lua`, `docs/performance.md` |

### R4: Release record at the tip (F-002)

This runs at the owner's merge go-ahead.

**Done when:** a new `docs/automated-tests/<run>/` measures the tip with `../LibKa0s` at v1.127.0
present, and `test_vendor_sync` passes rather than skips.

| Task | Role | Implements | Files |
|---|---|---|---|
| T7 | release (`/dev-copilot:bump-version` or its release-record run) | F-002 / C-2 | `docs/automated-tests/` (generated only) |

### R5: Upstream handoff (F-009, F-010, F-005's kit half)

This is a cross-repo handoff. **Done when:** LibKa0s ships the additive members and a kit revision,
and this addon's **re-vendor commit** lands. That re-vendor commit replaces `dock.__tip`, retires the
two register rows and trims `tests/tree_env.lua`.

| Task | Role | Implements | Repo / files |
|---|---|---|---|
| T8 | library-author (LibKa0s) | F-009: `WidgetsHeader` `SetTip`, minor +1 | LibKa0s `LibKa0s/WidgetsHeader.lua` |
| T9 | library-author (LibKa0s) | F-010: the Tooltip side-table record, minor +1 | LibKa0s `LibKa0s/Tooltip.lua` |
| T10 | kit-author (LibKa0s) | F-005: frame fidelity in the kit mock, revision +1 | LibKa0s `testkit/` |
| T11 | revendor (this addon) | the whole-folder re-vendor, then the consumer edits | `libs/LibKa0s/`, `tests/_kit/` (copied, never hand-edited), `CLAUDE.md` provenance, `modules/RecipeTree.lua:184`, `docs/ARCHITECTURE.md` register, `tests/tree_env.lua` (C-5) |

## Concurrency map

- **T1, T4, T5** all touch `modules/RecipeTree.lua` and `tests/test_recipe_tree.lua`, so they **must
  serialize** in the order T1 → T5 → T4. T4 renames last, so the other diffs stay readable.
- **T2** (`Tooltip.lua`) and **T3** (`Constants.lua`, `MatsBarSlot.lua`) touch disjoint files from each
  other and from T1/T4/T5, so they are **parallelizable**.
- **T6** (`tests/perf.lua`, `docs/performance.md`) is **parallelizable** with everything except that its
  C-3 arm expects T2 to have landed. Run T6 after T2.
- **T7** runs after every task meant for the release has landed, and last before the tag.
- **T8, T9 and T10** live in another repo and run in parallel with each other. **T11** waits for all
  three. It must not overlap with T1-T5 on `RecipeTree.lua`, so land it after R2.

## Checkpoints

- **A (after R1):** the owner's in-client smoke run, as above. This is the merge gate.
- **B (before R4):** confirm `../LibKa0s` is checked out at the provenance tag (`v1.127.0`) so the
  vendor-sync cases compare.
- **C (after T11):** re-run the headless gate and the dock-mark smoke row.

## Commit strategy (one commit per task)

- T1: `fix(tree): test mode's sample window never moves tree.open (F-001)`
- T2: `perf(tooltip): the refill check exits before any client read when nothing of ours owns it (F-003)`
- T3: `refactor(bar): the slot text overlay level is a named LAYERS member (F-006)`
- T4: `refactor(names): TreeCard's alias and RT.BuildFollower (F-007)`
- T5: `fix(tree): a locked Recipe tree's drag stop writes no point (F-008)`
- T6: `test(perf): Mats tree build and the card with Auctionator (F-004)`
- T7: generated by the release run
- T11: `chore(libs): re-vendor LibKa0s vX.Y.Z (HeaderButtons SetTip, Tooltip side record, kit frame fidelity)`

Every commit ends with the session's attribution lines.
