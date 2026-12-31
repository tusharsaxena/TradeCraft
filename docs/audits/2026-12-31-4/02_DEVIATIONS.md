# 02 — Deviations: Ka0s TradeCraft at `2b7e217` (2026-12-31, fourth run, standard v2.154.0)

Prefix `TC-`. **Nothing new.** The two open roots are those of the last audit. The owner has said yes to both; the fixes
are not made yet. The grade is impact, not rule strength.

## Tally

- **Headline (roots only): 2.** High 0, Medium 1, Low 1, Info 0.
- **Total with dependents: 3.** The one dependent, TC-41a, is Low.
- **MUST failures: 2 roots**, and 3 with the dependent.
- **Basis.** A root counts once. A `derived from` row is outside the headline and the root MUST count. The nine
  register rows are accepted and count in neither.

## Roots

| ID | Section violated | Grade | Rule | Description | Fix direction |
|---|---|---|---|---|---|
| TC-41 | slash-commands-§7 (every timer is canceled, and none is armed while disabled), anti-pattern #85 | **Medium** | MUST | Still open. With TradeCraft disabled and debug logging on, each time the recipe list shows, `noteRowsSoon` arms a 0.25 second timer without checking the stand-down. The timer wakes and returns: nothing is drawn, printed or saved, and with logging off nothing is armed. This is the mild end of Medium. Reproduced again (03) | Check `running()` where the timer is armed |
| TC-42 | documentation-§5 (keep the docs in sync with the code); the form that drifts is documentation-§6's SHOULD | Low | MUST | Still open. `docs/settings-panel.md`, *Fixed by design*, says the buttons under the reagents are decided at `modules/ReagentBadges.lua:318`, which is a bare `end`; `buildButtons` is at line 320. The other 16 line numbers in the table are right today | Name the function or constant beside the file instead of a line number, in every row that has one |

## Dependents

| ID | Derived from | Section | Grade | Rule | Description |
|---|---|---|---|---|---|
| TC-41a | TC-41 | slash-commands-§7 (*The conformance test every addon ships*, step 4), testing-§12 | Low | MUST | No case fires the recipe list's `OnShow` while disabled with logging on. The suite is green over TC-41 |

## Looked at and not filed

- **The New category name box** turns AceGUI's `Okay` button off and has an Add button beside it. options-ui-§36 asks for
  Enter or `Okay`, and Enter stores. LibKa0s' own id list has the same shape (`libs/LibKa0s/OptionsIds.lua:713`).
- **The ready-check marks in the recipe tooltip** (`modules/RecipeList.lua:174`) are inline art in a line of text, not a
  control. skinning-§11 names ready-check marks among the art kept as the client draws it.
- **`Recipe tree ›`** is a text label, and its character is in the set every skin face draws (localization-§7).
- **The recipe index's idle job and the wait for Blizzard_Professions** have no call that takes them back. Each checks the
  stand-down when it wakes.
- **`modules/RecipeList.lua` at 1380 lines** is under the cap and in the on-notice band. Its split has a tracked review
  finding (2026-12-07 G4); the next automated-test record carries it for a fourth release run.
  `tests/test_matsbar.lua` entered the band since that record and needs its disposition there.
- **The newest automated-test bundle is 96 commits old.** A record is owed at a release, not at a commit.
