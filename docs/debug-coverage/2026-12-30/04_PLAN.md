# Ka0s TradeCraft: debug coverage, plan, 2026-12-30

Status: closed

The 23 questions are saved in `docs/pre-release-checklist/attempt.json` under the debug step.

## Ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:unsafe:core/TradeCraft.lua:OnSharedFeatureEvent` | 2026-12-31, yes, as recommended | no debug call builds its text before the gate; a handler of a shared event that raises; with logging off a session writes nothing | none | 03adc49, c489570 |
| DC-2 | `DEBUG:missing:modules/Known.lua:Refresh` | 2026-12-31, yes, as recommended | the learned recipes say how many changed | DIAG-8 | 03adc49 |
| DC-3 | `DEBUG:missing:modules/RecipeList.lua:Repaint` | 2026-12-31, yes, as recommended | the recipe list's marks are one line per change; the marks' line comes after the window opens | DIAG-8 | eef0c87 |
| DC-4 | `DEBUG:missing:modules/ReagentBadges.lua:paint` | 2026-12-31, yes, as recommended | a recipe's source tags are one line | DIAG-8 | eef0c87 |
| DC-5 | `DEBUG:missing:modules/Classify.lua:RequestSources` | 2026-12-31, yes, as recommended | a ForeverDB ask, its wait, its answer; a ForeverDB that cannot be had | DIAG-8 | 03adc49 |
| DC-6 | `DEBUG:missing:modules/RecipeTree.lua:hostShown` | 2026-12-31, yes, as recommended | the Recipe tree says why it opened; a pinned Recipe tree says once | DIAG-8 | f2b7ffe |
| DC-7 | `DEBUG:missing:modules/TreeView.lua:rebuild` | 2026-12-31, yes, as recommended | a tree build is one line | DIAG-8 | f2b7ffe |
| DC-8 | `DEBUG:missing:modules/Shopping.lua:Add` | 2026-12-31, yes, as recommended | an add to the shopping list; an add that waits for ForeverDB | DIAG-9 | fe5ed95 |
| DC-9 | `DEBUG:missing:modules/Shopping.lua:reconcile` | 2026-12-31, yes, as recommended | an entry leaving the shopping list | DIAG-9 | fe5ed95 |
| DC-10 | `DEBUG:missing:modules/Shopping.lua:autoOpen` | 2026-12-31, yes, as recommended | a vendor visit says why | DIAG-9 | fe5ed95 |
| DC-11 | `DEBUG:missing:modules/ShoppingWindow.lua:buy` | 2026-12-31, yes, as recommended | a Buy click says what it asked for | DIAG-9 | fe5ed95 |
| DC-12 | `DEBUG:missing:modules/Tracker.lua:Check` | 2026-12-31, yes, as recommended | a tracked recipe is followed | DIAG-10 | fe5ed95 |
| DC-13 | `DEBUG:missing:modules/MatsBar.lua:Refresh` | 2026-12-31, yes, as recommended | the mats bar says what it shows | DIAG-10 | fe5ed95 |
| DC-14 | `DEBUG:missing:modules/RecipeList.lua:startJob` | 2026-12-31, yes, as recommended | the Have mats count is written on a change alone | DIAG-8 | eef0c87 |
| DC-15 | `DEBUG:missing:modules/Holdings.lua:Source` | 2026-12-31, yes, as recommended | the bank-and-alts source, held from login | none | 03adc49 |
| DC-16 | `DEBUG:missing:modules/ProfessionChoice.lua:MaybeAsk` | 2026-12-31, yes, as recommended | the window question and the skin picker | none | eef0c87 |
| DC-17 | `DEBUG:missing:modules/Tooltip.lua:Attach` | 2026-12-31, yes, as recommended | what the login found is held | none | eef0c87 |
| DC-18 | `DEBUG:missing:settings/Schema.lua:SchemaRuntime:bar.order` | 2026-12-31, yes, as recommended | a written list or color shows its value | none | fe5ed95 |
| DC-19 | `DEBUG:missing:core/WaypointSetup.lua:To` | 2026-12-31, yes, as recommended | the refusals chat shows have a log line | none | f2b7ffe |
| DC-20 | `DEBUG:missing:diagnostics:lists` | 2026-12-31, yes, as recommended | the shopping entries, the tracked recipes; a list is cut at 40 entries | DIAG-11 | 772a8a8 |
| DC-21 | `DEBUG:noise:modules/RecipeList.lua:finish` | 2026-12-31, yes, as recommended | the Have mats count is written on a change alone | DIAG-8 | eef0c87 |
| DC-22 | `DEBUG:noise:diagnostics:probe` | 2026-12-31, yes, as recommended | the probe is one line | DIAG-11, DIAG-6 | 772a8a8 |
| DC-23 | `DEBUG:missing:modules/Tooltip.lua:write` | 2026-12-31, yes, as recommended | none: a table in `docs/debug.md` | none | 772a8a8 |

Tests are in `tests/test_debug_trace.lua`, those of DC-20 and DC-22 in `tests/test_diagnostics.lua`; each name is cut short.

## Counts

| | Before | After |
|---|---|---|
| Lines in a normal session | 36 or 37 | 85 |
| Lines in a steady state of 100 passes | 100 or 200 | 200, all from step 4d: the bar hides and comes back at each of 100 pulls, and that session had set it to be seen out of combat only. With the default setting 4d writes none, and every other step writes none |
| Lines in the diagnostics report | 117 | 65; 61 while stood down |
| Lines with logging off | 0 | 0 |
| Texts built with logging off on the way to an addon debug line | 2 | 0 |

The session is the same script played on the code at `c489570`. The check was run again on it: `docs/debug-coverage/2026-12-31/`.
