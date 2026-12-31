# 05 — Execution plan

Each row is one commit whose subject starts with its ID, on a green gate. **Row 9 keeps its number from
`docs/audits/2026-12-31/05_EXECUTION_PLAN.md`**, because the owner's answer names it. Rows 1 to 8 there are done.

| Row | ID | Grade | Rule | Work | Files | Done when |
|---|---|---|---|---|---|---|
| 9 | TC-40, TC-40a | Medium | slash-commands-§7, MUST | Register the two window callbacks only while standing up, with the late-load case first. Ruled yes | `modules/RecipeList.lua`, `modules/ReagentBadges.lua`, `tests/test_disabled.lua` | The new case is red before the fix and green after |
| 10 | TC-41, TC-41a | Medium | slash-commands-§7, MUST | Check the stand-down before arming the debug timer; add the list's `OnShow` with logging on to row 9's case | `modules/RecipeList.lua`, `tests/test_disabled.lua` | The new assertion is red before the fix and green after |

Both rows block a release (releasing-§2.B17: an open MUST at Medium or above). Do 10 straight after 9: they share
the test case. Neither has anything to see in game.
