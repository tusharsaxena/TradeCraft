# Ka0s TradeCraft: debug coverage, plan, 2026-12-31

Status: awaiting rulings

Both questions are saved in `docs/pre-release-checklist/attempt.json` under the debug step.

## Ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:missing:modules/Tracker.lua:Refresh` | | | | |
| DC-2 | `DEBUG:noise:modules/ReagentBadges.lua:activeSlots` | | | | |

## Counts

| | Before | After |
|---|---|---|
| Lines in a normal session | 85 | |
| Lines when a fight hides the tracked recipes (6c) | 0 from the tracker | |
| Lines in 100 repaints with the reagent list unreadable (6b) | 101 | |
