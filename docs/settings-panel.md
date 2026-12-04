# Settings panel — Ka0s TradeCraft

The panel is LibKa0s-Options-1.0's, built from the schema (options-ui). Its category registers at
login; each page body builds on its first show.

| Page | Covers |
|---|---|
| Ka0s TradeCraft (landing) | The logo, the tagline and the slash command list |
| General | Master controls (for the mats bar), the skin, the Show window key binding |
| Recipe list | The mats pips and the Have mats filter |
| Recipe tree | Docking beside the Professions window, the tree windows' lock, sub-recipe depth, when ForeverDB_Full loads, the predicted yield, Alt+click |
| Mats bar | The bar's switch, layout, direction, flyout, the grid's sort, icon size, spacing, labels and counts; the category order and the hidden mats |
| Tooltips | The TradeCraft block on item tooltips and its Shift detail |
| Shopping and tracker | The shopping list's auto-open; the tracker's ready toast and lock; the waypoint arrow |
| Profiles | AceDB profiles: switch, copy, reset, delete |

Every page but the landing has a Defaults button that resets that page's rows; the global reset is
General's. The feature pages are registered by `settings/Pages.lua`. A tab is a row's `group`.

## Landing

Drawn by the library from `NS.LANDING` (`settings/General.lua`): logo `media/logos/tradecraft.logo.tga`,
the TOC's `## Notes`, and one row per `NS.COMMANDS` entry. No tab strip (options-ui-§13).

## General

- **Master controls** (tab), composed by `H.MasterControls`: Enable Ka0s TradeCraft, when the mats bar
  shows (visibility), Scale, Opacity, Lock frame (the mats bar), Test mode, Debug console, Minimap
  button, Reset position (the mats bar back to the center), Reset all settings. No Sim mode row.
- **Skin** (tab; key `Appearance`): the library's skin tab (skinning-§3): source, skin, ignore settings panel,
  ignore fonts, font, texture, outline.
- **Keybindings** (tab, last): the Show window binding, Toggle Recipe tree (`NS.BINDINGS`), beside the
  launcher's Show window entry; also under Options → Keybindings → Ka0s TradeCraft (launcher-§6).

## Recipe list

- **Recipe list** (tab): Show mats pips (`list.pips`), Have mats filter (`list.filterMode`: Dim or
  Hide; Hide dims too until a safe hiding path is measured). Either change repaints the rows on
  screen. The pip colors are skin owner tokens (`tc.pip*`, `core/SkinSetup.lua`), drawn by the
  chosen skin, not rows. The filter's on/off is the Have mats chip on the Professions window, for
  the session.

## Recipe tree

- **Recipe tree** (tab): Dock beside the Professions window (`tree.dock`; the dock mark and dragging
  the docked title bar also set it), Lock the tree windows (`tree.locked`; the lock mark also sets
  it), Sub-recipe depth
  (`tree.depth`, 1 to 4), Load ForeverDB_Full (`tree.fullDB`: When the Recipe tree first opens or Never),
  Show predicted yield (`tree.showPredicted`), Alt+click opens the Recipe tree (`tree.altClick`).
  `tree.open` (whether the docked tree comes back with the Professions window) is a schema row drawn
  by no control (`skipRender`): the `Recipe tree ›` button, the close mark and Escape write it, and
  `/tc set` and the resets reach it like any row.

## Mats bar

- **Mats bar** (tab): Show the mats bar (`bar.enabled`), then, dimmed while it is off, Layout
  (`bar.layout`), Orientation (`bar.orientation`), Open a category (`bar.flyout`), Sort the grid
  (`bar.gridSort`: most held first, or by name).
- **Look** (tab): Icon size (`bar.iconSize`, 24 to 64), Spacing (`bar.spacing`, 0 to 16), Show
  category names (`bar.labels`: each category's name under its slot, in the HUD face and the skin's
  `hud.label`), Show counts (`bar.counts`: the count at a slot's bottom right, in the HUD face and
  `hud.text`). Every slot is the macro-bar look (v0.2.0's M7): a square icon with the HUD's black
  edge on the bar's `bar.bg` backdrop with a `bar.border` edge.
- **Order and hidden mats** (tab, the page's own render: `opts.tabs` keyed by the group of the two
  `map` rows): Category order, a drag list with one row per category (`bar.order`, shared by both
  layouts; LibKa0s-Widgets-1.0's ReorderList draws the handle, the row box and the drag, options-ui-§18,
  and a drop writes the whole order through the seam; its controller is canceled before each render),
  then Hidden mats (`bar.hidden`, `O.IdList`: add by id, link or the name of a mat in
  the bags; Remove brings a mat back). The page's Defaults button resets both.

## Tooltips

- **Item tooltip** (tab): Add TradeCraft to item tooltips (`tooltip.enabled`), Hold Shift for detail
  (`tooltip.shiftDetail`, dimmed while the first is off).

## Shopping and tracker

- **Shopping list** (tab): Open at a vendor (`shop.autoOpen`).
- **Tracker** (tab): Say when a tracked craft is ready (`tracker.toast`), Lock the tracker
  (`tracker.locked`).
- **Waypoints** (tab): Show the waypoint arrow (`waypoint.arrow`; off, a source click names the
  spot's map and position in one chat line instead).

## Profiles

AceDBOptions drawn by AceConfigDialog into a canvas page, untabbed ([profiles.md](profiles.md)).

## The launcher

The minimap button and broker object (launcher): left-click opens this panel, right-click the menu
Enabled · Locked (the mats bar) · Test mode · Show window (the Recipe tree) · Mats bar, each entry onto
its verb's own handler. The Show window entry, `/tc toggle` and the key binding share one handler.
