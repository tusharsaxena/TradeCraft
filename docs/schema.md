# Schema — Ka0s TradeCraft

## SavedVariables

Exactly two (savedvariables-§4, toc-file-§2):

- `TradeCraftDB` — AceDB-3.0, defaults from `defaults/Profile.lua`.
- `TradeCraftPerfDB` — LibKa0s-Perf-1.0's capture ring, outside the profile tree (performance-§5).

Nothing is read from any other addon's SavedVariables (library-stack-§6).

## Shape and defaults

```
TradeCraftDB
  global
    schemaVersion = 0            -- default 0; the runner raises it to NS.SCHEMA_VERSION (1)
    minimap = { hide = false }   -- LibDBIcon's own table (launcher-§3); LibDBIcon adds minimapPos
  char
    known = {}                   -- the learned-recipe cache (modules/Known.lua):
                                 --   known[parentSkillLineID][spellID] = true, replaced whole per
                                 --   profession by a refresh of this character's own open profession
    shopping = {}                -- the shopping list (modules/Shopping.lua):
                                 --   { { itemID, n, for = { recipeID, ... } } }, vendor mats only
    tracked = {}                 -- the tracked recipes (modules/Tracker.lua): { { recipeID, qty, done } },
                                 --   done set on the edge into craftable (the one toast), cleared below it
    trackerLocked = false        -- the tracker's lock (its header's lock mark)
                                 -- drag-only, no default: trackerPoint
  profiles.<name>
    enabled    = true            -- Enable Ka0s TradeCraft; /tc enable, /tc disable
    visibility = "always"        -- when the mats bar shows: always, inCombat, outOfCombat, never
    scale      = 1               -- the mats bar's scale (0.5 .. 2)
    alpha      = 1               -- the mats bar's opacity (0 .. 1)
    locked     = true            -- the mats bar's lock; /tc lock, /tc unlock
    list    = { pips = true, filterMode = "dim" }
    tree    = { dock = true, depth = 4, fullDB = "tree", showPredicted = true, altClick = true,
                -- drag-only, no default: point }
    bar     = { enabled = true, layout = "bar", orientation = "horizontal", iconSize = 46,
                spacing = 4, labels = true, counts = true, flyout = "hover", gridSort = "count",
                order = { "Herb", "Ore", "Bar", "Stone", "Cloth", "Leather", "Meat", "Fish",
                          "Egg", "Spice", "Elemental", "Enchant", "Parts", "Other" },
                hidden = {},          -- itemID = true
                -- drag-only, no default: point }
    tooltip = { enabled = true, shiftDetail = true }
    shop    = { autoOpen = true }
    tracker = { toast = true }
    skin    = { source = "ka0s", skin = <the library's Forever default>, ignorePanel = true,
                ignoreFonts = false, font = "", texture = "", outline = "hud", pickerSeen = false }
```

Session-only rows (never stored): `state.testMode`, `state.debugConsole`. The Have mats filter's
on/off (`NS.State.listFilter`, the chip on the Professions window) is session state too, and no row:
a view toggle on Blizzard's list, off at every login and while stood down. The docked Mats tree's
collapse (its tab, `modules/TreePanel.lua`) and each tree's qty stepper and folds are session state
too, and no rows: open and at 1 at every login (the plan's M5). So are the tree's item requests
(`modules/TreeModel.lua`: the ids asked for and the ids whose load failed, cleared on stand-down).
The shopping window's unticked rows (cleared when it closes), the tracker's "put away" (the close
mark and `/tc track`) and the waypoint arrow's target and drag (LibKa0s-WaypointArrow-1.0 holds them
for the session; it stores nothing here) are session state too, and no rows. The minimap row's path is
`global.minimap.shown`, stored inverted onto LibDBIcon's `global.minimap.hide` and exempt from every
reset (launcher-§3).

## Writers

Every control write goes through `NS.SetByPath` (architecture-§5). Two keys are drag-only state no
control sets, each with one named writer: `tree.point` (modules/TreeWindow.lua's title-bar drag) and
`bar.point` (modules/MatsBar.lua's drag, cleared by Master controls' Reset position); a third,
per character, is `char.trackerPoint` (modules/Tracker.lua's header drag). `bar.order` and
`bar.hidden` are `map` rows (a table written whole through the seam, never drawn by the flow
engine): `NS.MatsBar.MoveCategory` writes the order from the Mats bar page's up/down list, and
`NS.MatsBar.HideItem` / `UnhideItem` write the hidden list from a slot's Alt+click and the page's
Hidden mats list. The order's check takes every category key once; the hidden list's takes item ids
mapped to `true`. A stored order missing keys (hand-edited) still lists every category: the bar
appends the missing ones in the default order. `char.known` is
a cache, not a setting: modules/Known.lua's `Refresh` is its one writer, it is never reset by a
profile reset (it is per character, not per profile), and nothing is written from a linked or guild
profession view. `char.shopping` and `char.tracked` are per-character lists, not settings: modules/
Shopping.lua (`Add` on `SHOP_ADD`, `Remove`, `Clear`, `Bought` after the shopping window's Buy click)
and modules/Tracker.lua (`Add` on `TRACK_ADD`, `Remove`, and `done` from its re-check) are their one
writers each, and a profile reset leaves them. `char.trackerLocked` is written by the tracker's lock
mark (`NS.Tracker.SetLocked`). The tooltip, shopping and tracker rows (`tooltip.*`, `shop.autoOpen`,
`tracker.toast`) were declared by the scaffold and are read from the plan's M7.

## Deferred rows

None. The two rows the scaffold left to the plan's M6, `bar.order` and `bar.hidden`, arrived with
it, new keys with defaults, so no stored shape changed and no migration step was needed. The
design's §8 lists the hidden items under `char`; the plan's M6 interface stores them in the profile
(`profile.bar.hidden`), beside the order, so a profile switch carries the bar's whole look. The pip colors, once a third, were ruled at M3 to be
skin owner tokens (`tc.pipFull` / `tc.pipFullBg`, `tc.pipPartial` / `tc.pipPartialBg`, `tc.pipSub` /
`tc.pipSubBg`, `tc.dim`; `core/SkinSetup.lua`), so each skin draws them in its own palette and no
color row or class-color companion is stored. The reagent badges' colors (the plan's M4) follow the
same ruling: `tc.badgeGathered`, `tc.badgeVendor` and `tc.badgeCrafted` are skin owner tokens, and
the badges add no row.

## Migrations

`core/Database.lua`'s runner, one step today (0 → 1, a no-op). A step is idempotent against a fresh
default profile (savedvariables-§1). `char.known` arrived with the plan's M2 as a new table with an
empty default, so no stored shape changed and no step was needed. `char.shopping`, `char.tracked` and
`char.trackerLocked` arrived with the plan's M7 the same way: new keys with defaults, no step.
