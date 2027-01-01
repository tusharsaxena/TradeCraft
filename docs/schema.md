# Schema — Ka0s TradeCraft

## SavedVariables

Exactly two (savedvariables-§4, toc-file-§2):

- `TradeCraftDB` — AceDB-3.0, defaults from `defaults/Profile.lua`.
- `TradeCraftPerfDB` — LibKa0s-Perf-1.0's capture ring, outside the profile tree (performance-§5).

Of other addons' SavedVariables, TradeCraft touches two keys of EllesmereUI's alone:
`EllesmereUIDB.reskinProfessions`, read, and `EllesmereUIDB.professionTabs`, read and written from
`profession.owner` (`core/Compat.lua`; a register row for library-stack-§6 in
[ARCHITECTURE.md](ARCHITECTURE.md)).

## Shape and defaults

```
TradeCraftDB
  global
    schemaVersion = 0            -- default 0; the runner raises it to NS.SCHEMA_VERSION (7)
    minimap = { hide = false }   -- LibDBIcon's own table (launcher-§3); LibDBIcon adds minimapPos
  char
    known = {}                   -- the learned-recipe cache (modules/Known.lua):
                                 --   known[parentSkillLineID][spellID] = true, replaced whole per
                                 --   profession by a refresh of this character's own open profession
    shopping = {}                -- the shopping list (modules/Shopping.lua):
                                 --   { { itemID, need, n, bagsN, for = { recipeID, ... } } }, vendor
                                 --   mats only: need summed over every add, n = need less the bags
                                 --   (and the bank and alts while counted: shown when > 0), bagsN =
                                 --   need less the bags alone (the entry leaves when it falls to 0)
    tracked = {}                 -- the tracked recipes (modules/Tracker.lua): { { recipeID, qty, done } },
                                 --   done set on the edge into craftable (the one toast), cleared below it
    treeFolded = false           -- the Recipe tree's right pane folded away (round 3 R2): a bool
                                 --   row with skipRender, written through NS.SetByPath by the fold
                                 --   mark (modules/RecipeTree.lua, its one writer)
    trackerOpen = true           -- whether the tracker shows while something is tracked (round 5): a
                                 --   bool row with skipRender, written through NS.SetByPath by
                                 --   modules/Tracker.lua alone (its close mark false; the Recipe
                                 --   tree's tracker mark, /tc track and a new Track true)
    treeOpen = true              -- whether the Recipe tree comes back with the Professions window
                                 --   (round 5d): a bool row with skipRender, written through
                                 --   NS.SetByPath by modules/RecipeTree.lua alone (a close the
                                 --   player makes false, a show the player asks for true)
                                 -- drag-only, no default: trackerPoint, shopPoint (round 5)
  profiles.<name>
    enabled    = true            -- Enable Ka0s TradeCraft; /tc enable, /tc disable
    visibility = "always"        -- when the mats bar shows: always, inCombat, outOfCombat, never
    scale      = 1               -- the mats bar's scale (0.5 .. 2)
    alpha      = 1               -- the mats bar's opacity (0 .. 1)
    locked     = true            -- the mats bar's lock; /tc lock, /tc unlock
    announceLoad = true          -- Announce load-time indexing in chat (General > Master controls,
                                 --   the host's extra row; core/AnnounceSetup.lua)
    list    = { pips = true,     -- the mats pip on each recipe row
                profit = true,   -- the profit at a row's right; needs the pips (D-4)
                diffColors = true,   -- the name in its difficulty color; needs the pips (D-4)
                filterMode = "dim",
                badges = true,       -- the source badge on each reagent of the Professions window (D-5)
                elsewhere = true }   -- count the bank and alts through Ka0s Loot History or Syndicator
                                     --   (modules/Holdings.lua, issues #1 and #3); nothing without one
    profession = { owner = "ask" }  -- who styles the recipe rows beside EllesmereUI's profession restyle
                                     --   (R9-TC4, modules/ProfessionChoice.lua): ask, tradecraft or
                                     --   ellesmere; written back to EllesmereUIDB.professionTabs (the one
                                     --   key of another addon's store TradeCraft writes) at a pick, each
                                     --   login, enable and profile change, never while disabled
    tree    = { dock = true, depth = 4, fullDB = "tree", showPredicted = true, altClick = true,
                open = true,     -- whether the tree docks with every show of the Professions window:
                                 --   a drawn bool row on the Recipe Tree page (round 5); no close
                                 --   writes it (a close is char.treeOpen)
                locked = false,  -- the Recipe tree's lock: a drawn bool row on the Recipe Tree page;
                                 --   the lock mark and the row write it
                minimized = false,  -- MIN-TC: the floating tree folded to its title bar; a bool row
                                 --   with skipRender, written by the minimize mark (RT.Minimize)
                scale = 1,       -- the window's own size (0.5 .. 2; the settings review, D-1)
                -- drag-only, no default: point (the floating placement's drop point); the retired
                --   used-in window's matsPoint is dropped by the 2 -> 3 step (round 3 R4) }
    bar     = { -- General tab (enabled, unheaded) and Layout tab, Bar (the window redo's R5; the settings
                --   rework's General tab; scale is the Master controls' `scale`)
                enabled = true, layout = "bar",
                grow = "right",       -- right, left, up, down (v0.2.0's orientation, migrated)
                wrapAfter = 0,        -- buttons in a line before it wraps; 0 never wraps
                wrapGrow = "down",    -- across grow: down or up, or right or left (one along it reads as the first across)
                iconSize = 46, spacing = 4, padding = 4, gridSort = "count",
                -- Layout tab, Flyout
                flyout = "hover",     -- hover or click
                flyGrow = "auto",     -- auto (away from the nearer screen edge), up, down, left, right
                flyColumnMax = 6, flyCols = 4,   -- one column up to 6, then rows of 4
                flySort = "count",    -- count (biggest stack), name, quality
                flyScale = 1, flyGap = 4, flyCloseDelay = 0.3,   -- seconds
                -- Look tab, Backdrop and border; fadeAlpha, show and combatAlpha are General > Visibility
                --   (opacity is the Master controls' `alpha`)
                backdrop = true, backdropColor = { 0, 0, 0, 0.5 },   -- { r, g, b, a }, Ka0s Default's bar.bg
                backdropColorClassColor = false, -- true: the player's class color, the swatch's alpha kept (options-ui-§17)
                backdropColorFromSkin = true,   -- true: draw the skin's bar.bg, not the swatch (skinning-§6)
                border = true, borderColor = { 0, 0, 0, 1 },         -- Ka0s Default's bar.border
                borderColorClassColor = false,  -- true: the player's class color, the swatch's alpha kept
                borderColorFromSkin = true,     -- true: draw the skin's bar.border
                borderSize = 0,       -- pixels; 0 follows the skin's bar border (a real style wins over border)
                header = true,        -- the title strip with the Character | Account switch (TradeCraft#7)
                -- Look tab, Flyout (the look design, ML-03): off, the flyout shares the bar's backdrop
                --   and border; on, the bar.fly* block below draws (the same shape, every default the bar's)
                flyOwnLook = false,
                flyBackdrop = true, flyBackdropColor = { 0, 0, 0, 0.5 },
                flyBackdropColorClassColor = false, flyBackdropColorFromSkin = true,
                flyBorder = true, flyBorderColor = { 0, 0, 0, 1 },
                flyBorderColorClassColor = false, flyBorderColorFromSkin = true,
                flyBorderSize = 0,    -- 0 follows the skin's bar border, as borderSize
                fadeAlpha = 1,        -- alpha while not hovered and no flyout open; 1 does not fade
                show = "always",      -- always, nocombat, hover (with the Master controls' visibility)
                combatAlpha = 1,      -- alpha in combat
                -- Look tab, Slots
                slotBorder = "skin",  -- the edge's color source: skin (the Border block's color), quality, category
                -- the shared slot look (ML-02): O.BorderGroup over bar.slot*, every slot alike
                slotBorderStyle = "Solid", slotBorderSize = 0,     -- a LibSharedMedia border; 0 = the skin's 1 px
                slotBorderColor = { 0, 0, 0, 1 }, slotUseClassColorBorder = false,
                slotBorderStyleFromSkin = true, slotBorderColorFromSkin = true,   -- the skin's icon edge
                -- O.ColorPair: the fill behind each icon; the skin's tc.matsSlotBg is clear, so none
                slotBg = { 0, 0, 0, 0.5 }, slotBgClassColor = false, slotBgFromSkin = true,
                iconZoom = 8,         -- percent off each side, 8 to 25 (8 is the library's ICON_CROP)
                -- Counts and names tab, unheaded
                counts = true,        -- Show counts: governs both numbers
                awayGray = false,     -- Gray a 0 held only elsewhere (MS-01): the tc.matsAway gray on
                                      --   an away mat's 0; off, the count's own color (the icon is
                                      --   darkened either way)
                -- Counts and names tab, Bags count (ML-01): O.FontGroup over bar.count*, then its place
                countFont = "Ka0s Prototype", countFontSize = 12, countFontColor = { 1, 1, 1, 1 },
                countUseClassColorFont = false, countFontFlags = "@skin", countFontShadow = false,
                countFontFromSkin = true, countFontColorFromSkin = true, countFontShadowFromSkin = true,
                countPoint = "BOTTOMRIGHT",  -- BOTTOMRIGHT, BOTTOMLEFT, TOPRIGHT, TOPLEFT, CENTER
                countX = 0, countY = 0,      -- px nudge, -20 to 20, on top of the 2 px inset
                                             --   (under totalPoint "stack" it moves the pair)
                -- Counts and names tab, Account total (ML-01): the same block over bar.total*, size 10
                totalFont = "Ka0s Prototype", totalFontSize = 10, totalFontColor = { 1, 1, 1, 1 },
                totalUseClassColorFont = false, totalFontFlags = "@skin", totalFontShadow = false,
                totalFontFromSkin = true, totalFontColorFromSkin = true, totalFontShadowFromSkin = true,
                totalPoint = "stack", -- stack (MS-01: "/N" under the count, in the count's corner),
                                      --   auto (the corner mirrored vertically from the count), or a
                                      --   corner, CENTER, TOP, BOTTOM; a profile that saved one keeps it
                totalX = 0, totalY = 0,      -- under "stack" the second line's nudge off the count
                -- Counts and names tab, Category names
                labels = true, labelText = "name", labelPoint = "below", labelSize = 10,
                accents = false,      -- category names in their category's accent
                -- Items and Order tabs (the window redo's R6)
                order = { "Herb", "Ore", "Bar", "Stone", "Cloth", "Leather", "Meat", "Fish",
                          "Egg", "Spice", "Elemental", "Enchant", "Parts", "Other" },
                                      -- then any custom category's key ("c1", ...), each once
                mode = "held",        -- held (every mat held, less Never show) or always (only Always show)
                always = {},          -- Always show: itemID = true; shown at 0, grayed, when none is held
                hidden = {},          -- Never show: itemID = true; wins over everything
                catOf = {},           -- category overrides: itemID = a built-in key or a custom key
                custom = {},          -- the player's own categories: { { key = "c1", name = "..." } }
                -- Items tab, Locations (the account-wide design, 2026-12-24)
                account = true,       -- Count the whole account: the bank, mail, auctions and alts too,
                                      --   while Loot History or Syndicator can enumerate the account
                where = { bags = true, bank = true, mail = true, auctions = true,
                          altBags = true, altBank = true, altMail = true, altAuctions = true },
                                      -- the ticked locations (C.LOCATIONS); only a stored false unticks
                whereOrder = { "bags", "bank", "mail", "auctions",
                               "altBags", "altBank", "altMail", "altAuctions" },
                                      -- their priority: a mat ranks by the first ticked one holding it
                -- drag-only, no default: point }
    tooltip = { enabled = true, source = true, usedIn = true,   -- the block and its two lines (D-6)
                shiftDetail = true }                            -- every source under Shift
    shop    = { autoOpen = true, minimized = false,    -- minimized (MIN-TC): folded to its title bar
                scale = 1 }                            -- the window's own size (0.5 .. 2)
    tracker = { toast = true, locked = false,          -- locked: the tracker header's lock mark
                minimized = false,                     -- minimized (MIN-TC): folded to its title band
                scale = 1,                             -- the list's own size (0.5 .. 2)
                alpha = 1,                             -- the list's opacity (0.1 .. 1; D-2)
                hideInCombat = false,                  -- down for the fight, written nowhere else
                toastDuration = 8,                     -- how long the ready toast stays, seconds (2 .. 30; D-3)
                toastPoint = { "TOP", "TOP", 0, -160 } } -- its place, screen units; a drag in test mode
    waypoint = { provider = "auto" }              -- "auto" | "tomtom" | "arrow" | "chat" (LibKa0s#141; was "tomtom")
    general = { fade = true, fadeIn = 0.2, fadeOut = 0.2,    -- General > Window (FF-2): the window fade
                toolScale = 1 }                       -- the library's own windows' size (LibKa0s#167)
    skin    = { source = "ka0s", skin = <the library's Forever default>, ignorePanel = true,
                ignoreFonts = false, font = "", texture = "", outline = "hud", pickerSeen = false }
```

Session-only rows (never stored): `state.testMode` (its `default = false` declared by the host, so
*Reset all settings* ends test mode: options-ui-§15), `state.debugConsole`. The Have mats filter's
on/off (`NS.State.listFilter`, the chip on the Professions window) is session state too, and no row:
a view toggle on Blizzard's list, off at every login and while stood down. Each tree's quantity (`View:SetQty`; round 4 took its stepper off the bar)
and folds, and whether the Recipe tree follows the selection or is pinned on an item, are session
state too, and no rows: at 1 and following at every login (the plan's M5; v0.2.0 retired the
collapse tab). So are the tree's item requests
(`modules/TreeModel.lua`: the ids asked for and the ids whose load failed, cleared on stand-down).
The shopping window's unticked rows (cleared when it closes) and the waypoint arrow's target and drag (LibKa0s-WaypointArrow-1.0 holds them
for the session; it stores nothing here) are session state too, and no rows. Whether a source click
shows a waypoint is the `waypoint.provider` row (R8-TC3; it replaced the plan's M8 `waypoint.arrow`). The minimap row's path is
`global.minimap.shown`, stored inverted onto LibDBIcon's `global.minimap.hide` and exempt from every
reset (launcher-§3).

## Writers

Every control write goes through `NS.SetByPath` (architecture-§5). Two keys are drag-only state no
control sets, each written by one module: `tree.point` (modules/RecipeTree.lua alone: its title-bar
drag stop while floating, and `RT.Float`, which floats the docked window where it is) and
`bar.point` (modules/MatsBar.lua's drag, cleared by Master controls' Reset position); a third,
per character, is `char.trackerPoint` (modules/Tracker.lua's header drag), and a fourth, also per
character, `char.shopPoint` (round 5: modules/ShoppingWindow.lua's title-bar drag, read whenever the
list opens away from a vendor). `bar.order` and
`bar.hidden` are `map` rows (a table written whole through the seam, never drawn by the flow
engine): `NS.MatsBar.MoveCategoryTo(from, to)` writes the whole order from the Mats Bar page's drag list
(LibKa0s-Widgets-1.0 ReorderPool, LibKa0s#161, options-ui-§18), and
`NS.MatsBar.HideItem` / `UnhideItem` write the hidden list from a slot's Alt+click and the Items
tab's Never show list. The window redo's R6 adds `bar.mode` (a `pick` row) and three more `map` rows,
`bar.always`, `bar.catOf` and `bar.custom`, each written only through `NS.MatsBarItems` (modules/
MatsBarItems.lua: `SetAlways`, `SetNever`, `SetCategory`, `AddCategory`, `RemoveCategory`) from the
Items tab's lists and the slot's right-click menu. Always show and Never show are kept apart (adding an
item to one takes it off the other); an override equal to the item's natural category is not stored; an item the game does not know
(`Compat.ItemClass` answers nothing) is refused for Always show and an override;
a custom key is `c` and one past the highest stored, so a removed key is not handed out again while
a later one stands. Removing a custom category writes `bar.catOf` without its overrides, `bar.order`
without its key, then `bar.custom` without it. The checks: Always show, like Never show, takes item
ids mapped to `true`; `bar.catOf` item ids mapped to a built-in key or a custom-shaped key (`c` and a
number); `bar.custom` a list of at most 12 `{ key, name }` with unique custom-shaped keys and a name
of 1 to 24 letters (UTF-8 characters, `NS.MatsBarItems.Letters`, not bytes); `bar.order` every built-in key once plus custom-shaped keys at most once each
(a key whose category is gone is read past by `NS.MatsBar.Order`, which appends any custom category
the stored order lacks). `bar.backdropColor` and `bar.borderColor` are `color` rows storing a plain
`{ r, g, b, a }` with a real default; each follows the skin through its `<color>FromSkin` bool row
(`bar.backdropColorFromSkin`, `bar.borderColorFromSkin`, default true; skinning-§6, options-ui-§16):
while it is on the bar draws `S.Color("bar.bg")` or `S.Color("bar.border")` and the swatch, still
live, is not read; with no skin to read (a degraded facade) the stored color draws. Turning the
companion back on is the per-row way back to the skin. Ahead of both, each swatch's class-color
companion (`bar.backdropColorClassColor`, `bar.borderColorClassColor`, default false,
`classColorSource = "player"`; options-ui-§17, LibKa0s#135 S-2) draws the player's class color with the
swatch's alpha; a class that does not resolve falls through to the skin, then the swatch
(`NS.FollowColor`, the library's ladder). The flyout's own block (`bar.flyOwnLook` and `bar.fly*`, the
look design's ML-03) is the same shape, written by the same hand-written writer, and read only while
`bar.flyOwnLook` is on; off, the flyout resolves the bar's rows byte for byte. The counters' and the
slots' looks (ML-01, ML-02) are composed rows: `O.FontGroup` over `bar.count*` and `bar.total*`,
`O.BorderGroup` over `bar.slot*` and `O.ColorPair` over `bar.slotBg`, reached through `NS.Helpers` and
added with the page's fields, a check by their type and their own dimming joined to the page's. Their
`keys` capitalize each leaf (`bar.countFontSize`, `bar.slotBorderStyle`), so no path collides with
`bar.slotBorder`, which keeps its key and names the edge's color source. Each color resolves class,
then skin, then swatch, so at defaults the total draws in the count's color (`hud.text`; the gold
`tc.matsTotal` token is retired). The Mats Bar page's Scale and
Opacity are path-less mirrors of the Master controls' `scale` and `alpha`, written through the same
seam, so neither has a second path. A stored order missing keys (hand-edited) still lists every category: the bar
appends the missing ones in the default order. The account-wide mats bar's settings (the
2026-12-24 design) are written from the Mats Bar page's Items tab: `bar.account` is a bool row drawn
there by hand (the mats bar header's Character | Account switch writes the same path through
`NS.SetByPath`, TradeCraft#7, so there is no second setting), the eight `bar.where.<key>` ticks are bool rows with `skipRender`, each written by its
box in the Locations list (`settings/LocationList.lua`'s `Toggle`), and `bar.whereOrder` is a `map` row
written whole by that list's drop (`Move`), both through `NS.SetByPath` and both refused in combat
(`O.RefuseInCombat`). Its check takes a list of every location key (core/Constants.lua `C.LOCATIONS`)
exactly once; a stored list that is short or holds an unknown or repeated key (hand-edited) is
repaired on read by `NS.MatsBar.Locations`, as `NS.MatsBar.Order` repairs `bar.order`. A box reads
ticked unless its path stores `false`. `char.known` is
a cache, not a setting: modules/Known.lua's `Refresh` is its one writer, it is never reset by a
profile reset (it is per character, not per profile), and nothing is written from a linked or guild
profession view. `char.shopping` and `char.tracked` are per-character lists, not settings: modules/
Shopping.lua (`Add` on `SHOP_ADD`, `Remove`, `Clear`, and its reconcile with the bags on every read
and on `BAGS_CHANGED`, which lowers `n` and drops an entry a purchase or a loot covered)
and modules/Tracker.lua (`Add` on `TRACK_ADD`, `Remove`, and `done` from its re-check) are their one
writers each, and a profile reset leaves them. `tracker.locked` is a row (architecture-§5: a control
sets it), written through `NS.SetByPath` by the tracker's lock mark (`NS.Tracker.SetLocked`) and by
its settings row, profile-scoped like the mats bar's `locked`. The tooltip, shopping and tracker rows
(`tooltip.*`, `shop.autoOpen`, `tracker.toast`) were declared by the scaffold and are read from the
plan's M7; `tracker.locked` arrived with the M7 review. `waypoint.arrow` arrived with the plan's M8
(Shopping and Tracker page, Waypoints tab; on Recipe Tree > Recipe tree > Sources since the settings
rework, its path unchanged): off, `NS.Waypoint:To` builds no arrow and names the spot
(map name, x and y in map percent) in one chat line; turning it off, or a profile switch, copy or
reset to a profile where it is off, clears a shown arrow (`NS.Waypoint:ApplySettings`). R8-TC3 (owner
feedback round 8) replaced it with the `pick` row `waypoint.provider`, "Show waypoints with": TomTom
(the default until step 6 → 7 made it Automatic; our arrow while TomTom is not loaded), TradeCraft's
arrow, or Chat only (the old off); a provider other than the arrow clears a shown arrow the same way (schema step 4 → 5). `tree.open` (v0.2.0's M2) is a
`bool` row; since round 5 it is drawn on the Recipe Tree page (`Open with the Professions window`) and nothing else writes it: a close is remembered in `char.treeOpen`
(round 5d, modules/RecipeTree.lua; Escape closing both windows in one frame is not a close), and `/tc set` and the resets reach it as rows. `char.trackerOpen` (round 5)
is a second char-scope row, drawn by no control (`skipRender`): modules/Tracker.lua is its one writer
(the tracker's close mark writes false; the Recipe tree's tracker mark, `/tc track` and a new Track
write true), so a closed tracker stays closed across a `/reload`. `tree.locked` has two writers, both through `NS.SetByPath`: the Recipe tree's lock mark and
the Recipe Tree page's row. `char.treeFolded` (round 3 R2) was the schema's first char-scope row: the
schema's `resolveRoot` sends a `char.*` path to AceDB's per-character store (`NS.db.char`, as
`global.*` goes to `NS.db.global`), so `NS.SetByPath("char.treeFolded", v)` never writes the profile,
and `NS.GetSetting` falls back to `NS.defaults.char`. Its one writer is the Recipe tree's fold mark
(`RT.Fold`); it is a `bool` row drawn by no control (`skipRender`), and its `onChange`
(`RT.ApplyFold`) re-places the window on every write (the mark, the page's Defaults, `/tc set`), so
the window and the setting never disagree. A profile switch, copy or reset
never reaches it (AceDB's profile reset leaves the char store, and Reset all settings only walks
session rows), so the fold is per character, as the spec asks; the Recipe Tree page's own Defaults
button does reset it with that page's rows, as it does `tree.open`. `tree.minimized`,
`shop.minimized` and `tracker.minimized` (MIN-TC, the M6 minimize rollout) are profile bool rows drawn
by no control (`skipRender`), default false, like a lock: each window's stock minimize mark writes its
row through `NS.SetByPath`, and the row's `onChange` lays the window out again (`RT.ApplyMinimize`,
`NS.ShoppingWindow.ApplyFold`, `NS.Tracker.Refresh`), as does a profile switch, copy or reset. A fold
never writes a saved size or point (`tree.point`, `char.shopPoint`, `char.trackerPoint`).

## Deferred rows

None. The two rows the scaffold left to the plan's M6, `bar.order` and `bar.hidden`, arrived with
it, new keys with defaults, so no stored shape changed and no migration step was needed. The
design's §8 lists the hidden items under `char`; the plan's M6 interface stores them in the profile
(`profile.bar.hidden`), beside the order, so a profile switch carries the bar's whole look. The pip colors, once a third, were ruled at M3 to be
skin owner tokens (`tc.pipFull` / `tc.pipFullBg`, `tc.pipPartial` / `tc.pipPartialBg`, `tc.pipSub` /
`tc.pipSubBg`, `tc.dim`; `core/SkinSetup.lua`), so each skin draws them in its own palette and no
color row or class-color companion is stored. The reagent badges' colors (the plan's M4) follow the
same ruling: `tc.badgeGathered`, `tc.badgeVendor` and `tc.badgeCrafted` are skin owner tokens, and
the badges add no row (round 5c: Gathered teal and Vendor orchid under every Ka0s skin, a `skins`
entry each). Round 3 R1's colors (the skill bar's `tc.barOuter`, `tc.barGlossHi` and
`tc.barGlossLo`) are owner tokens too and add no row; R1 stores nothing new. R2's pane colors
(`tc.paneDivider`, retired in round 4, and `tc.paneHairline`) are owner tokens and add no row, and so is R3's `tc.tabLine`
(the reagent card's tab underline without the library). Round 4 retired `tc.barNeedleGlow`,
`tc.markGlow`, `tc.paneBg` and `tc.paneDivider` with what they painted and added the tree rows' `tc.rowHover`,
`tc.rowSel` and `tc.rowSelEdge`, owner tokens that add no row; round 4 stores nothing new.

## Migrations

`core/Database.lua`'s runner, seven steps (`NS.SCHEMA_VERSION` 7): 0 → 1, a no-op, 1 → 2 (the window redo's R5, every
stored profile): `bar.orientation` is folded into `bar.grow`, `"horizontal"` → `"right"` and
`"vertical"` → `"down"` (with `bar.wrapGrow = "right"`, across it), and the old key is removed. AceDB
stores no value equal to its default, so a horizontal bar usually has nothing stored and takes the
default grow. A color stored as `"@skin"` (a pre-release build of R5 kept the skin in the color value,
never shipped) is dropped, so the default color stands under its companion, true by default. Every other `bar` key, `bar.hidden` (Never show) among them, is left as it is; a
profile copied or reset afterwards carries the new keys. The other R5 rows are new keys with
defaults and need no step, and so are R6's (`bar.mode`, `bar.always`, `bar.catOf`, `bar.custom`):
`bar.hidden` keeps its key and shape as the Never show list (Review Focus 4). A step is idempotent against a fresh
default profile (savedvariables-§1). The account-wide mats bar's `bar.account`, `bar.where` and
`bar.whereOrder` (2026-12-24) are new keys with defaults, AceDB filling them: no step, and every
existing profile counts the whole account with all eight locations ticked in the default order.
`bar.header` (TradeCraft#7) is a new key with a default of on: no step, so every existing profile gets
the header.
`char.known` arrived with the plan's M2 as a new table with an
empty default, so no stored shape changed and no step was needed. `char.shopping`, `char.tracked` and
`tracker.locked` arrived with the plan's M7 the same way: new keys with defaults, no step (M7 never
shipped, so the review's move of the lock from `char.trackerLocked` to the row needs none either).
`waypoint.arrow` (the plan's M8) was a new key with a default the same way: no step (R8-TC3's step 4 → 5 retired it). `tree.open` and
`tree.locked` (v0.2.0's M2) are new keys with defaults: no step. `char.treeFolded` (round 3 R2) is a
new char key with a default: no step.

2 → 3 (round 3 R4, every stored profile): the retired used-in tree window's drop point,
`tree.matsPoint` (drag-only state only that window read, written by its title-bar drag stop since
v0.2.0's M4), is removed. Every other `tree` key (`point`, `dock`, `locked`, `open`, `depth`, ...) is
left as it is; a second run changes nothing (Review Focus 5, `tests/test_database.lua`).

3 → 4 (Recipe Tree round 5, every stored profile): `tree.open` changed meaning. v0.2.0 wrote `false`
on every close (a remembered close); round 5 makes it a drawn preference that no close writes, so a
stored `false` is dropped once and the default (on) applies: the tree opens with the Professions
window again for a player whose last v0.2.0 act was closing it. A player who turns it off afterwards
keeps that; a second run changes nothing. `char.trackerOpen` and `char.shopPoint` (round 5) are new
char keys: no step. `tree.minimized`, `shop.minimized` and `tracker.minimized` (MIN-TC) are new keys
with a false default: no step, and every existing profile starts expanded. `general.fade`,
`general.fadeIn` and `general.fadeOut` (FF-2, the General > Window tab, LibKa0s#98) are new keys under
a new `general` table, AceDB filling their defaults: no step. `general.toolScale` (LibKa0s#167) is a
new key with a default of 1: no step. The settings review of 2026-12-30 (`docs/settings/2026-12-30/`)
adds new keys that start at what the addon did before, so none needs a step: `tree.scale`, `shop.scale`
and `tracker.scale` (1); `tracker.alpha` (1) and `tracker.hideInCombat` (false);
`tracker.toastDuration` (8) and `tracker.toastPoint` (the toast library's own place); `list.profit`,
`list.diffColors`, `list.badges`, `tooltip.source` and
`tooltip.usedIn` (true).

4 → 5 (owner feedback round 8, R8-TC3, every stored profile): the `waypoint.arrow` switch is folded
into the `waypoint.provider` pick. A stored `false` (the arrow off, a chat line instead) becomes
`"chat"`; a stored `true`, or nothing stored, takes the default `"tomtom"` (TomTom's waypoint, our
arrow without TomTom). The old key is removed; a provider already stored is left as it is, and a
second run changes nothing.

5 → 6 (owner feedback round 9, R9-TC4, every stored profile): `profession.owner` arrives with the
default `"ask"`, so every existing profile is asked once (AceDB supplies the default; nothing is
stored). A stored value that is not `ask`, `tradecraft` or `ellesmere` is dropped back to the
default; a stored choice is left as it is, and a second run changes nothing.

6 → 7 (IR-R-TradeCraft, LibKa0s#141, every stored profile): `waypoint.provider` moves onto the
library's shared list (`auto`, `tomtom`, `arrow`, `chat`; WaypointArrowProvider 1). The default is now
`"auto"` (TomTom while it is loaded, else the arrow). The step runs the library's
`MigrateProvider(old, "TradeCraft")`, which keeps a stored pick already on the list and maps anything
else to `"auto"`; without the library a value on the list is kept and anything else becomes `"auto"`.
A stored `"tomtom"` stays `"tomtom"`, and with TomTom absent it still resolves to the arrow. A second
run changes nothing. `bar.iconZoom`'s default moved from 7 to 8 with the 0.08 crop: no step, since
AceDB keeps no stored default and a stored value below 8 is drawn at 8 (`NS.IconFloor`), the stored
number left as it is.
