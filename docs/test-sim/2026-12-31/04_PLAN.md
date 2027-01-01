# Test and sim mode re-look, 2026-12-31: plan and ledger

Run with `release`: the owner's ruling of 2026-12-28 is the approval, so nothing was asked before the fixes. Files 01 to
03 are frozen. Branch: `feat/2026-12-30-pre-release` (the pre-release chain's).

## Calls

- **TS-1** grows the default sample by two rows (`03_FIX_LIST.md`, *Trade-offs weighed*).
- **No state word** on `/tc test`, as every earlier bundle chose.
- **`testModeStart`'s ceilings re-pinned** (`tests/perf_budgets.lua`): bytes 5893900 to 6125500 and frames 166 to 179, for
  the two rows' twelve frames, by the owner's ruling of 2026-12-28 on explained ceilings. The API ceiling stands and no
  time budget was touched (14 to 20 ms against 32).
- **No question** for the owner: nothing was left for later.

## Ledger

| ID | Status | Commit |
|---|---|---|
| TS-1 | Done: three cases were red (3 rows expected, 1 drawn), green with the two rows and the re-pin | this run's commit |
| TS-2 | Done | this run's commit |

Gate after the fixes: the suite 1157 passed, 0 failed, 1 skipped at 4 jobs and at 1; luacheck 0 warnings / 0 errors; the
seed gate OK.

## Smoke rows owed

- Reworded, Result cleared: **TEST-2**.
