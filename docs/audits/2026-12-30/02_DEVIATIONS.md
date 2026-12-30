# 02 — Deviations: Ka0s TradeCraft at `bf0eca0` (2026-12-30, standard v2.153.1)

Prefix `TC-`. New findings start at TC-28. The grade is impact, not rule strength, so a Low row can still
fail a MUST and says so.

## Tally

- **Headline (roots only): 8.** High 1, Medium 0, Low 7, Info 0.
- **Total with dependents: 9.** The one dependent is TC-28a (Low).
- **MUST failures: 7 roots** (TC-28 to TC-34), and 8 with TC-28a. TC-35 fails a SHOULD.
- **Basis.** A root counts once. A `derived from` row is outside the headline and the root MUST count. The
  eight register rows are accepted and count in neither.

## Roots

| ID | Section violated | Grade | Rule | Description | Fix direction |
|---|---|---|---|---|---|
| TC-28 | slash-commands-§7 (no saved-variables write from a game event while disabled), anti-pattern #85 | **High** | MUST | At every login `addon:OnEnable` runs `NS.ProfessionChoice.Login()` outside its stood-down check, and `PC.Apply` has no check of its own. With TradeCraft disabled and the profile's Profession window choice made, the login overwrites EllesmereUI's Profession Tabs option (`EllesmereUIDB.professionTabs`) and shows a reload popup. A player who turned TradeCraft off, with EllesmereUI installed, cannot keep Profession Tabs on: it goes off again at each login. Reproduced headlessly (03) | Read EllesmereUI's session state at every login, but write only while standing up, and write on enable |
| TC-29 | library-stack-§6 (an addon MUST NOT read `EllesmereUIDB` itself; the only exception is the library's skin provider), documentation-§3 (the register) | Low | MUST | `core/Compat.lua` reads two EllesmereUI keys and writes one. The owner ruled this on 2026-12-16 (R9-TC4), and `docs/known-limitations.md` and `docs/compat-layer.md` describe it, but `## Documented deviations` has no row, so the ruling is not ratified where the standard looks | Add the register row |
| TC-30 | standalone-windows, *Fading in and out*; anti-pattern #134 | Low | MUST | The profession chooser, a dialog of the addon's own, is shown and hidden with bare `Show` and `Hide`, so it ignores the player's fade settings. Every other TradeCraft window fades. Cosmetic: nothing is lost or wrong, so Low | Route its show, its hides and its shown check through the fade seam |
| TC-31 | documentation-§3 (frozen stores are named as directories, once each) | Low | MUST | The hub's list of frozen stores leaves out `docs/pre-release-checklist/`, which exists | Add it to both sentences |
| TC-32 | standalone-windows, *Tooltip placement*, the chrome rule; anti-pattern #119 | Low | MUST | The mats bar header's two icons sit on what the module calls "a thin title bar", and a control on a title bar is chrome. Their tooltips are placed by the body rule, beside the whole bar, instead of centered above the icon. They cover nothing and stay readable, so Low | Place them with the `"chrome"` kind |
| TC-33 | performance-§13 (one budget scenario for each transition); anti-pattern #137 | Low | MUST | The header's Character and Account switch repaints the bar with another count. That is a filter change, a transition held to 16 ms, and `tests/perf_budgets.lua` has no check for it. Its real cost was **not measured** in this audit | Add one transition check over the 200-item grid |
| TC-34 | documentation-§7 (`DEPENDENCIES.md` MUST NOT drift), documentation-§5 (docs move with the change) | Low | MUST | Three facts are out of date. `DEPENDENCIES.md` says LibKa0s comes from v1.145.0; it is v1.150.0. `docs/performance.md` says 36 budget checks; there are 37. The same file says no in-game capture has been taken; there is one of 2026-12-10 | Correct the three lines, and point to the provenance line rather than repeat the tag |
| TC-35 | documentation-§6 (no present-tense in-repo `path:line` citation) | Low | SHOULD | `docs/known-limitations.md` cites `libs/LibKa0s/Skin.lua:770` and `modules/TreeCardBar.lua:86` as current. The first has already moved: the `GetLocale` call is at 778-779 | Name the function instead of the line |

## Dependents

| ID | Derived from | Section | Grade | Rule | Description |
|---|---|---|---|---|---|
| TC-28a | TC-28 | slash-commands-§7 (*The conformance test every addon ships*), testing-§12 | Low | MUST | `tests/test_disabled.lua` disables an addon that has already logged in. No case logs in while disabled with an EllesmereUI choice stored, so the suite is green over TC-28 |

## Closed since the last audit

| ID | Evidence at HEAD |
|---|---|
| TC-23, TC-23a | The `AllocationsModified` callback and the row initializer unregister at the stand-down (`core/Compat.lua`); `tests/test_disabled.lua` step 11 asserts it |
| TC-24 | `docs/forever-probes.md` exists and its map row reads Present |
| TC-25 | `.luacheckrc` has no top-level `ignore`; luacheck is 0 / 0 |
| TC-26 | `.pkgmeta` ignores `CLAUDE.md` and `DEPENDENCIES.md` |
| TC-27 | The TOC comments on `core\CompatMerchant.lua`, `core\WaypointSetup.lua` and `core\Compat.lua` read LOAD-BEARING |

## Looked at and not filed

- **No shared header or key hint on the item tooltip block** (library-stack-§7, SHOULD). It is owed when an
  addon adopts that surface. The block uses the line roles, has no title or divider of its own and no
  key-hint line, so nothing stands in the library's place. A candidate, not a finding.
- **Tabs and buttons inside the reagent card** use the body kind. A control inside a card is a body element.
- **Settings coverage and wording** have no `docs/settings/` bundle. That is `/dev-copilot:wow-settings` work.
- **The complexity record is 34 commits old.** The checkpoint is the release, and today's run is clean (03).
