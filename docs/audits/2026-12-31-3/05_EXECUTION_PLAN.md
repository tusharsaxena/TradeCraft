# 05 — Execution plan

Each row is one commit whose subject starts with its ID, on a green gate. **Row 10 keeps its number from
`docs/audits/2026-12-31-2/05_EXECUTION_PLAN.md`.** Rows 1 to 9 of the earlier plans are done.

| Row | ID | Grade | Rule | Work | Files | Done when |
|---|---|---|---|---|---|---|
| 10 | TC-41, TC-41a | Medium | slash-commands-§7, MUST | Check the stand-down before arming the debug timer; fire the list's `OnShow` with logging on in step 13 | `modules/RecipeList.lua`, `tests/test_disabled.lua` | The new assertion is red before the fix and green after |
| 11 | TC-42 | Low | documentation-§5, MUST | Replace the 17 line numbers in *Fixed by design* with the names of the functions and constants | `docs/settings-panel.md` | No line number is left in the table and every name is found in its file |

Row 10 blocks a release (releasing-§2.B17: an open MUST at Medium or above). Row 11 does not. Do 10 first. Neither has
anything to see in game.
