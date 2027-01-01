# Ka0s TradeCraft: debug coverage, plan, 2026-12-31

Status: closed

Both questions are saved in `docs/pre-release-checklist/attempt.json` under the debug step.

## Ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:missing:modules/Tracker.lua:Refresh` | 2026-12-31, yes, as recommended | a tracked list a fight hides says so once per fight, and the report gives the reason | DIAG-12 | 5f82d59 |
| DC-2 | `DEBUG:noise:modules/ReagentBadges.lua:activeSlots` | 2026-12-31, yes, as recommended | a reagent list that cannot be read is said once, and again after a good read | none | 5f82d59 |

## Counts

| | Before | After |
|---|---|---|
| Lines in a normal session | 85 | 85 |
| Lines when a fight hides the tracked recipes (6c) | 0 from the tracker | 1 |
| Lines in 100 repaints with the reagent list unreadable (6b) | 101 | 2 |
| Lines in a steady state of 100 passes | 200, all from 4d | 200, all from 4d |
| Lines in the diagnostics report | 65 | 65; one more while a fight hides the tracked recipes |

The tests are in `tests/test_debug_trace.lua`. The same script was played again on the code as it stands after both rows:
`docs/debug-coverage/2026-12-31-2/`.
