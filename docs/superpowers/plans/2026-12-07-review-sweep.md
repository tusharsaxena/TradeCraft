# Review sweep — 2026-12-07

Branch: `review/2026-12-07-sweep` (pushed to origin at milestones; merge only on owner go-ahead).

Resume rule: find the first unchecked box below and continue from it. Every checked box has a commit.

## Status ledger

- [x] M0 — Branch + this plan
- [x] M1 — Standards audit -> `docs/audits/2026-12-07/`
- [x] M2 — WoW review -> `docs/reviews/2026-12-07/`
- [x] M3 — Collated findings (`docs/reviews/2026-12-07/COLLATED.md`) + owner Q&A recorded
- [x] M4 — Fixes implemented (one commit per fix group, gate green each time)
- [x] M5 — Adversarial verification of fixes, docs synced
- [x] M6 — Push, owner go-ahead, merge, cleanup (branch, stashes, worktrees)

## Green gate (every commit)

- `KA0S_KIT_CLIENT=forever lua tests/run.lua` -> 0 failed
- `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` -> 0/0

## Decisions log

- 2026-12-07 owner: standards gaps -> conform by default; ask only when it changes what players notice or clashes with a deliberate design.
- 2026-12-07 owner: re-vendor LibKa0s in this sweep if a newer tag exists (via /dev-copilot:wow-revendor-libka0s).
- 2026-12-07 owner: in-game-only behaviour fixes -> fix + add docs/smoke-tests.md rows; owner signs off in-game before merge.
- 2026-12-07 owner: merge with --no-ff merge commit.
- LibKa0s v1.127.0 is the newest tag: re-vendor is a no-op.
- C01 owner: bags remove an entry; bank/alt holdings only hide it (option a), plus the cache-key fix.
- C06 owner: add the settings gear to the shopping window (conform).
- C14 owner: fix the spec to match the code; file a LibKa0s issue for function tooltips.
- C17 refuted (stale local standards clone); no change.
- 2026-12-07 owner: SHOP-15 and SHOP-16 pass on WoW Forever; merge approved.
- G4 band dispositions (layout-§1, automated-tests-§4), re-measured after the refactor: `tests/test_shopping.lua` (1162) split into `test_shopping.lua` 547 + `test_shopping_window.lua` 543 over `tests/shopping_env.lua`; `tests/test_recipe_list.lua` (1160) split into `test_recipe_list.lua` 637 + `test_recipe_list_tip.lua` 388 over `tests/recipelist_env.lua`; `core/Compat.lua` (1002) split per compat's *When to split* into the root (937) + `core/CompatMerchant.lua` (79). Left in the band: `modules/RecipeList.lua` 1024. G8 writes its RESULTS.md Disposition cell: *peel next: the row tooltip (THE ROW'S TOOLTIP: tipTarget to rowLeave, its bar, width and holdings helpers) into its own module; 1024 after the C05 rowEnter extraction (review 2026-12-07)*.

## M4 fix groups (commit each, gate green)

- [x] G1 Holdings stand-down + lazy hook + unreadable holder + RecipeTree timer (C02, C04, C10, C11)
- [x] G2 Shopping: bags remove, holdings hide; cache key (C01)
- [x] G3 SkinEscape + separator key (C12, C13)
- [x] G4 Complexity refactors + band dispositions (C05)
- [x] G5 Shopping window settings gear + smoke rows (C06)
- [x] G6 Docs: message-bus.md, hub strata, .pkgmeta, spec tooltip, scope (C07, C08, C09, C14, C16)
- [x] G7 Flyout SafeRegisterEvent (C18)
- [x] G8 Four-suite automated-test record (C05 tail)
- [x] Review panel (correctness, standards, tests-and-docs): 12 issues, all fixed (incl. C15 perf scenarios, missed in grouping); gate 772/0/1
