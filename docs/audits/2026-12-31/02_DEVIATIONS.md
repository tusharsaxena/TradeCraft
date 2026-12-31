# 02 — Deviations: Ka0s TradeCraft at `fe345d0` (2026-12-31, standard v2.153.1)

Prefix `TC-`. The one new finding is **TC-40**. IDs 36 to 39 are skipped because commits of the 2026-12-13 owner
feedback already use them (`TC-36:` to `TC-39:`). The grade is impact, not rule strength, so a Low row can still
fail a MUST and says so.

## Tally

- **Headline (roots only): 9.** High 1, Medium 1, Low 7, Info 0.
- **Total with dependents: 11.** The two dependents, TC-28a and TC-40a, are Low.
- **MUST failures: 8 roots** (TC-28 to TC-34 and TC-40), and 10 with the dependents. TC-35 fails a SHOULD.
- **Basis.** A root counts once. A `derived from` row is outside the headline and the root MUST count. The
  eight register rows are accepted and count in neither.

## Roots

| ID | Section violated | Grade | Rule | Description | Fix direction |
|---|---|---|---|---|---|
| TC-28 | slash-commands-§7 (no saved-variables write from a game event while disabled), anti-pattern #85 | **High** | MUST | Still open. At every login `addon:OnEnable` runs `NS.ProfessionChoice.Login()` outside its stood-down check, and `PC.Apply` has no check of its own. With TradeCraft disabled and the profile's Profession window choice made, the login overwrites EllesmereUI's Profession Tabs option and shows a reload popup. Reproduced again (03) | Read EllesmereUI's session state at every login, but write only while standing up, and write on enable |
| TC-40 | slash-commands-§7 (a callback on a registry that offers an unregister is unregistered while disabled), anti-pattern #85 | **Medium** | MUST | **New.** The Professions window loads only when it is first opened. Log in with TradeCraft enabled, disable it, then open the window for the first time: `RL:Hook` registers the recipe row callback and `RB:Hook` registers the `AllocationsModified` callback, and neither checks the stand-down. Both stay registered until TradeCraft is enabled and disabled again, so the game keeps calling a disabled addon for every recipe row it lays out. Both bodies return at once, so nothing is drawn, printed or saved. Reproduced (03) | Attach the frames, but register the two callbacks only while standing up. The stand-up steps already register them when missing |
| TC-29 | library-stack-§6 (an addon MUST NOT read `EllesmereUIDB` itself; the only exception is the library's skin provider), documentation-§3 (the register) | Low | MUST | Still open. `core/Compat.lua` reads two EllesmereUI keys and writes one. The owner ruled this on 2026-12-16 (R9-TC4), but `## Documented deviations` has no row | Add the register row |
| TC-30 | standalone-windows, *Fading in and out*; anti-pattern #134 | Low | MUST | Still open. The profession chooser is shown and hidden with bare `Show` and `Hide`, so it ignores the player's fade settings. Cosmetic | Route its show, its hides and its shown check through the fade seam |
| TC-31 | documentation-§3 (frozen stores are named as directories, once each) | Low | MUST | Still open. The hub's list of frozen stores leaves out `docs/pre-release-checklist/`, which now holds two dated records | Add it to both sentences |
| TC-32 | standalone-windows, *Tooltip placement*, the chrome rule; anti-pattern #119 | Low | MUST | Still open. The two icons on the mats bar's title bar place their tooltips by the body rule, beside the whole bar, instead of centered above the icon | Place them with the `"chrome"` kind |
| TC-33 | performance-§13 (one budget scenario for each transition); anti-pattern #137 | Low | MUST | Still open. The Character and Account switch is a transition held to 16 ms, and `tests/perf_budgets.lua` has no check for it. Its real cost was **not measured** | Add one transition check over the 200-item grid |
| TC-34 | documentation-§7 (`DEPENDENCIES.md` MUST NOT drift), documentation-§5 (docs move with the change) | Low | MUST | Still open. `DEPENDENCIES.md` says LibKa0s comes from v1.145.0; it is v1.151.1. `docs/performance.md` says 36 budget checks; there are 37. The same file says no in-game capture has been taken; there is one of 2026-12-10 | Correct the three lines, and point to the provenance line rather than repeat the tag |
| TC-35 | documentation-§6 (no present-tense in-repo `path:line` citation) | Low | SHOULD | Still open. `docs/known-limitations.md` cites `libs/LibKa0s/Skin.lua:770` and `modules/TreeCardBar.lua:86` as current. The first has moved: the `GetLocale` call is at 778-779 | Name the function instead of the line |

## Dependents

| ID | Derived from | Section | Grade | Rule | Description |
|---|---|---|---|---|---|
| TC-28a | TC-28 | slash-commands-§7 (*The conformance test every addon ships*), testing-§12 | Low | MUST | `tests/test_disabled.lua` disables an addon that has already logged in. No case logs in while disabled with an EllesmereUI choice stored, so the suite is green over TC-28 |
| TC-40a | TC-40 | slash-commands-§7 (the same conformance test), testing-§12 | Low | MUST | Step 11's fake runs the wait-for-addon callback at once, so the Professions window is always there before the disable. No case loads it afterwards, so the suite is green over TC-40 |

## Closed since the last audit

None. No commit since `bf0eca0` was meant to close one.

## Looked at and not filed

- **`options-ui-§36` is cited in 10 live files and does not exist in the published standard**, whose options-ui
  ends at §35. It is in v2.154.0, which is written but not published. Publish it before or with this release.
  If v2.154.0 were dropped, the citations would become a documentation-§6 finding.
- **A profile switch, copy or reset while disabled** also writes EllesmereUI's option (`PC.ProfileChanged`). The
  player causes it, so slash-commands-§7's rule on game events does not reach it. It has the same cause as TC-28, and
  04 covers it in the same fix.
- **The ready and not-ready marks on a recipe row's tooltip** are game textures in a line of text, not a control.
- **The Recipe tree's side button** draws the client's art under a register row.
- **`modules/RecipeList.lua` on the watch list** has a tracked review finding (2026-12-07 G4) rather than a bare
  "Accepted", so it is not anti-pattern #53.
- **Settings coverage and wording** are in `docs/settings/2026-12-30/`, with the owner's answers waiting to be applied.
- **The complexity record is 47 commits old.** The checkpoint is the release, and today's run is clean (03).
