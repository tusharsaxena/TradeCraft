# Performance — Ka0s TradeCraft

The harness is LibKa0s-Perf-1.0 (`core/PerfSetup.lua`), with captures in `TradeCraftPerfDB`.

## Buckets

| Bucket | Bracketed in | `within` | Measures |
|---|---|---|---|
| `tree` | `modules/TreeWindow.lua` `TW.Refresh` | — | one repaint of the Mats tree window |
| `bar` | `modules/MatsBar.lua` `MB.Refresh` | — | one rebuild of the mats bar |
| `bags` | `modules/Counts.lua`, the debounce timer's callback | — | one bag-generation bump: the cache cleared and `BAGS_CHANGED` sent, so every subscriber's recompute is inside it |
| `known` | `modules/Known.lua`, the debounce timer's callback | — | one known-recipe refresh: the open profession's learned list read and compared, and `KNOWN_CHANGED` sent when it changed |
| `rows` | `modules/RecipeList.lua` `RL:Repaint` | — | one pass over the recipe rows on screen (`ScrollBox:ForEachFrame`): each row's pip evaluated (memoized) and painted |
| `filter` | `modules/RecipeList.lua`, one slice of the Have mats pass | — | one slice of the filter's full pass: learned recipes evaluated until `C.RECIPE_LIST.SLICE_MS` (2 ms) is spent |
| `badges` | `modules/ReagentBadges.lua` `RB:Refresh` | — | one pass over the selected recipe's reagent slots: each Basic slot classified and its badge painted, the buttons re-anchored (the first one also holds the first-use ForeverDB load) |
| `tooltip` | `modules/Tooltip.lua`, one item tooltip fill (LibKa0s-TooltipBlock-1.0's `Guard` brackets it through the block's `perf`; the library-absent fallback brackets it with `NS.PerfBracket`) | — | one fill: the memo read or one build of the lines, the rows appended |
| `tracker` | `modules/Tracker.lua`, the `BAGS_CHANGED` / `KNOWN_CHANGED` handler | — | one re-check (`NS.Craft:Evaluate` per tracked recipe) and one repaint (a tree per tracked recipe) |

The plan names four buckets (its M8); `rows` and `filter` (M3), `badges` (M4), `tooltip` and
`tracker` (M7) are declared with the code they measure, because `tests/test_perf.lua`,
`tests/test_counts.lua`, `tests/test_known.lua`, `tests/test_recipe_list.lua`,
`tests/test_reagent_badges.lua`, `tests/test_tooltip.lua` and `tests/test_tracker.lua` hold every declared bucket to being
reached by a real bracket.

**Why the filter is sliced.** A full craftability pass over one profession costs about 15 ms (the M2
review), so the pips evaluate only the rows the ScrollBox lays out (memoized by `NS.Craft`), and the
Have mats count is a queue of AceTimer slices of at most 2 ms each, restarted (never stacked) by a
bag, known-recipe or data-source change.

Each bracket is the gated shape (performance-§2) and puts back the parent key it found, on its exit
and on an error (performance-§3):

```lua
local t0 = Perf.on and debugprofilestop()
if not t0 then return paint() end
local prev = PerfParent.key
PerfParent.key = "tree"
local ok, err = pcall(paint)
PerfParent.key = prev
Perf.Note("tree", debugprofilestop() - t0)
if not ok then error(err, 0) end
```

The offline scenarios are `tests/perf.lua` (outside the gate, performance-§9), recorded in each
automated-test bundle: `treeRefreshOff` / `treeRefreshOn` and `barRefreshOff` / `barRefreshOn`, each
on test mode's sample, and `settingsRead`. The Off rows are the zero-overhead evidence. **Compare
within one run.** The plan's M8 adds the bag storm, a four-level tree build and a 200-item bar
refresh.

## Capture

`/tc perf` prints the workflow. A capture holds the latch's `perf` hold: the addon stands down
through the same teardown as `disabled`, with no `/reload`, and feature verbs answer "Not available
during a performance capture." until it ends.

## Budget

Nothing polls per frame. The window draws only while it is open, the bar rebuilds on a settings
change, a test-mode edge and a combat edge. ForeverDB is never loaded by the scaffold. In-game
captures live in [perf-analysis/README.md](perf-analysis/README.md); none has been taken.
