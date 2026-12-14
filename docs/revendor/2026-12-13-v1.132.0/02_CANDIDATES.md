# Candidates: LibKa0s v1.131.1 -> v1.132.0

Sources, in the command's order: `git -C ../LibKa0s log --oneline v1.131.1..v1.132.0` (ten commits, `01_DELTA.md`), the
`## v1.132.0 — 2026-12-13` block of the tag's `CHANGELOG.md`, and the API documents of the majors whose minor moved:
`docs/api/Options/version-41.5.48.4.7.2.9.19.3.2.4.22.3.13.7.5.8.8.13.3.1.2.5.2-docs.md`,
`docs/api/Widgets/version-32.4.7.19.3.8.8.8.5.2.3.1-docs.md`, `docs/api/Skin/version-19.1.28.11.20.19.2.1.21.1.5.10-docs.md`,
`docs/api/Perf/version-19.1.1.14-docs.md`, `docs/api/Sim/version-9.3.13.7-docs.md` and
`docs/api/testkit/version-75-docs.md`. 3g found no blocker (`01_DELTA.md`).

## A. Delivered on the copy (no host change)

- **Perf 19, the capture's client** (CHANGELOG *A perf capture names its client, and on WoW Forever its whole player*,
  LK-136): every capture records `context.client` and the report leads with a `client:` line; on WoW Forever the `who:`
  line names the full regional name and the realm's ruleset. TradeCraft has a Perf probe (`core/PerfSetup.lua`), so this
  reaches it with no change. Smoke DIAG-6.
- **OptionsComposeMaster 3, the Lock frame sentence** (LK-135): inert here, no `lockIsPreview` row.
- **SkinEUI 5** (LK-EUI): inert here, no `S.Checkbox(cb, { borderInset })` call.

## B. Host change required

- **Kit revision 75, `T.assertNoRealName` / `T.guardRealName`** (CHANGELOG *The sample "you"*, LK-138;
  `docs/api/testkit/version-75-docs.md`). The run's brief (RV-TC, step 4) asks every addon to grep its test and sim paths
  for the player's name readers. TradeCraft's own code calls none of `UnitName`, `UnitFullName`, `GetRealmName`,
  `GetNormalizedRealmName`, `CharacterKey` or `RealmKey` (`grep -rn` over the addon outside `libs/` and `tests/_kit/`
  prints nothing), and test mode's canned set (`modules/TestMode.lua:11-12`: "No sample names a person") has no player
  row. Nothing draws the player, so there is no label to swap for `Sim.SampleYouAs`. Files: `tests/test_test_mode.lua`.
  Recommendation: adopt the check alone, as one guarded case over test mode turning on, so a later canned row that names
  the player goes red. Blast radius: additive (one test).
- **OptionsTabs 19 `muted`**: no tab here belongs to a switched-off section that stays reachable (the Mats bar's tabs
  dim their rows through `disabledIf` already). Not a candidate for this run.
- **WidgetsHeader 5 `spec.minimize` / `W.Fold`**: the Recipe tree already folds its details pane through its own fold
  mark, and the tracker and shopping window have no minimized state. The standalone-windows rule and the per-addon HUD
  rollout are follow-up issues upstream (m1-adoption-notes.md). Not adopted in this run.
- **WidgetsFramePick 1**: TradeCraft anchors nothing to another addon's frame. Not a candidate.

## C. Whole-module adoption

- **LibKa0s-Sim-1.0** (moved to minor 9, not consumed): settled. TradeCraft has no simulator; its previews are test
  mode's canned samples (`modules/TestMode.lua`). Minor 9's sample people change no premise behind that. The other
  unconsumed majors (Export, Feed, Callout, Charts, Verdict, IconBrowser, Item, Role) did not move; their declines stand
  (`2026-12-09-v1.130.0/03_DECISIONS.md`).
