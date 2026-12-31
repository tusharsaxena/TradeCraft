# 02 — Deviations: Ka0s TradeCraft at `b501808` (2026-12-31, second run, standard v2.153.1)

Prefix `TC-`. The one new finding is **TC-41**. The grade is impact, not rule strength.

## Tally

- **Headline (roots only): 2.** High 0, Medium 2, Low 0, Info 0.
- **Total with dependents: 4.** The two dependents, TC-40a and TC-41a, are Low.
- **MUST failures: 2 roots**, and 4 with the dependents.
- **Basis.** A root counts once. A `derived from` row is outside the headline and the root MUST count. The nine
  register rows are accepted and count in neither.

## Roots

| ID | Section violated | Grade | Rule | Description | Fix direction |
|---|---|---|---|---|---|
| TC-40 | slash-commands-§7 (a callback on a registry that offers an unregister is unregistered while disabled), anti-pattern #85 | **Medium** | MUST | Still open; the owner has said yes. Log in with TradeCraft enabled, disable it, then open the Professions window for the first time: `RL:Hook` registers the recipe row callback and `RB:Hook` the `AllocationsModified` callback, and neither checks the stand-down. The game keeps calling a disabled addon until it is enabled and disabled again. Nothing is drawn, printed or saved. Reproduced again (03) | Attach the frames, but register the two callbacks only while standing up |
| TC-41 | slash-commands-§7 (every timer is canceled, and none is armed while disabled), anti-pattern #85 | **Medium** | MUST | **New**, from the debug trace added on 2026-12-31. With TradeCraft disabled and debug logging on, each time the recipe list shows, `noteRowsSoon` arms a 0.25 second timer without checking the stand-down. The timer wakes and returns: nothing is drawn, printed or saved, and with logging off nothing is armed. This is the mild end of Medium: a real defect behind an uncommon action. Reproduced (03) | Check `running()` where the timer is armed |

## Dependents

| ID | Derived from | Section | Grade | Rule | Description |
|---|---|---|---|---|---|
| TC-40a | TC-40 | slash-commands-§7 (*The conformance test every addon ships*), testing-§12 | Low | MUST | Step 11's fake runs the wait-for-addon callback at once, so the Professions window is always there before the disable. The suite is green over TC-40 |
| TC-41a | TC-41 | slash-commands-§7 (the same conformance test, step 4), testing-§12 | Low | MUST | Step 11 never fires the recipe list's `OnShow` while disabled with logging on. The suite is green over TC-41 |

## Closed since the last audit

| ID | Closed by | Read again at |
|---|---|---|
| TC-28, TC-28a | `7fbd5e8` | `modules/ProfessionChoice.lua`, `PC.WriteBack`; `settings/General.lua`, the `enabled` reaction; `tests/test_disabled.lua`, step 12 |
| TC-29 | `46fec7e` | `docs/ARCHITECTURE.md`, the library-stack-§6 register row |
| TC-30 | `db7508d` | `modules/ProfessionChooser.lua`: `NS.FadeShow`, `NS.FadeHide`, `NS.HideNow`, `NS.FadeShown` |
| TC-31 | `0b18ff2` | `docs/ARCHITECTURE.md`, both store sentences |
| TC-32 | `c3acfca` | `modules/MatsBarHeader.lua`, `showTip`, now `"chrome"` |
| TC-33 | `d2e1482` | `tests/perf_budgets.lua`, `barAccountSwitch200` |
| TC-34 | `b83d889` | `docs/performance.md` says 38 checks and the run printed 38; `DEPENDENCIES.md` names no tag |
| TC-35 | `821fb27` | `docs/known-limitations.md` has no line citation |

## Looked at and not filed

- **Two functions are over the complexity limit**, `memoLines` (CCN 19) and `TT.Lines` (CCN 17) in
  `modules/Tooltip.lua`. Both are guards and defaults from the new tooltip settings, not tangled control flow. The
  checkpoint is the release, and the owner's answer to `CCN:modules/Tooltip.lua` already splits them, so
  this audit adds no second entry.
- **Line numbers in `docs/settings-panel.md`, *Fixed by design*** (17 of them). options-ui-§27 allows `file:line` in that
  column, while documentation-§6 says a live document should not use one. The addon follows the more specific rule,
  and all 17 are right today. The two rules disagreeing is a question for the standard.
- **`modules/RecipeList.lua` grew from 1315 to 1377 lines** since the last recorded run and `tests/test_matsbar.lua`
  entered the band. Both are under the cap. The first has a tracked review finding (2026-12-07 G4); the second needs
  its disposition when the next record is written.
- **`Recipe tree ›`** on the button under the reagents is a text label whose character is in localization-§7's safe set,
  not a mark standing in for an icon.
- **The ready and not-ready marks on a recipe row** are game textures in a line of text, not a control.
- **The Recipe tree's side button** draws the client's art under a register row.
- **`options-ui-§36` citations**, which the last audit noted, are gone with the save box.
