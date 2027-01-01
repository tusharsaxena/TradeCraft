# Ka0s TradeCraft: debug coverage, inventory, 2026-12-31

- **Standard:** v2.153.1
- **Evaluated:** c489570c5df19b4ac32052247d411604479b342f
- **Clients:** WoW Forever only (roster). No code for another client was checked.
- **LibKa0s:** v1.151.1, read from the vendored files.
- **Earlier bundles:** `docs/debug-coverage/2026-12-30/`, whose 23 rows are all built.
- **Commit gate:** Forever 1155 passed, 0 failed, 1 skipped; luacheck 0 warnings, 0 errors in 150 files; the category seed test passed.

This is the check run again after the fixes. It also covers what changed since the first one: the window scales, the
tracker's opacity and Hide in combat, the toast's time and place, the list, badge and tooltip switches, the chooser's fade
and the LibKa0s update.

## Flows and decision points

| Flow | Class | Where | Trace today |
|---|---|---|---|
| Login, enable, session summary | main | `core/TradeCraft.lua:227` | `[Init]`, `[Launcher]`, and what the login found, held until logging is on |
| Stand-down and stand-up | main | `core/TradeCraft.lua:156` | Library `[Lifecycle]`; `[Bus]` for a rejected message |
| Schema migration | main | `core/Database.lua:115` | `[Migrate]`, held until logging is on |
| Profile switch, copy, reset | main | `core/TradeCraft.lua:211` | `[Set]`, one line each |
| Setting written or refused | main | `settings/Schema.lua:248` | Library `[Set]`, `[Cmd]`, `[Cfg]`, with the items of a list and the parts of a color |
| Learned recipes read, or not | main | `modules/Known.lua:70` | `[Known]` with both counts, or why not |
| Recipe list found and its rows marked | main | `modules/RecipeList.lua:1135` | `[List]` with the count of each mark, or why the rows are plain |
| Reagents tagged for a recipe | main | `modules/ReagentBadges.lua:360` | `[Badges]` with the reagents that have no source, or that the tags are off (DC-2) |
| ForeverDB asked for, held, loaded, refused, withdrawn | main | `modules/Classify.lua:118` | `[Data]`, one line per change |
| Recipe tree opens, follows, stays closed | main | `modules/RecipeTree.lua:655` | `[Tree]` with the reason |
| Recipe tree built | main | `modules/TreeView.lua:671` | `[Tree]` with rows, items with no source and names loading |
| Recipe added to the shopping list | main | `modules/Shopping.lua:201` | `[Shop]` for each way it can end |
| Shopping entries leave or change | main | `modules/Shopping.lua:109` | `[Shop]` with the ids and the reason |
| Vendor opened: matched, or nothing to buy | main | `modules/Shopping.lua:353` | `[Shop]` per visit |
| Buy | main | `modules/ShoppingWindow.lua:413` | `[Shop]` with rows, copper and what was not bought |
| Recipe tracked, craftable, message shown | main | `modules/Tracker.lua:162` | `[Track]`, `[TOAST]` |
| Tracked list shown or hidden | main | `modules/Tracker.lua:469` | `[TIMING]` when it opens; nothing when a fight hides it (DC-1) |
| Mats bar scanned, shown, hidden | main | `modules/MatsBar.lua:753` | `[Bar]` with what hides it |
| Have mats filter | minor | `modules/RecipeList.lua:1281` | `[List]` on, off, refused, and the count on a change |
| Bank and alt counts | minor | `modules/Holdings.lua:92` | `[Holdings]` source and each error once |
| TradeCraft or EllesmereUI question | minor | `modules/ProfessionChoice.lua:135` | `[List]` shown, waiting for combat to end, option written |
| Skin picker | minor | `core/SkinSetup.lua:281` | `[Skin]` when held back; library `[Cfg]` when shown |
| Item tooltip lines | minor | `modules/Tooltip.lua:356` | `[Tooltip]` for the hook; the fill is untraced on purpose |
| Waypoints, links, Show in Professions | minor | `core/WaypointSetup.lua:229`, `modules/TreeNav.lua:86` | `[Waypoint]`, `[Nav]` |
| Alt+click on an item | minor | `modules/RecipeTree.lua:829` | `[Tree]` for the build, or the error |
| Bag update counted | minor | `modules/Counts.lua:42` | Untraced on purpose |
| Test mode on, off, refused, ended by combat | minor | `core/TradeCraft.lua:110` | `[Test]` |
| A shared event handler raises | minor | `core/TradeCraft.lua:58` | `[Init]`, naming the event and handler |

TradeCraft keeps no dated history, so it has no retention flow.

## The addon's debug lines

| Where | Tag |
|---|---|
| `core/Bus.lua:52` | `[Bus]` |
| `core/Database.lua:115` | `[Migrate]` |
| `core/TradeCraft.lua:58` | `[Init]` |
| `core/TradeCraft.lua:114`, `:120`, `:124`, `:137` | `[Test]` |
| `core/TradeCraft.lua:211`, `:215`, `:219` | `[Set]` |
| `core/SkinSetup.lua:289`, `:294` | `[Skin]` |
| `core/WaypointSetup.lua:192`, `:208`, `:234`, `:244` | `[Waypoint]` |
| `modules/Classify.lua:70`, `:71` | `[Data]` |
| `modules/Craftability.lua:244`, `modules/Holdings.lua:70`, `:77`, `:78` | `[Holdings]` |
| `modules/Known.lua:55`, `:65` | `[Known]` |
| `modules/MatsBar.lua:361`, `:363`, `:366` | `[Bar]` |
| `modules/ProfessionChoice.lua:81`, `:138`, `modules/ProfessionChooser.lua:260` | `[List]` |
| `modules/RecipeList.lua:1047`, `:1080`, `:1135`, `:1139`, `:1169`, `:1180`, `:1244`, `:1284`, `:1290` | `[List]` |
| `modules/ReagentBadges.lua:111`, `:357`, `:388`, `:419`, `:477`, `:483`, `:487` | `[Badges]` |
| `modules/RecipeTree.lua:499`, `:698`, `:705`, `:745`, `:752`, `:795`, `:829`, `modules/TreeView.lua:662`, `:667` | `[Tree]` |
| `modules/TreeNav.lua:86`, `:110`, `:137`, `:142` | `[Nav]` |
| `modules/Shopping.lua:102`, `:103`, `:104`, `:154`, `:162`, `:187`, `:193`, `:231`, `:253`, `:268`, `:327`, `:332`, `:343` | `[Shop]` |
| `modules/ShoppingWindow.lua:410`, `:415`, `:417`, `:422` | `[Shop]` |
| `modules/Tracker.lua:120`, `:171`, `:511`, `:528` | `[Track]` |
| `modules/Tooltip.lua:468` | `[Tooltip]` |

`docs/debug.md` says what each tag means.

## Lines the library writes for the addon

| Module | Tag | Turned on by |
|---|---|---|
| Slash | `[Cmd]` | `debug` at `settings/Slash.lua:143` |
| Options | `[Cfg]` | `debug` at `settings/OptionsSetup.lua:53` |
| Schema | `[Set]` | `debug` at `settings/Schema.lua:248` |
| Launcher | `[Launcher]` | `debug` and `debugAtEnable` at `core/LauncherSetup.lua:71` |
| Lifecycle | `[Lifecycle]` | `debug` at `core/LifecycleSetup.lua:72` |
| WaypointArrow | `[Waypoint]` | `debug` at `core/WaypointSetup.lua:192` |
| Recipes (index build) | `[Tooltip]` | `debug` at `modules/Tooltip.lua:559` |
| Toast | `[TOAST]` | `debug` at `modules/TrackerToast.lua:228` |
| DebugLog timers and long frames | `[TIMING]` | `NS.OpenTimer`, `core/DebugLogSetup.lua:18` |

## The diagnostics sections

| Section | What it prints |
|---|---|
| `identity`, `settings`, `skin`, `timing`, `rejected`, `coexisting` | as in the first bundle |
| `state` | tree, bar with what hides it, shopping list and tracker, or that they are released |
| `data` | ForeverDB, ForeverDB_Full and the recipe table |
| `caches` | sizes, then every shopping entry, tracked recipe and profession, cut at 40 |
| `integrations` | launcher, hooks, who draws the recipe rows, holdings source, and one probe line naming what is missing |
