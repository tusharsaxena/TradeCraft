# Test and sim mode re-look, 2026-12-30: plan and ledger

Run with `release`: the owner's ruling of 2026-12-28 is the approval, so nothing was asked before the fixes. Files 01 to
03 are frozen. Branch: `feat/2026-12-30-pre-release` (the pre-release chain's).

## Calls

- **TS-1** moves the two Used in rows, not the card (`03_FIX_LIST.md`, *Trade-offs weighed*).
- **No state word** on `/tc test`, as every earlier bundle chose.
- **The invented thresholds** are settled rather than carried a fourth time.
- **TS-3** is saved for the owner as `SIM:2026-12-14:TS-6`, the id of the bundle that first listed it.

## Ledger

| ID | Status | Commit |
|---|---|---|
| TS-1 | Done: the case was red (`expected Not learned, got Known`), green with the data fix | this run's commit |
| TS-2 | Done | this run's commit |
| TS-3 | Left for the owner | — |

Gate after the fixes: the suite 1086 passed, 0 failed, 1 skipped; luacheck 0 warnings / 0 errors; the seed gate OK.

## Smoke rows owed

- New: **TEST-12** (Result blank).
