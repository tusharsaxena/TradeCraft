# Candidates: LibKa0s v1.129.0 -> v1.130.0

Sources: `git -C ../LibKa0s log --oneline v1.129.0..v1.130.0`, the v1.130.0 `CHANGELOG.md` block (LG-01 to LG-13
and LG-REL, each with its *What a consumer owes*), the `Since` markers and *What changed at this version* sections
of the new API documents of the majors that moved (Options `version-41.5.48.4.7.2.9.18.3.2.4.22.2.13.7.5.8.8.12.2.1.2.5.2-docs.md`,
WaypointArrow `version-4.3-docs.md`, testkit `version-73-docs.md`), and the consumer lists of Ka0sAddonsCommonTasks
`docs/2026-12-09-ADDON_POLISH/GAPS.md` that name TradeCraft (G-11, G-20, G-22, G-23, G-26, G-31). The 3g blocker
(the Options stub's parity with `O.RefuseInCombat`) was resolved in the re-vendor commit and is not offered here.

## A. Reached the addon on the re-vendor alone

- **OptionsFlow 4** (LG-09): a stray row after a subsection is now reported. TradeCraft's schema has none (the
  scratch-clone walk in `01_DELTA.md`), so the report never fires here; it guards every later row move.
- **Schema / SimTimeline comments** (LG-01, LG-03): comments only.
- **OptionsComposeMaster 2** (LG-03): the composed *Test mode* row declares `default = false`. TradeCraft already ended
  test mode on Reset all settings through its own patch; the library now does it on its own (the host patch is
  candidate 2).
- **Kit 73 prose skip** (LG-13): the gate now skips `docs/test-sim/` and `docs/settings-rework/` itself; the run's
  prose disclosure reads `docs/test-sim/ [skipDirs in tests/prose_waivers.lua] (0): nothing`. The waiver is
  candidate 3.
- **Kit 73 secrets** (LG-12): `Kit.expose` now carries `secret`, `isSecret`, `reveal`, `SECRET_ERROR` and both
  installers. The runner's hand threading is candidate 5.

## B. Host change required

1. **Mats bar Defaults confirms first, through `O.RefuseInCombat`** (options-ui-§13, standard v2.129.0, G-26;
   Options 41, LG-07, `docs/api/Options/version-41...-docs.md:40-46`). The Mats bar page's Defaults reaches the
   player's curated lists (Always show, Never show, Category for an item, My categories, the category order;
   `settings/Pages.lua:155-157`) and runs on the click (`settings/Pages.lua:172`). options-ui-§13 now makes that a
   MUST: a `StaticPopupDialogs` confirmation with the house pair, parked as `defaultsOnClick`, the press and the
   accept both refusing through `O.RefuseInCombat`. Touches `settings/Pages.lua`, `settings/OptionsSetup.lua` (the
   stub gains the member), `locales/enUS.lua`, `tests/test_surface_parity.lua`, a new test,
   `docs/smoke-tests.md`, `docs/settings-panel.md`. Fixes a live defect (one click wipes curated data) and closes the
   side finding G-1. Additive (a popup in front of the existing reset). **Recommend adopt.**
2. **Drop the `row.default = false` patch on the Test mode row** (OptionsComposeMaster 2, G-11;
   `docs/api/Options/version-41...-docs.md:85-92`, "A host that patched `row.default = false` ... deletes the
   patch"). Touches `settings/General.lua:99-102`, `tests/test_test_mode.lua`. Replaces host code with the library's;
   `tests/test_test_mode.lua` "Reset all settings ends it" stays as the behavior pin. **Recommend adopt.**
3. **Delete the `docs/test-sim/` prose waiver** (kit 73, LG-13, G-23; `docs/api/testkit/version-73-docs.md:14-23`).
   Touches `tests/prose_waivers.lua`, `docs/ARCHITECTURE.md:233-238` (the Documentation map's out-of-scope sentence,
   put in documentation-§3's own list order). Removes a waiver the kit now makes redundant. **Recommend adopt.**
4. **The waypoint arrow's sample carries its own strip** (WaypointArrow 4, LG-11, G-20;
   `docs/api/WaypointArrow/version-4.3-docs.md:23-36`, `:296`, `:317`). Pass `sampleStrip = { text, icon }` and
   delete the host strip in `core/WaypointSetup.lua` (`W:ShowSample`'s build, the hides in `W:HideSample` and the
   stand-down). Touches `core/WaypointSetup.lua`, `tests/test_waypoint.lua`. Replaces
   host code (about 15 lines) with the library's lifecycle; the strip's text, icon, dock and owner stay the same.
   **Recommend adopt.**
5. **Stop hand-threading the kit's secret members** (kit 73, LG-12, G-22's optional cleanup naming TradeCraft;
   `docs/api/testkit/version-73-docs.md:53`). Touches `tests/run.lua:81` and the three `T.kit.installSecretValue()`
   calls (`tests/test_counts.lua:31`, `tests/test_known.lua:158`, `tests/test_recipe_facts.lua:66`). Test-side only. **Recommend adopt.**
6. **`needs` on composed groups** (OptionsCompose 22, LG-04). TradeCraft composes no `ColorPair`, `FontGroup`,
   `BorderGroup`, `BarGroup` or `PositionBlock`. Not applicable. **Recommend decline (never).**
7. **`O.PageHeader{ layout }`** (OptionsHeader 2, LG-06). TradeCraft draws no page band (`grep -n PageHeader settings`
   finds only the stub's name). Not applicable. **Recommend decline (never).**
8. **`O.Section(ctx, label, { parent })`** (OptionsWidgets 48, LG-08). TradeCraft's bespoke editors
   (`settings/PageMatsBarItems.lua`, `settings/PageMatsBar.lua`'s order list) head themselves with page-level
   `H.Section(ctx, ...)` calls and hand-build no heading inside a container. Not applicable. **Recommend decline
   (never).**

## C. Whole-module adoption

9. **LibKa0s-Callout-1.0** (Callout 8, the tag line, LG-10). Not consumed; TradeCraft says no sample word. Settled
   with the earlier bundles' reading: nothing in this release changes the premise.
10. **LibKa0s-Sim-1.0** (Sim 8, `panel.close = "session"`, LG-02). Not consumed: TradeCraft ships no simulator
    (`settings/General.lua`'s Master controls comment: "No Sim mode row"). Settled.
11. **Export, Feed, Verdict, Charts, IconBrowser**: no minor moved in this range; nothing new to offer.

G-31 (first-tab-General on a feature page with no rail, a fix-standard) names TradeCraft "no code change; already
compliant": it is a standards re-vendor matter, not a library candidate.
