# Test and sim mode re-look, 2026-12-14: Phase 2b plan

Phase 2b of `/dev-copilot:wow-test-sim-mode-data`, executing [03_FIX_LIST.md](03_FIX_LIST.md). Files 01 to 03
are frozen from this approval on; only the ledger below moves.

## Approval

**Decision: approved as 03_FIX_LIST.md records it.** The owner's instruction for this run (2026-12-14):
"add test mode/sim mode data for all the new features you added". Under it every P1 row and every P2
or P3 row on a 2026-12-13 batch feature is approved; rows on older features wait for the owner.

## Approved rows

TS-1 (P1); TS-2 (P2); TS-3, TS-4, TS-5 (P3).

## Claude's calls

- **The mode word is `TEST`** (one new locale key, `L["TEST"]`), shared by TS-1's folded title and
  TS-2's badge tag, and it leads: `TEST · <text>` through `L["%s · %s"]`.
- **TS-1: the chrome keeps the plain title itself.** `TC.Build` remembers `spec.title`, and
  `Chrome:SetTitle` updates it, so the title can be re-laid with or without the word at every fold,
  expand and `ShowStrip`. A HUD (`TC.BuildHud`, the tracker) never takes the word: its own strip
  stays on its edge folded (TS-3).
- **TS-2: no state word, no scenario.** There is no simulator (`docs/scope.md:45`); the badge sample
  shows whenever the Professions window is open in test mode.
- **Commits.** This plan lands with TS-1, then TS-2, TS-3 with TS-4 (suite-only cases), then TS-5 (docs).
  Every commit updates this ledger.

## Rows left for later

| ID | Why |
|---|---|
| TS-6 | Deferred in 03_FIX_LIST.md: an older feature (the tree and tooltip vendor price as plain text). |
| TS-7 | Deferred carry-over from 2026-12-09's TS-14. |

## Ledger

| ID | Fix | Status | Commit |
|---|---|---|---|
| TS-1 | A folded window in test mode reads `TEST` in its title | done: both cases were red before the fix (the folded titles read plain); TEST-6 added | 182dcaf |
| TS-2 | The reagent badges' sample prices and `TEST` tag | done: the case was red before the fix (`NS.TestMode.BadgePrice` missing; the badges drew live, untagged); `TEST_MODE_CHANGED` added to the badges' bus target and message-bus.md; TEST-7 added | 4a78956 |
| TS-3 | Case: a folded tracker keeps its HUD strip and a plain title | done: pins existing behavior, green on first run; seen red under its `red under:` mutation (the strip hidden while folded); TEST-6 gains the tracker line | be98a64 |
| TS-4 | Case: the name recheck leaves the hovered row alone | done: pins existing behavior, green on first run; seen red with the `row ~= hovered` guard removed (the hovered row repainted green); no smoke row (ROWS-19 covers it) | be98a64 |
| TS-5 | Docs | done: README's test mode paragraph (the badges' sample prices, the folded windows' `TEST` title), `docs/data-flow.md`'s test mode paragraph, `docs/testing.md`'s rows (a new `test_minimize` row; `test_reagent_badges`, `test_recipe_list`), `docs/test-sim/2026-12-14/` named in `docs/ARCHITECTURE.md`'s frozen-store list; the smoke index (TEST-1..7) and `docs/test-cases.md` with the badge moved with each fix commit | this commit |
