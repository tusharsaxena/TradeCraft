# Settings panel — Ka0s TradeCraft

The panel is LibKa0s-Options-1.0's, built from the schema (options-ui). Its category registers at
login; each page body builds on its first show.

| Page | Covers |
|---|---|
| Ka0s TradeCraft (landing) | The logo, the tagline and the slash command list |
| General | Master controls (for the mats bar), the skin, the Show window key binding |
| Recipe list | The mats pips and the Have mats filter |
| Recipe tree | Docking beside the Professions window, the Recipe tree's lock, sub-recipe depth, when ForeverDB_Full loads, the predicted yield, Alt+click |
| Mats bar | Layout (the bar and its flyout), Look (backdrop, border, slots, when to show, accents), Items (Bar shows, Always show, Never show, Category for an item, My categories) and Order (the category order, the player's own categories included) |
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
  Hide; Hide dims too until a safe hiding path is measured), Count the bank and alts
  (`list.elsewhere`, on; grayed without Ka0s Loot History or Syndicator, issues #1 and #3; its
  tooltip names the source counting now, read on each hover through `NS.Holdings:CurrentSource()`,
  LibKa0s#133). Either change repaints the rows on
  screen. The pip colors are skin owner tokens (`tc.pip*`, `core/SkinSetup.lua`), drawn by the
  chosen skin, not rows. The filter's on/off is the Have mats chip on the Professions window, for
  the session.

## Recipe tree

- **Recipe tree** (tab): Dock beside the Professions window (`tree.dock`; the dock mark and dragging
  the docked title bar also set it), Lock the Recipe tree (`tree.locked`; the lock mark also sets
  it), Sub-recipe depth
  (`tree.depth`, 1 to 4; the Recipe tree's display only, the shopping list always reads every level), Load ForeverDB_Full (`tree.fullDB`: When the Recipe tree first opens or Never),
  Show predicted yield (`tree.showPredicted`), Alt+click opens the Recipe tree (`tree.altClick`).
  Open the Recipe tree with the Professions window (`tree.open`, round 5: drawn). The player's close
  and open of the tree are remembered in `char.treeOpen` (round 5d), a char-scope row drawn by no
  control (`skipRender`). On the Shopping and tracker page, `char.trackerOpen`
  (round 5: whether the tracker shows) is a char-scope row drawn by no control (`skipRender`): the
  tracker's close mark, the Recipe tree's tracker mark and `/tc track` write it, for this character. `char.treeFolded` (round 3 R2: whether the right
  pane is folded away) is a char-scope row drawn by no control (`skipRender`) on the same page: the
  fold mark on the Recipe tree's title bar writes it, for this character; a profile switch, copy or
  reset leaves it, and the page's Defaults button unfolds it (the window with it, through the row's
  onChange).

## Mats bar

Four tabs (the window redo's R5, spec 8), one per schema group; the rows and the two host tabs are
`settings/PageMatsBar.lua`'s, the Items tab's `settings/PageMatsBarItems.lua`'s (R6, spec 9). Every row but Show the mats bar is dimmed while the bar is off.

- **Layout** (tab).
  - *Bar*: Show the mats bar (`bar.enabled`), Layout (`bar.layout`: bar or grid), Bar grows
    (`bar.grow`: right, left, up, down), Buttons before wrap (`bar.wrapAfter`, 0 to 24; 0 never wraps),
    Wrap grows (`bar.wrapGrow`: down or up for a bar growing sideways, right or left for one growing
    up or down; dimmed at 0; a change of Bar grows writes the wrap the bar reads, so the dropdown
    always shows one of its values), Icon size (`bar.iconSize`, 24 to 64), Spacing (`bar.spacing`, 0 to 16),
    Padding (`bar.padding`, 0 to 16), Sort the grid (`bar.gridSort`: most held first, or by name), then
    Scale, a path-less mirror of the Master controls' `scale`. Under the grid, Buttons before wrap,
    Wrap grows and the whole Flyout block are dimmed (the grid neither wraps nor opens a flyout).
  - *Flyout*: Opens on (`bar.flyout`: hover or click), Icons grow (`bar.flyGrow`: away from the
    screen edge, up, down, left, right), Column holds up to (`bar.flyColumnMax`, 1 to 12), Then rows of
    (`bar.flyCols`, 1 to 12), Sort (`bar.flySort`: biggest stack first, by name, by quality), Flyout
    scale (`bar.flyScale`, 50% to 200%), Gap from the bar (`bar.flyGap`, 0 to 16), Close after leaving
    (`bar.flyCloseDelay`, 0 to 2 seconds).
- **Look** (tab).
  - *Backdrop and border*: Bar backdrop (`bar.backdrop`), Backdrop color (`bar.backdropColor`) and
    its Use the skin's color (`bar.backdropColorFromSkin`), Bar border (`bar.border`), Border color
    (`bar.borderColor`) and its Use the skin's color (`bar.borderColorFromSkin`), Border thickness
    (`bar.borderSize`, 0 to 8; 0 follows the skin's bar border), Fade when not hovered
    (`bar.fadeAlpha`, 100% does not fade; beside Opacity, as the mockup has it), then Opacity, a
    path-less mirror of the Master controls' `alpha`. Each companion starts on (the skin's `bar.bg` or
    `bar.border` draws, the swatch stays live and is not read); off, the swatch's color draws and
    survives a skin switch; on again, the row is back on the skin with nothing else reset. A skin
    with a real border style draws it while the thickness is 0, so Bar border reads ticked and is
    dimmed meanwhile. The border block is written by hand, not composed by `O.BorderGroup` (a register
    row in docs/ARCHITECTURE.md). A color is dimmed while its switch is off.
  - *Slots*: Slot border (`bar.slotBorder`: the skin's HUD edge, item quality, or the category's
    accent), Icon zoom (`bar.iconZoom`, 0 to 25 percent off each side), Show counts (`bar.counts`),
    Count position (`bar.countPoint`: a corner or the center), Show category names (`bar.labels`),
    Label text (`bar.labelText`: the name, or a short name for Elemental, Enchant and Leather), Label
    position (`bar.labelPoint`: below or above the slot), Label size (`bar.labelSize`, 6 to 16, scaled
    by the skin's HUD size).
  - *When to show*: Show the bar (`bar.show`: always, out of combat only, on hover; the Master
    controls' visibility applies as well, and the tooltip says Out of combat only with its In combat
    never shows the bar), In combat (`bar.combatAlpha`).
  - *Colors*: Category accents (`bar.accents`: each category's name in its family's accent token,
    `tc.catHerb` ... `tc.catOther`).
- **Items** (tab, the page's own render, `opts.tabs` keyed by the Items group; the window redo's R6,
  `settings/PageMatsBarItems.lua`):
  - *Which items*: Bar shows (`bar.mode`: every mat I hold, minus Never show; or only my Always show
    list), with a caption line under it.
  - *Always show* (`bar.always`, `O.IdList`: add by id, link or the name of an item in the bags; an
    unknown name is refused on the box's status line; an id the game does not know is refused with
    one chat line; each entry shows the category the bar files it under; Remove takes it off). An
    item none of is held stays on the bar at 0, grayed. Adding takes it off Never show.
  - *Never show* (`bar.hidden`, `O.IdList` as above; each entry shows its category, Other for an item
    that is not a mat; Remove brings a mat back; Alt+click on a slot adds, and takes it off Always
    show).
  - *Category for an item*: Move it to (a path-less dropdown of every category in the bar's order,
    the player's own among them; session state, no row), then `bar.catOf`'s `O.IdList`, Move a mat:
    the item added is filed under the dropdown's category; each entry shows its category; Remove puts
    it back in its own. Adding an item to the category it already has by nature stores nothing and
    says so in one chat line (`%s is already in %s.`).
  - The three lists' words (Add, Remove, the status lines) come from the locale through `O.IdList`'s
    `strings`. While the bar is off every editor on the tab is drawn dimmed (the lists, Move it to,
    the name box and each Remove), as the page's other rows are.
  - *My categories* (`bar.custom`): a New category name box (up to 24 letters) with Add, refusing an
    empty or taken name (a built-in one included, case aside) or a thirteenth category with one chat
    line; then one line per category, its name and how many items are moved into it, with Remove
    (its items go back to their own categories and it leaves the order). Drawn here, not by
    `O.IdList` (a name is not an id); a change is refused in combat with one chat line, as the
    library's id lists refuse theirs. A name's 24 are letters, counted in UTF-8 characters as the box
    counts them, so an accented name is not cut short.
  - *Departures from the approved mockup* (builder's choices, R6 review): the board puts Always show
    and Never show side by side and gives each override line its own category dropdown. The build
    stacks the two lists (O.IdList's `columns` packs one list's entries, it cannot set two lists side
    by side, and the settings canvas has no two-column holder) and shows an override's category as
    its gray suffix: to change one, pick another in the slot's right-click Move to category, or
    Remove it and add it again under a new Move it to. O.IdList has no per-entry dropdown.
- **Order** (tab, the page's own render): Category order, its note (drawn with `gapBelow`, the row gap above the list, LibKa0s#127), a drag list with one row per category, the
  player's own among the built-in ones by their names (a row more is made when one is added)
  (`bar.order`, shared by both layouts; LibKa0s-Widgets-1.0's ReorderList draws the handle, the row
  box and the drag, options-ui-§18, and a drop writes the whole order through the seam; its controller
  is canceled before each render). The page's Defaults button resets every tab.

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
