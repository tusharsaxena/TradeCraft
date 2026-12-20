# Performance — Ka0s TradeCraft

The harness is LibKa0s-Perf-1.0 (`core/PerfSetup.lua`), with captures in `TradeCraftPerfDB`. Its
panel is titled `TradeCraft - Perf` (owner ruling 7: the short brand and `L["Perf"]` through the
windows' `"%s - %s"` key, with the library's `" — Perf Run"` suffix set empty through the
descriptor's `L.PANEL_TITLE_SUFFIX`).

## Buckets

| Bucket | Bracketed in | `within` | Measures |
|---|---|---|---|
| `tree` | `modules/TreeView.lua` `View:Refresh` (and `ShowNode`, test mode's sample), for the Recipe tree in either placement, docked or floating (`modules/RecipeTree.lua`; the mat view included, and v0.2.0's used-in window until round 3 R4 retired it) | — | one rebuild of a tree's model and roll-up and its repaint, the recipe card's paint included (v0.2.0's M5: `NS.TreeCard.Paint` runs inside the Recipe tree's refresh, no key of its own) |
| `bar` | `modules/MatsBar.lua` `MB.Refresh` and `MB.OnBagsChanged` | — | one rebuild of the mats bar, or on a bag change one rescan whose model kept the bar's shape, so only the counts are rewritten (or nothing, when they did not move either) |
| `bags` | `modules/Counts.lua`, the debounce timer's callback | — | one bag-generation bump: the cache cleared and `BAGS_CHANGED` sent, so every subscriber's recompute is inside it |
| `known` | `modules/Known.lua`, the debounce timer's callback | — | one known-recipe refresh: the open profession's learned list read and compared, and `KNOWN_CHANGED` sent when it changed |
| `rows` | `modules/RecipeList.lua` `RL:Repaint` | — | one pass over the recipe rows on screen (`ScrollBox:ForEachFrame`): each row's pip evaluated (memoized) and painted |
| `filter` | `modules/RecipeList.lua`, one slice of the Have mats pass | — | one slice of the filter's full pass: learned recipes evaluated until `C.RECIPE_LIST.SLICE_MS` (2 ms) is spent |
| `badges` | `modules/ReagentBadges.lua` `RB:Refresh` | — | one pass over the selected recipe's reagent slots: each Basic slot classified and its badge painted, the buttons re-anchored (the first one also holds the first-use ForeverDB load) |
| `tooltip` | `modules/Tooltip.lua`, one item tooltip fill (LibKa0s-TooltipBlock-1.0's `Guard` brackets it through the block's `perf`; the library-absent fallback brackets it with `NS.PerfBracket`) | — | one fill: the memo read or one build of the lines, the rows appended |
| `tracker` | `modules/Tracker.lua`, the `BAGS_CHANGED` / `KNOWN_CHANGED` handler | — | one re-check (`NS.Craft:Possible` per tracked recipe) and one repaint (a tree per tracked recipe) |
| `shop` | `modules/Shopping.lua`, the `BAGS_CHANGED` reconcile, the `MERCHANT_SHOW` auto-open and the coalesced `MERCHANT_UPDATE` pass | — | one reconcile of the list against the bags, or one match against the merchant's slots and the window's repaint |

The plan names four buckets (its M8); `rows` and `filter` (M3), `badges` (M4), `tooltip` and
`tracker` (M7) and `shop` (M8's audit: the shopping list was the one M2-M7 hot path outside every
bucket) are declared with the code they measure, because `tests/test_perf.lua`,
`tests/test_counts.lua`, `tests/test_known.lua`, `tests/test_recipe_list.lua`,
`tests/test_reagent_badges.lua`, `tests/test_tooltip.lua` and `tests/test_tracker.lua` hold every declared bucket to being
reached by a real bracket.

**Why the filter is sliced.** A full craftability pass over one profession costs about 15 ms (the M2
review), so the pips evaluate only the rows the ScrollBox lays out (memoized by `NS.Craft`), and the
Have mats count is a queue of AceTimer slices of at most 2 ms each, restarted (never stacked) by a
bag, known-recipe or data-source change.

Every module brackets through the one `NS.PerfBracket(key, fn)` (`core/PerfSetup.lua`), the gated
shape (performance-§2) that puts back the parent key it found, on its exit and on an error, and
hands that key to `Note` as the observed parent (`false` at top level; performance-§3):

```lua
local t0 = Perf.on and debugprofilestop()
if not t0 then return fn() end
local prev = PerfParent.key
PerfParent.key = key
local ok, err = pcall(fn)
PerfParent.key = prev
Perf.Note(key, debugprofilestop() - t0, prev)
if not ok then error(err, 0) end
```

**The body is built once.** Every call site hands `NS.PerfBracket` a function made at load, never a
`function() ... end` written at the call, so the capture off allocates nothing: a body that needs
arguments reads them from file-level upvalues set just before the call and put back after it (the
recipe list's `repaintRows`, the badges' `paintBody`, the tree view's `inTree`, the tooltip's
`fillBody`; 2026-12-08 TC-33).

**Nesting, observed.** `BAGS_CHANGED` is sent inside the `bags` bump, so `bar`, `rows`, `filter`
restarts, `tracker` and `shop` run inside `bags` on a bag change and at top level on their other
triggers. None declares a `within` (the work is mixed, not always nested); the record carries each
observed parent, and the report says "observed inside bags and at top level". Do not sum `bags` and
its subscribers.

**Hot paths covered (the M8 audit).** The data core (`bags`, `known`), the recipe list (`rows`,
`filter`), the reagent badges (`badges`), the Recipe tree in either placement (`tree`, through
`NS.TreeView`), the mats bar (`bar`), the tooltip (`tooltip`), the tracker (`tracker`) and the
shopping list (`shop`). Not bracketed, by design: the classification, craftability, recipe facts and
tree model (they run inside the brackets above), the flyout's open (a hover), the shopping window's
Buy and the waypoint's pick (a click each).

The offline scenarios are `tests/perf.lua` (outside the gate, performance-§9), recorded in each
automated-test bundle, each Off and On on an instance of its own. Each state gets one untimed call
before it is timed, so neither row pays the instance's one-time costs (frames, pools, item caches,
the first bag scan), and the order alternates scenario by scenario:

| Scenario | One iteration |
|---|---|
| `treeRefresh`, `barRefresh` | one repaint of the Recipe tree window (`NS.RecipeTree.Refresh`) and of the mats bar, on test mode's sample |
| `bagStorm` | 20 `BAG_UPDATE_DELAYED`, then the one debounced bump and every `BAGS_CHANGED` subscriber (the bar over 200 held mats, a tracked recipe, the shopping list) |
| `treeBuild4` | one rebuild of a Recipe tree four sub-recipe levels deep (the depth cap) |
| `barRefresh200` | one bag bump under the mats bar's grid over 200 held items in fourteen categories; the bags do not change between bumps, so since PF-TC-01 it measures the rescan with the relayout skipped |
| `barRelayout200` | one full rebuild of that same grid (`NS.MatsBar.Refresh`: every slot laid and painted), the relayout `barRefresh200` no longer reaches, so a regression in the grid's layout or paint at scale still shows offline |
| `tooltipRefill` | five refills of one item tooltip: the memo hit, the mark and the rows |
| `haveMatsPass` | one Have mats full pass over 200 learned recipes, run to its end |
| `rows`, `rowsHoldings` | one repaint of 200 recipe-list rows through the ScrollBox's initializer, `list.pips` on: `rows` with no data addon, `rowsHoldings` with a Loot History fake whose bank and alt hold every reagent, so each row's owned-crafts hint (`RL.Owned`, `Craft:Owned`, `Holdings.Where`) runs on a warm memo |
| `rowsHoldingsMiss` | `rowsHoldings` with one holdings bump before each repaint, so `Craft:Owned` misses its memo on every row (the bump's own `HOLDINGS_CHANGED` subscribers included) |
| `rowsFdb`, `rowsFdbMiss` | `rows` with the ForeverDB fake loaded and every reagent sold by two vendors, so each row's profit (`NS.RecipeCard.Profit`) prices its reagents through `Classify:Sources` and `RankVendors`: `rowsFdb` on the profit memo, warm; `rowsFdbMiss` with the memo dropped before each repaint, so every row re-prices (the cost the memo saves) |
| `recipeIndexBuild` | LibKa0s-Recipes-1.0's lazy index build over WoW Forever's real recipe table (some 2,500 recipes), the one-time cost the tooltip's warm or the first lookup pays; no bracket wraps it, so it runs once, not Off and On |
| `bracketOff`, `bracketAbsent` | the zero-overhead pin: an empty function through `NS.PerfBracket` with the capture off against the bare call; the run exits 1 when the bracket allocates more |
| `settingsRead` | one `NS.GetSetting` |

**Compare within one run.** `--iters n` runs every scenario n times; `tests/test_perf.lua` runs it
once with `--iters 1` inside the gate, as a smoke of the runner and the pin, never as a timing.

**Frame budgets (performance-§13).** Before that table, `tests/perf.lua` runs `tests/perf_budgets.lua`:
36 checks through the kit's `tests/_kit/perf_budget.lua`, each printing one `budget:` line, and the run
exits 1 when any is over. Wall clock (the largest iteration, or the largest step) is held to the owner's
budgets times the kit's machine factor of 2: a first open 50 ms, a transition, a repaint or any other
frame 16 ms, one step of stepped work 5 ms. The deterministic figures are held strictly to the file's
`CEIL` rows, the largest of fifteen runs plus about 2%: bytes allocated (gross, the collector
stopped), client API calls, frames created, and per check the rows painted, ForeverDB loads, AceGUI
widgets or report lines. The budgets run first on the fresh Lua state and never take `--iters`, because
a check's bytes depend on what the one state ran before it (compiled chunks and interned strings are
shared by every instance).

| Surface | Checks |
|---|---|
| Recipe tree | `treeFirstOpen` (frame, chrome, panes and the first root over a five-deep chain), `treeRepaint`, `treeHide`, `treeReopen`, `treeSelect` (a reagent and the root in turn), `treeUsedInTab` (a reagent 150 recipes use) and `treeSourcesTab`, `treeNodeFold`, `treeQty`, `treeDetailsFold`, `treeFloat`, `treeDock`, `treeMinimize`, `treeMatView`, `treeBagRebuild` (the rebuild a bag change makes while it is open) |
| Shopping list | `shopAddFirst` (the first add), `shopFirstOpen` (on `MERCHANT_SHOW`), `shopRepaint`, `shopReopen` |
| Tracker | `trackerFirstOpen` (the first Track builds the HUD), `trackerAdd`, `trackerRecheck11` (a bag change with 11 recipes tracked), `trackerRepaint`, `trackerBandFold` |
| Chooser, mats bar | `chooserFirstOpen`; `flyoutFirstOpen`, `flyoutReopen`, `barRelayout200` (the grid over 200 held items) |
| Settings | the Mats bar page's two host-built tabs: `settingsItemsFirst` (first draw), `settingsOrderTab`, `settingsItemsTab` |
| Reports, test mode | `reportDiagnostics` (`/tc diagnostics`, which walks the saved variables), `reportProbe` (`/tc probe`); `testModeStart` (`/tc test`; there is no simulator) |
| Stepped, index | `haveMatsPass` (the Have mats pass, a slice a frame, on a clock that reads 0.1 ms more at every client call, so the slice count is the same on every run); `recipeIndexWarm` (the recipe index build, one call: the idle slot's warm since STEP + IDLE) |

The perf-loads run's fixes (Ka0sAddonsCommonTasks `docs/2026-12-19-PERF_LOADS_WINDOWS/`, step 3,
PL-R-TradeCraft), before and after, ForeverDB mocked:

| Item | Check | Before | After |
|---|---|---|---|
| SCHED | `treeFirstOpen` | 2 ForeverDB loads in the open's frame (the base and Full stacked; in game estimated 0.5-1.5 s) | 0: the open asks, and the scheduler loads each in a later frame of its own |
| SCHED | `shopAddFirst` | 1 load in the click's frame, about 20,600 bytes | 0: the add is queued and lands a frame after the load; 1,468 bytes |
| STEP + IDLE | the recipe index warm | the stand-up's next timer, the frame after login (6.9 ms, 1.1 MB offline) | LibKa0s-Stepper-1.0's idle slot, a few seconds after the loading screen, out of combat (still one call: see the deviations below) |
| CACHE | `trackerRecheck11` | 148 API calls, about 158,600 bytes (a full relayout) | 44 calls, 119,441 bytes (the shape kept, lines repainted in place) |
| CACHE | `trackerRepaint` | 104 calls, about 110,000 bytes | 0 calls, 3,931 bytes (the memo answers, nothing moved) |
| MEASURE | the tree, shopping list and tracker opens | no in-game timing | one TIMING line each in `/tc debug`, the diagnostics' timing section, the long-frame watch |

The scenarios fire the loading screen before the tree's and the tracker's first opens, as the client
does, so the idle work (the base load and the index warm) is out of those opens' frames.
`testModeStart` measures about 16 ms offline (163 frames on its first start) and
`reportDiagnostics` writes 110 lines in one frame, over the library's `REPORT_SYNC_LINES` (100): see
the deviations below. The console sets `stepReports = true` (core/DebugLogSetup.lua), so a `D:Report`
past 100 lines (a long `/tc probe`) fills a step a frame, and the stand-down calls `D:CancelReport()`.

## Deviations from the perf-loads fix list

Items of Ka0sAddonsCommonTasks `docs/2026-12-19-PERF_LOADS_WINDOWS/01_AUDIT.md` section 5 that could
not be finished in this addon, each with its reason (performance-§13/§14):

| Item | What is left | Why | Re-check trigger |
|---|---|---|---|
| Report verbs (S-1) | `/tc diagnostics` writes its 110 to 112 lines in the verb's frame (`reportDiagnostics`, within the 16 ms frame budget offline). | LibKa0s-DebugLog-1.0's `RunDiagnostics` (v1.137.0) appends the whole report in the caller's frame whatever `stepReports` says; only `D:Report` fills in steps. The addon cannot step it without patching `libs/`. | A LibKa0s release whose `RunDiagnostics` honors `stepReports`: nothing to change here, the descriptor already sets it. |
| STEP + IDLE (audit row 4, X-4) | The recipe index build is still one call: about 6.9 ms and 1.1 MB offline (`recipeIndexWarm`), estimated 10-20 ms in the client. It now runs in LibKa0s-Stepper-1.0's idle slot (`WhenIdle`: a few seconds after the loading screen, out of combat, never in a load's frame, once a session), no longer on the stand-up's next timer. | LibKa0s-Recipes-1.0 (v1.137.0, `docs/api/Recipes/version-2.1.1-docs.md`) has no stepped build: its index is built whole by the first lookup, so no host can cut it into 5 ms steps without patching `libs/`, which this repo never does. X-4 names it library work (PL-LK-147 measured it, and no stepped `PrepareIndexes` was added to Recipes). | A LibKa0s release with a stepped Recipes index build: drive it from the same idle job through `lib.Stepper`. |

## Data addons

What the two optional data addons cost (clients-§11, performance-§14). TradeCraft never loads either
itself: LibKa0s-ForeverDB-1.0's load scheduler does, never in combat, never in the frame of an open,
a hover, a key or a tooltip, and never in the login, loading-screen or combat's-end frame.
`Classify.Schedule` asks at every stand-up for the idle load (`ScheduleLoad{ moment = "idle", full =
"use" }`) and withdraws the wish at the stand-down. `Classify:RequestSources` asks for the next safe
frame where the player asked for sources: the tree, the badges, the shopping list's add. Each load's
ms and MB are in `/tc diagnostics` (the library's `ForeverDB load:` line), and
`modules/Classify.lua` sends one `FDB_LOADED` a frame after every load it asked for.

| Addon | Size on disk | When it loads | Memory added |
|---|---|---|---|
| ForeverDB | about 17.5 MB (the perf-loads audit, 2026-12-19; an installed copy reads 18 MB) | idle, about five seconds after the loading screen, once a session, shared with every addon; sooner, on the next safe frame, when a recipe is shown, the Recipe tree opens on a root or a shopping-list add is made first | the owner measured about 128 MB in 0.5 s (2026-12-18); `/tc diagnostics` reads it per session |
| ForeverDB_Full | about 34 MB of Lua in 7 files (the perf-loads audit, 2026-12-19; an installed copy reads 34 MB) | asked for by the first Recipe tree opened on a root, loaded on a later frame than the base's and the open's; `tree.fullDB = "never"` keeps it unloaded for good | the library's docs give about 210 MB in 0.85 s (2026-12-18); `/tc diagnostics` reads it per session |

Both sizes are the perf-loads audit's (Ka0sAddonsCommonTasks
`docs/2026-12-19-PERF_LOADS_WINDOWS/inputs/audit/TradeCraft.md`), which an installed copy matches
(`du`, 2026-12-20); the earlier 12 MB and 20 MB figures were low. Every lookup answers from the base rows while Full is not loaded, so no feature needs it.

## Capture

`/tc perf` prints the workflow. A capture holds the latch's `perf` hold: the addon stands down
through the same teardown as `disabled`, with no `/reload`, and feature verbs answer "Not available
during a performance capture." until it ends.

## Budget

Nothing polls per frame but one throttled read: the recipe row tooltip's hover poll (2026-12-13
TC-37), an OnUpdate that does its work only every `C.RECIPE_LIST.HOVER_POLL` (0.05 s), reading
`IsMouseOver` on the list's decorated rows (a few dozen) and `GetMouseFoci` once for a row the
pointer is over, armed only while the Professions recipe
list shows and the addon stands up, so a closed window costs nothing. Every recompute hangs off an edge: the bag generation (one debounced
`BAGS_CHANGED` per burst of `BAG_UPDATE_DELAYED`), a learned-recipe change, a setting, a test-mode or
combat edge, a selected recipe, a merchant visit or a tooltip fill (memoized). A tree draws only while
it is open, the recipe list's rows and Have mats pass run only while the list is shown, and the
tooltip in combat keeps to its cheap lines. ForeverDB is loaded at most twice a session, by the
library's scheduler, each out of combat and in a frame of its own: the base idle after the loading
screen (or on the next safe frame after a recipe, a tree or an add asked first), ForeverDB_Full
after the first tree opened asked for it (unless `tree.fullDB` is "never"). A tooltip hover never
loads it. The recipe index is warmed in the idle slot, and the tracker repaints in place when its
shape is unchanged (*Data addons* above, *Frame budgets*). In-game captures live in
[perf-analysis/README.md](perf-analysis/README.md); none has been taken.
