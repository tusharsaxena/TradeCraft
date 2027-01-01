# 02 — Deviations: Ka0s TradeCraft at `5f82d59` (2026-12-31, third run, standard v2.153.1)

Prefix `TC-`. The one new finding is **TC-42**. The grade is impact, not rule strength.

## Tally

- **Headline (roots only): 2.** High 0, Medium 1, Low 1, Info 0.
- **Total with dependents: 3.** The one dependent, TC-41a, is Low.
- **MUST failures: 2 roots**, and 3 with the dependent.
- **Basis.** A root counts once. A `derived from` row is outside the headline and the root MUST count. The nine
  register rows are accepted and count in neither.

## Roots

| ID | Section violated | Grade | Rule | Description | Fix direction |
|---|---|---|---|---|---|
| TC-41 | slash-commands-§7 (every timer is canceled, and none is armed while disabled), anti-pattern #85 | **Medium** | MUST | Still open; asked on 2026-12-31 and not answered yet. With TradeCraft disabled and debug logging on, each time the recipe list shows, `noteRowsSoon` arms a 0.25 second timer without checking the stand-down. The timer wakes and returns: nothing is drawn, printed or saved, and with logging off nothing is armed. This is the mild end of Medium. Reproduced again (03) | Check `running()` where the timer is armed |
| TC-42 | documentation-§5 (keep the docs in sync with the code); the form that drifts is documentation-§6's SHOULD | Low | MUST | **New.** `docs/settings-panel.md`, *Fixed by design*, says the buttons under the reagents are decided at `modules/ReagentBadges.lua:318`. Since `5f82d59` that line is a bare `end`: `buildButtons` moved to line 320. The other 16 line numbers in the table are right today | Name the function or constant beside the file instead of a line number, in every row that has one |

## Dependents

| ID | Derived from | Section | Grade | Rule | Description |
|---|---|---|---|---|---|
| TC-41a | TC-41 | slash-commands-§7 (*The conformance test every addon ships*, step 4), testing-§12 | Low | MUST | No case fires the recipe list's `OnShow` while disabled with logging on. The suite is green over TC-41 |

## Closed since the last audit

| ID | Closed by | Read again at |
|---|---|---|
| TC-40 | `74bb08c` | `modules/RecipeList.lua`, `RL:Hook`, and `modules/ReagentBadges.lua`, `RB:Hook`: each callback is registered only while running, and the stand-up registers it when it was put off. Measured again (03) |
| TC-40a | `74bb08c` | `tests/test_disabled.lua`, step 13: it holds the wait-for-addon callbacks until after the disable, and names what turns it red |

## Looked at and not filed

- **The complexity limit.** `memoLines` and `TT.Lines` were 19 and 17 at the last audit. `fc8ead6` split them into helpers
  with names of their own (`liveLines`, `memoKey`), with a test of the memo first. The highest is 15 now.
- **`fc8ead6`'s new helpers** build nothing extra per call: `memoKey` makes the one table and string the old body made.
- **The recipe index's idle job** (`modules/Tooltip.lua`, `queueWarm`) can wake after a disable. It waits in LibKa0s'
  shared idle queue, which has no call to take a job back. The job checks the stand-down, does nothing, and is queued
  again on the enable, which is what slash-commands-§7 asks where there is no undo.
- **The wait for Blizzard_Professions** cannot be canceled either. After TC-40 it only finds frames and places hooks that
  have no undo, each one gated.
- **`TR.Refresh` now calls `noteHidden` first.** With logging off it returns at once, and it answers nothing while disabled.
- **`modules/RecipeList.lua` grew from 1315 to 1380 lines** since the last recorded run and `tests/test_matsbar.lua` entered
  the band. Both are under the cap. The first has a tracked review finding (2026-12-07 G4), which the next record would
  carry for a fourth release run; the second needs its disposition there.
- **`docs/debug-coverage/2026-12-31/04_PLAN.md` still says "awaiting rulings"**, though both rows are built (`5f82d59`). It is
  a dated record, closed by the debug step that owns it, not by an audit.
