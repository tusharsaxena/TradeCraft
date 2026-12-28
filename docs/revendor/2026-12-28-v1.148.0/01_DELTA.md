Delta: LibKa0s v1.145.0 -> v1.148.0

Item RV-TC of Ka0sAddonsCommonTasks `docs/2026-12-28-ISSUE_BATCH/`. The tag is local to `../LibKa0s` (annotated, at
`6e7b6354`) until that run merges.

## Base

`CLAUDE.md`'s provenance line named v1.145.0, and so did it at the last commit that touched either payload:

```sh
c=$(git log -1 --format=%h -- libs/LibKa0s tests/_kit)                       # 244b3d0
git show "$c:CLAUDE.md" | grep -oE 'Bundles \[LibKa0s\]\([^)]*\) v[0-9.]+'    # v1.145.0
```

One tag this addon vendored had no bundle: v1.125.0, which arrived with the scaffold on the day of the first bundle. The
span bundle beside this one, `2026-12-28-v1.125.0-v1.125.0/`, records it. v1.146.0 and v1.147.0 were never vendored.

## Payload before the copy

`diff -r --strip-trailing-cr` of the v1.145.0 tag against `libs/LibKa0s/` and `tests/_kit/`: the only differences are the
undeclared icons and sounds. Nothing had forked.

## Per-file minors

Old is this addon's copy, new is the tag. Every file not listed is at the same minor in both.

| File | Old | New |
|---|---|---|
| `TooltipBlockRoles.lua` | 2 | 4 |
| `StepperIndex.lua` | new | 1 |
| `Verdict.lua` | 4 | 5 |
| `VerdictConstants.lua` | 1 | 2 |
| `VerdictCollect.lua` | 1 | 2 |
| `VerdictFacts.lua` | 1 | 2 |
| `VerdictSettings.lua` | 3 | 4 |
| `CalloutSettings.lua` | 8 | 9 |
| `WaypointArrowSettings.lua` | 4 | 5 |
| `ChartsHeatmap.lua` | new | 1 |
| `WidgetsCopyWindow.lua` | 9 | 10 |
| `WidgetsMarker.lua` | new | 1 |
| `WidgetsToolScale.lua` | new | 1 |
| `ExportWindow.lua` | 4 | 5 |
| `DebugLog.lua` | 27 | 28 |
| `DebugLogWindow.lua` | 6 | 7 |
| `OptionsWidgets.lua` | 48 | 49 |
| `OptionsCompose.lua` | 22 | 23 |
| `OptionsComposeMaster.lua` | 4 | 5 |
| `OptionsAppearance.lua` | 9 | 10 |
| `OptionsSkinPicker.lua` | 15 | 16 |
| `OptionsDefaultLine.lua` | new | 1 |
| `OptionsWindowTab.lua` | new | 1 |
| `IconBrowser.lua` | 6 | 7 |
| `PerfPanel.lua` | 15 | 16 |
| `SimPanel.lua` | 13 | 14 |
| `SimPanelRender.lua` | 8 | 9 |
| `ForeverDB.lua` | 11 | 12 |
| `ForeverDBCreatures.lua` | 4 | 5 |
| `ForeverDBStore.lua` | new | 1 |
| `ForeverDBSources.lua` | new | 1 |
| `Recipes.lua` | 4 | 5 |
| `GatherNodes.lua` | 1 | 2 |

## Test kit

Revision 82 -> 83 (`grep -n 'Kit.VERSION' <tag>/testkit/framework.lua tests/_kit/framework.lua`). `lizard_sighted.lua`
counts a loop whose header spans lines, `degradation.lua` is new (ForeverDB and Recipes stubs only) and the ForeverDB
fixture gains rows. Both payloads move together, as the pairing rule asks.

## Majors this addon looks up

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0"' . --include='*.lua'`, without `libs/` and `tests/`:

Bus, Compat, Core, DebugLog, Env, ForeverDB, Launcher, Lifecycle, Media, Options, Perf, Pool, Recipes, Schema, Skin, Slash, Stepper, Toast, Tooltip, TooltipBlock, WaypointArrow, Widgets.

## Contract changes under those majors

Read by comparing each moved major's API document at the two tags (`docs/api/<Major>/version-<minors>-docs.md`).

| Major | Version | What moved under an existing surface | Here |
|---|---|---|---|
| Options | `43.5.49.5.7.3.10.19.6.2.4.23.5.15.8.5.8.10.16.4.1.2.6.3.1.1` | A composed row's tooltip gains `Default: <value>.` at the hover | The composed rows say their default; no typed sentence stood in their way |
| Widgets | `35.4.9.19.3.8.9.10.8.2.3.1.1.2.1.1.2.2.1.1` | The fade source is also asked for `toolScale` | `core/WidgetsSetup.lua`'s source hands over the stored `general` table, so it answers |
| DebugLog | `28.19.2.7.1` | The console takes the tool window scale | None without `toolScale` |
| Perf | `19.1.1.16` | The panel takes the tool window scale | None without `toolScale` |
| Stepper | `3.1` | Nothing, one new member | None |
| TooltipBlock | `5.4` | Nothing under the members this addon calls | None: `Header`, `Gap` and `Hint` are new members nothing here calls |
| WaypointArrow | `6.5.1` | Its composed rows are stamped for the default sentence | The arrow's rows say their default |
| ForeverDB | `12.5.3.1.1.1` | `ItemSources` and `DropsOf` rows may carry `seen` and `looted`; `IndexStatus()` entries carry `how` | None; no suite compares a whole drop row |
| Recipes | `5.2.2` | Nothing: the index moved onto `Stepper.Index`, no answer changed | None |

## Blockers

None. No host-supplied member's call moved.

## Declarations

- **Icons:** the line is kept. The tag's table of library-drawn icons names nothing it lacks.
- **Forever:** `yes.` is kept.

## Suites that pin what moves

None by number. "schema: every schema row has defaults + enUS" and the row counts move with the new row.
