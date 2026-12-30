# Ka0s TradeCraft: debug coverage, plan, 2026-12-30

Status: awaiting rulings

The 23 questions are saved in `docs/pre-release-checklist/attempt.json` under the debug step.

## Ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:unsafe:core/TradeCraft.lua:OnSharedFeatureEvent` | | | | |
| DC-2 | `DEBUG:missing:modules/Known.lua:Refresh` | | | | |
| DC-3 | `DEBUG:missing:modules/RecipeList.lua:Repaint` | | | | |
| DC-4 | `DEBUG:missing:modules/ReagentBadges.lua:paint` | | | | |
| DC-5 | `DEBUG:missing:modules/Classify.lua:RequestSources` | | | | |
| DC-6 | `DEBUG:missing:modules/RecipeTree.lua:hostShown` | | | | |
| DC-7 | `DEBUG:missing:modules/TreeView.lua:rebuild` | | | | |
| DC-8 | `DEBUG:missing:modules/Shopping.lua:Add` | | | | |
| DC-9 | `DEBUG:missing:modules/Shopping.lua:reconcile` | | | | |
| DC-10 | `DEBUG:missing:modules/Shopping.lua:autoOpen` | | | | |
| DC-11 | `DEBUG:missing:modules/ShoppingWindow.lua:buy` | | | | |
| DC-12 | `DEBUG:missing:modules/Tracker.lua:Check` | | | | |
| DC-13 | `DEBUG:missing:modules/MatsBar.lua:Refresh` | | | | |
| DC-14 | `DEBUG:missing:modules/RecipeList.lua:startJob` | | | | |
| DC-15 | `DEBUG:missing:modules/Holdings.lua:Source` | | | | |
| DC-16 | `DEBUG:missing:modules/ProfessionChoice.lua:MaybeAsk` | | | | |
| DC-17 | `DEBUG:missing:modules/Tooltip.lua:Attach` | | | | |
| DC-18 | `DEBUG:missing:settings/Schema.lua:SchemaRuntime:bar.order` | | | | |
| DC-19 | `DEBUG:missing:core/WaypointSetup.lua:To` | | | | |
| DC-20 | `DEBUG:missing:diagnostics:lists` | | | | |
| DC-21 | `DEBUG:noise:modules/RecipeList.lua:finish` | | | | |
| DC-22 | `DEBUG:noise:diagnostics:probe` | | | | |
| DC-23 | `DEBUG:missing:modules/Tooltip.lua:write` | | | | |

## Counts

| | Before | After |
|---|---|---|
| Lines in a normal session | 36 or 37 | |
| Lines in a steady state of 100 passes | 100 or 200 | |
| Lines in the diagnostics report | 117 | |
