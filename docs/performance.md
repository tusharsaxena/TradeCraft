# Performance — Ka0s TradeCraft

The harness is LibKa0s-Perf-1.0 (`core/PerfSetup.lua`), with captures in `TradeCraftPerfDB`.

## Buckets

| Bucket | Bracketed in | `within` | Measures |
|---|---|---|---|
| `tree` | `modules/TreeWindow.lua` `TW.Refresh` | — | one repaint of the Mats tree window |
| `bar` | `modules/MatsBar.lua` `MB.Refresh` | — | one rebuild of the mats bar |
| `bags` | `modules/Counts.lua`, the debounce timer's callback | — | one bag-generation bump: the cache cleared and `BAGS_CHANGED` sent, so every subscriber's recompute is inside it |
| `known` | `modules/Known.lua`, the debounce timer's callback | — | one known-recipe refresh: the open profession's learned list read and compared, and `KNOWN_CHANGED` sent when it changed |

The plan names four buckets (its M8); `rows` (one recipe-list pip pass, M3) is declared with the
code it measures, because `tests/test_perf.lua`, `tests/test_counts.lua` and `tests/test_known.lua` hold every declared
bucket to being reached by a real bracket.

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
