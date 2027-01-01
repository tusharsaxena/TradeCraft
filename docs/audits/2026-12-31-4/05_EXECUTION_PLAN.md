# 05 — Execution plan

Each row is one commit whose subject starts with its ID, on a green gate. **Rows 10 and 11 keep their numbers from
`docs/audits/2026-12-31-3/05_EXECUTION_PLAN.md`**, which the owner's answers name. Rows 1 to 9 are done.

| Row | ID | Grade | Rule | Owner's answer | Work | Files | Done when |
|---|---|---|---|---|---|---|---|
| 10 | TC-41, TC-41a | Medium | slash-commands-§7, MUST | Yes, 2026-12-31 | Check the stand-down before arming the debug timer; fire the list's `OnShow` with logging on in step 13 | `modules/RecipeList.lua`, `tests/test_disabled.lua` | The new assertion is red before the fix and green after |
| 11 | TC-42 | Low | documentation-§5, MUST | Yes, 2026-12-31 | Replace the 17 line numbers in *Fixed by design* with the names of the functions and constants | `docs/settings-panel.md` | No line number is left in the table and every name is found in its file |

Row 10 blocks a release until it is done (releasing-§2.B17: an open MUST at Medium or above). Row 11 does not. Do 10
first. Neither has anything to see in game.
