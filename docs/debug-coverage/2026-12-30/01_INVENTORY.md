# Ka0s TradeCraft: debug coverage, inventory, 2026-12-30

- **Standard:** v2.153.1
- **Evaluated:** b5a1d817afa2a1aa20e43dd9690290fa25d8d67d
- **Clients:** WoW Forever only (roster). No code for another client was checked.
- **LibKa0s:** v1.150.0, read from the vendored files.
- **Earlier bundles:** none.
- **Commit gate:** Forever 1085 passed, 0 failed, 1 skipped; luacheck 0 warnings, 0 errors in 145 files; the category seed
  test passed.

## Flows and decision points

| Flow | Class | Where | Trace today |
|---|---|---|---|
| Login, enable, session summary | main | `core/TradeCraft.lua:221` | `[Init]`, `[Launcher]`; lines written at enable are lost (DC-17) |
| Stand-down and stand-up | main | `core/TradeCraft.lua:156` | Library `[Lifecycle]`; `[Bus]` for a rejected message (DC-1) |
| Schema migration | main | `core/Database.lua:115` | `[Migrate]`, held until logging is on |
| Profile switch, copy, reset | main | `core/TradeCraft.lua:204` | `[Set]`, one line each |
| Setting written or refused | main | `settings/Schema.lua:187` | Library `[Set]`, `[Cmd]`, `[Cfg]`; lists and colors print no value (DC-18) |
| Learned recipes read, or not | main | `modules/Known.lua:56` | `[Known]` on a change; no refusal (DC-2) |
| Recipe list found and its rows marked | main | `modules/RecipeList.lua:1125` | `[List]` attached or not found; nothing on the marks (DC-3) |
| Reagents tagged for a recipe | main | `modules/ReagentBadges.lua:339` | `[Badges]` attached, not found, or failed; nothing on the tags (DC-4) |
| ForeverDB asked for, held for combat, loaded, refused | main | `modules/Classify.lua:102` | `[Data]` when a load answers (DC-5) |
| Recipe tree opens, follows, stays closed | main | `modules/RecipeTree.lua:679` | `[Tree]` attached; `[TIMING]` when asked for by hand (DC-6) |
| Recipe tree built | main | `modules/TreeView.lua:646` | None (DC-7) |
| Recipe added to the shopping list | main | `modules/Shopping.lua:158` | None (DC-8) |
| Shopping entries leave or change | main | `modules/Shopping.lua:89` | None (DC-9) |
| Vendor opened: matched, or nothing to buy | main | `modules/Shopping.lua:290` | `[TIMING]` when the window opens (DC-10) |
| Buy | main | `modules/ShoppingWindow.lua:393` | None (DC-11) |
| Recipe tracked, craftable, message shown | main | `modules/Tracker.lua:157` | `[TIMING]` when the tracker opens (DC-12) |
| Mats bar scanned, shown, hidden | main | `modules/MatsBar.lua:738` | None (DC-13) |
| Have mats filter | minor | `modules/RecipeList.lua:1222` | `[List]` on, off and each count (DC-14, DC-21) |
| Bank and alt counts | minor | `modules/Holdings.lua:76` | None; the report names the source (DC-15) |
| TradeCraft or EllesmereUI question | minor | `modules/ProfessionChoice.lua:127` | `[List]` shown, and the option written (DC-16, DC-17) |
| Skin picker | minor | `core/SkinSetup.lua:281` | Library `[Cfg]` when shown (DC-16) |
| Item tooltip lines | minor | `modules/Tooltip.lua:349` | `[Tooltip]` for the hook only (DC-17, DC-23) |
| Waypoints, links, Show in Professions | minor | `core/WaypointSetup.lua:228` | `[Waypoint]` when TomTom refuses, and the arrow's own lines (DC-19) |
| Alt+click on an item | minor | `modules/RecipeTree.lua:804` | `[Tree]` on an error, `[TIMING]` on the open |
| Bag update counted | minor | `modules/Counts.lua:57` | None (DC-23) |
| Test mode on, off, refused, ended by combat | minor | `core/TradeCraft.lua:110` | `[Test]` |
| A shared event handler raises | minor | `core/TradeCraft.lua:58` | `[Init]`, naming the event and handler (DC-1) |

TradeCraft keeps no dated history, so it has no retention flow.

## The addon's debug lines

| Where | Tag | What it writes |
|---|---|---|
| `core/Bus.lua:51` | `[Bus]` | a message rejected on stand-up |
| `core/Database.lua:115` | `[Migrate]` | old and new schema version |
| `core/TradeCraft.lua:58` | `[Init]` | a handler that raised |
| `core/TradeCraft.lua:114`, `:120`, `:124`, `:137` | `[Test]` | off, refused, on, ended by combat |
| `core/TradeCraft.lua:205`, `:209`, `:213` | `[Set]` | profile switched, copied, reset |
| `core/WaypointSetup.lua:192`, `:241` | `[Waypoint]` | the arrow's own lines; TomTom refused |
| `modules/Classify.lua:70` | `[Data]` | a load's answer |
| `modules/Known.lua:65` | `[Known]` | a learned set replaced |
| `modules/ProfessionChoice.lua:80` | `[List]` | EllesmereUI's option written |
| `modules/ProfessionChooser.lua:257` | `[List]` | the question shown |
| `modules/ReagentBadges.lua:108`, `:380`, `:433`, `:439`, `:443` | `[Badges]` | slots unreadable, a hook failed, form not found, callback missing, attached |
| `modules/RecipeList.lua:1037` | `[List]` | each Have mats count |
| `modules/RecipeList.lua:1117`, `:1127`, `:1188`, `:1229` | `[List]` | list not found, attached, menu missing, filter on or off |
| `modules/RecipeTree.lua:728`, `:735`, `:805` | `[Tree]` | window not found, attached, Alt+click failed |
| `modules/Tooltip.lua:461`, `:552` | `[Tooltip]` | which hook; the index build's timing |

## Lines the library writes for the addon

| Module | Tag | Turned on by |
|---|---|---|
| Slash | `[Cmd]` | `debug` at `settings/Slash.lua:143` |
| Options | `[Cfg]` | `debug` at `settings/OptionsSetup.lua:53` |
| Schema | `[Set]` | `debug` and `debugEnabled` at `settings/Schema.lua:206` |
| Launcher | `[Launcher]` | `debug` and `debugAtEnable` at `core/LauncherSetup.lua:71` |
| Lifecycle | `[Lifecycle]` | `debug` at `core/LifecycleSetup.lua:72` |
| WaypointArrow | `[Waypoint]` | `debug` at `core/WaypointSetup.lua:192` |
| Recipes (index build) | `[Tooltip]` | `debug` at `modules/Tooltip.lua:552` |
| DebugLog timers and long frames | `[TIMING]` | `NS.OpenTimer`, and `core/DebugLogSetup.lua:167` |
| Toast | none | not passed at `modules/TrackerToast.lua:215` (DC-12) |

The perf harness writes its reports with the ungated call (`core/PerfSetup.lua:79`), as the standard has it.

## The diagnostics sections

| Section | What it prints |
|---|---|
| `identity` | schema, profile, enabled, stood down, holds |
| `settings` | every setting that differs from its default |
| `state` | tree, bar, shopping list and tracker, or that they are released |
| `data` | ForeverDB, ForeverDB_Full and the recipe table |
| `caches` | sizes only (DC-20) |
| `integrations` | launcher, hooks, holdings source, and 63 probe lines (DC-22) |
| `coexisting` | twelve addons on one line |
| `skin` | engine, stored and applied choice |
| `timing` | each timed open |
| `rejected` | refused events |
