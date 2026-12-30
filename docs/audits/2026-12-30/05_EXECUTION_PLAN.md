# 05 — Execution plan

In order. Each row is one commit whose subject starts with its ID, on a green gate.

| Row | ID | Grade | Rule | Work | Files | Done when |
|---|---|---|---|---|---|---|
| 1 | TC-28, TC-28a | High | slash-commands-§7 | Gate the login write on standing up, apply on enable, add the login-while-disabled case first | `modules/ProfessionChoice.lua`, `core/TradeCraft.lua`, `tests/test_disabled.lua` | The new case is red before the fix and green after |
| 2 | TC-29 | Low | library-stack-§6 | Add the register row | `docs/ARCHITECTURE.md` | The row has all five cells |
| 3 | TC-30 | Low | standalone-windows, *Fading in and out* | Route the chooser through the fade seam | `modules/ProfessionChooser.lua`, `tests/test_fade.lua` | No bare Show, Hide or IsShown on the chooser frame |
| 4 | TC-32 | Low | standalone-windows, *Tooltip placement* | Chrome placement for the header's icons | `modules/MatsBarHeader.lua`, its suite, `docs/smoke-tests.md` | The placement case is green; the smoke row's Result is blank |
| 5 | TC-33 | Low | performance-§13 | Add the switch's transition check | `tests/perf_budgets.lua`, `docs/performance.md` | `lua tests/perf.lua` exits 0 with the new line |
| 6 | TC-34 | Low | documentation-§7 | Correct the three facts (after row 5, which changes the check count again) | `DEPENDENCIES.md`, `docs/performance.md` | Each line matches the tree |
| 7 | TC-31 | Low | documentation-§3 | Name the store | `docs/ARCHITECTURE.md` | Both sentences name it |
| 8 | TC-35 | Low | documentation-§6 | Drop the line numbers | `docs/known-limitations.md` | The sweep in 03 prints nothing |

Row 1 is the only one that blocks a release (releasing-§2.B17). The rest are Low (W6).

**Owner's own work after row 1:** in game, with EllesmereUI installed and TradeCraft disabled, turn
Profession Tabs on, reload twice, and check it stays on with no popup.
