# 05 — Execution plan

Each row is one commit whose subject starts with its ID, on a green gate. **Rows 1 to 8 keep the numbers of
`docs/audits/2026-12-30/05_EXECUTION_PLAN.md`**, because the owner's answers name them. Row 9 is new and not yet
ruled on. Do it straight after row 1: both change the same suite.

| Row | ID | Grade | Rule | Work | Files | Done when |
|---|---|---|---|---|---|---|
| 1 | TC-28, TC-28a | High | slash-commands-§7, MUST | Gate the automatic writes on standing up, apply on enable, add the login-while-disabled case first | `modules/ProfessionChoice.lua`, `core/TradeCraft.lua`, `tests/test_disabled.lua` | The new case is red before the fix and green after |
| 2 | TC-29 | Low | library-stack-§6, MUST | Add the register row | `docs/ARCHITECTURE.md` | The row has all five cells |
| 3 | TC-30 | Low | standalone-windows, *Fading in and out*, MUST | Route the chooser through the fade seam | `modules/ProfessionChooser.lua`, `tests/test_fade.lua` | No bare Show, Hide or IsShown on the chooser frame |
| 4 | TC-32 | Low | standalone-windows, *Tooltip placement*, MUST | Chrome placement for the header's icons | `modules/MatsBarHeader.lua`, its suite, `docs/smoke-tests.md` | The placement case is green; the smoke row's Result is blank |
| 5 | TC-33 | Low | performance-§13, MUST | Add the switch's transition check | `tests/perf_budgets.lua`, `docs/performance.md` | `lua tests/perf.lua` exits 0 with the new line |
| 6 | TC-34 | Low | documentation-§7, MUST | Correct the three facts (after row 5, which changes the check count again) | `DEPENDENCIES.md`, `docs/performance.md` | Each line matches the tree |
| 7 | TC-31 | Low | documentation-§3, MUST | Name the store | `docs/ARCHITECTURE.md` | Both sentences name it |
| 8 | TC-35 | Low | documentation-§6, SHOULD | Drop the line numbers | `docs/known-limitations.md` | The sweep in 03 prints nothing |
| 9 | TC-40, TC-40a | Medium | slash-commands-§7, MUST | Register the two window callbacks only while standing up, with the late-load case first | `modules/RecipeList.lua`, `modules/ReagentBadges.lua`, `tests/test_disabled.lua` | The new case is red before the fix and green after |

Rows 1 and 9 block a release (releasing-§2.B17: an open MUST at Medium or above). The rest are Low (W6).

**Owner's own work after row 1:** in game, with EllesmereUI installed and TradeCraft disabled, turn
Profession Tabs on, reload twice, and check it stays on with no popup. Row 9 has nothing to see in game.
