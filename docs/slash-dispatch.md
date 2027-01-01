# Slash dispatch — Ka0s TradeCraft

`/tc` and `/tradecraft` reach one LibKa0s-Slash-1.0 dispatcher over `NS.COMMANDS`
(`settings/Slash.lua`). The bare command opens the settings panel; `options` is an alias of
`config`. The dispatcher's own refusals are `[Cmd]` lines in the debug console.

| Verb | Handler | While disabled |
|---|---|---|
| `help` | the library's help | answers |
| `config` | `NS.OpenOptionsPanel` | answers |
| `skin` | `NS.RunSkinVerb` → `O.SkinVerb` | refused (one line) |
| `show` / `hide` / `toggle` | `NS.RecipeTree.Show` / `Hide` / `Toggle`, the Recipe tree window in its placement (`show` remembers it open, `hide` closed: `char.treeOpen`) (the launcher's Show window and the key binding share `Toggle`) | refused |
| `tree` | `NS.RecipeTree.ShowItem`, the Recipe tree on an item, pinned (it stops following the selection) (the rest of the line is the item id) | refused |
| `bar` | `NS.MatsBar.Toggle` (`bar.enabled` through the seam; the launcher's Mats bar row) | refused |
| `shop` | `NS.Shopping.Verb`: the shopping window, beside the merchant with its matches when one is open, else the list alone (Buy stays a click) | refused |
| `track` | `NS.Tracker.Toggle`: the recipe tracker shown or hidden | refused |
| `lock` / `unlock` | `NS.SetByPath("locked", ...)` then the stored echo | refused |
| `test` | `NS.ToggleTestMode` | refused |
| `enable` / `disable` | `NS.SetByPath("enabled", ...)` then the echo | answers |
| `list` / `get` / `set` / `reset` | the library's schema CLI | answers |
| `resetall` | the confirmation popup, then the profile reset | answers |
| `debug` | `DebugVerb` (`diagnostics`, `on`, `off`), else the console toggle | answers |
| `probe` | `NS.Probe.Run` | refused |
| `diagnostics` | `NS.DebugLog:RunDiagnostics` | answers |
| `perf` | `NS.Perf.OnCommand` | answers |
| `version` | the library's version line | answers |

Under the `perf` hold alone, every feature verb (each one the table marks refused) answers "Not
available during a performance capture." on one line and reaches no handler (slash-commands-§7): the
dispatcher's own gate, the descriptor's `isPerfHeld` (LibKa0s-Slash-1.0 24, from v1.129.0), whose
line `NS.Slash:PerfHeldLine()` is also what `NS.StoodDownRefusal` prints for the key binding and the
launcher. Before it, `lock`, `unlock`, `track`, `shop`, `hide` and `probe` ran under the hold
(`unlock` wrote the profile); `disabled 7b` pins every verb. On a library-absent load the host's minimal router answers, and `enable` /
`disable` still write through the schema's `writeThrough` list.
