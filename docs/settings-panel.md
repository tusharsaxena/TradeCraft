# Settings panel — Ka0s TradeCraft

The panel is LibKa0s-Options-1.0's, built from the schema (options-ui). Its category registers at
login; each page body builds on its first show.

| Page | Covers |
|---|---|
| Ka0s TradeCraft (landing) | The logo, the tagline and the slash command list |
| General | Master controls (for the mats bar, and the load-time indexing notice in chat), the skin, the Show window key binding |
| Recipe List | Recipe list: Recipe rows, the mats pips, the profit and the name colors, the Have mats filter and the bank and alt counts, and Reagents, the source badges |
| Recipe Tree | Recipe tree: Window (opening with the Professions window, docking, the lock, Alt+click, the scale), What it shows (sub-recipe depth, the predicted yield) and Sources (when ForeverDB_Full loads, who shows waypoints) |
| Mats Bar | General (the bar's switch; Visibility), Layout (the bar and its flyout), Look (backdrop and border, flyout, slots), Counts and names (the bags count, the account total, the category names), Items (Locations, Bar shows, Always show, Never show, Category for an item, My categories) and Order (the category order, the player's own categories included) |
| Tooltips | General: the TradeCraft block on item tooltips, its two lines and its Shift detail |
| Shopping and Tracker | Shopping and tracker: Shopping list (the auto-open, the scale) and Tracker (the ready toast and how long it stays, the lock, hiding in combat, the scale and opacity) |
| Profiles | AceDB profiles: switch, copy, reset, delete |

Every page but the landing has a Defaults button that resets that page's rows, and its tooltip names
them; the global reset is General's. The feature pages are registered by `settings/Pages.lua`. A tab is
a row's `group`, a subsection heading its `subgroup`. A feature page's first tab is *General* where it
holds the page's switch, identity or acts (Mats Bar, Tooltips), and is otherwise named for what it
holds (Recipe list, Recipe tree, Shopping and tracker): options-ui-§13 as of the standard's v2.129.0
(G-31). The settings rework (`docs/settings-rework/2026-12-09/`) had named every first tab *General*;
LibKa0s#135's G-31-follow-up renamed the three. A one-tab page draws a one-tab strip.

The words (the 2026-12-30 settings review, D-9 to D-14): a page's name is in Title Case, a tab's in sentence
case. Every drawn row says its default once, right after its words: the library works it out from the row
(`defaultAfter`, stamped by `settings/RowMakers.lua` and by the composers), so no value is typed into a
tooltip. After it come the switches the row needs, its own first, then the bar's, then the Master row that
multiplies it. `tests/test_settings_words.lua` holds all of it.

## Landing

Drawn by the library from `NS.LANDING` (`settings/General.lua`): logo `media/logos/tradecraft.logo.tga`,
the TOC's `## Notes`, and one row per `NS.COMMANDS` entry. No tab strip (options-ui-§13).

## General

- **Master controls** (tab), composed by `H.MasterControls`: Enable Ka0s TradeCraft, when the mats bar
  shows (visibility), Scale, Opacity, Lock frame (the mats bar), Test mode, Debug console, Minimap
  button, Reset position (the mats bar back to the center), Reset all settings. No Sim mode row.
  After the canonical rows, the host's one extra (options-ui-§16): Announce load-time indexing in chat
  (`announceLoad`, on; LN-AD-TradeCraft, `core/AnnounceSetup.lua`). Its tooltip says it prints one line
  when load-time indexing is done (no start line since LibKa0s v1.140.1), with each part's time, and that the
  work shared by Ka0s addons (the ForeverDB load, the recipe index) is announced once, by one addon.
- **Window** (tab; FF-2, LibKa0s#98): the library's rows, `H.FadeRows{ base = "general", toolScale = TOOL_SCALE }`
  with this addon's locale words: Fade windows and displays (`general.fade`, on), Fade-in duration (s)
  and Fade-out duration (s) (`general.fadeIn` / `general.fadeOut`, 0.2; 0 to 1 in 0.05 steps, 0 = no
  fade; both disabled while the fade is off). The shopping list, the tracker, the Recipe tree, the mats
  bar, the profession window chooser and the library's own windows (the debug console, the copy window, the perf panel, the waypoint
  arrow) read it at every show and hide (`NS.RegisterFadeConfig`, `core/WidgetsSetup.lua`). Last, Tool
  window scale (`general.toolScale`, LibKa0s#167; 0.5 to 2 in 0.05 steps, 1): the size of the debug
  console, the copy window, the perf panel and the skin picker, each around its own center, at once.
  It is separate from the Scale rows of the mats bar, the tree and the other windows. Its tooltip is the
  library's, composed from the windows `settings/General.lua`'s `TOOL_SCALE` names (LibKa0s#179): "Scales this
  addon's debug console, copy, performance and skin picker windows. Separate from Master scale."; its words are this addon's locale keys.
- **Skin** (tab; key `Appearance`): the library's skin tab (skinning-§3): source, skin, ignore settings panel,
  ignore fonts, font, texture, outline.
- **Keybindings** (tab, last): the Show window binding, Toggle Recipe tree (`NS.BINDINGS`), beside the
  launcher's Show window entry; also under Options → Keybindings → Ka0s TradeCraft (launcher-§6).

## Recipe List

- **Recipe list** (tab, the page's only one), *Recipe rows*: Show mats pips (`list.pips`), Show profit per
  craft (`list.profit`) and Color names by difficulty (`list.diffColors`), both on, dimmed and off while
  the pips are (the 2026-12-30 settings review, D-4), Have mats filter (`list.filterMode`: Dim or
  Hide; Hide dims too until a safe hiding path is measured), Count the bank and alts
  (`list.elsewhere`, on; grayed without Ka0s Loot History or Syndicator, issues #1 and #3; its
  tooltip names the surfaces the counts reach, the recipe list's pips, the Recipe tree's Have column
  and the shopping list, then the source counting now, read on each hover through
  `NS.Holdings:CurrentSource()`, LibKa0s#133). Any change repaints the rows on
  screen. The pip colors are skin owner tokens (`tc.pip*`, `core/SkinSetup.lua`), drawn by the
  chosen skin, not rows. The filter's on/off is the Have mats chip on the Professions window, for
  the session.
- **Profession window** (`profession.owner`, R9-TC4, the same subsection): Ask when the window opens /
  TradeCraft / EllesmereUI, who styles the recipe rows beside EllesmereUI's profession restyle;
  grayed unless EllesmereUI could restyle the window (`NS.Compat.EllesmereProfessionsAvailable`).
  A change writes EllesmereUI's Profession Tabs option (TradeCraft: off; EllesmereUI: on) and offers
  a reload where it changed (`TRADECRAFT_PROFESSION_RELOAD`); the first open of the window on an
  unanswered profile asks it through the chooser (`modules/ProfessionChooser.lua`).
- *Reagents* (the same tab): Show source badges (`list.badges`, on): the source badge on each reagent of
  the Professions window; the two buttons under the reagents stay (D-5).

## Recipe Tree

- **Recipe tree** (tab, the page's only one), in three subsections:
  - *Window*: Open with the Professions window (`tree.open`, round 5: drawn), Dock
    beside the Professions window (`tree.dock`; the dock mark and dragging the docked title bar also
    set it), Lock the Recipe tree (`tree.locked`; the lock mark also sets it), Alt+click opens the
    Recipe tree (`tree.altClick`), Recipe tree scale (`tree.scale`, 0.5 to 2 in 0.05 steps, 1: the
    window's own size, docked or floating; the 2026-12-30 settings review, D-1).
  - *What it shows*: Sub-recipe depth (`tree.depth`, 1 to 4; the Recipe tree's display only, the
    shopping list always reads every level), Show predicted yield (`tree.showPredicted`).
  - *Sources*: Load the full ForeverDB (`tree.fullDB`: When the Recipe tree first opens or Never), Show
    waypoints with (`waypoint.provider`, R8-TC3, a pick that replaced the `waypoint.arrow` switch;
    since LibKa0s#141 the library's shared list and labels, `WA.ProviderRow`: Automatic, the default,
    TomTom's waypoint while TomTom is loaded, else TradeCraft's arrow; TomTom; TradeCraft's arrow; or
    Chat only, a source click naming the spot's map and position in one chat line; on this page since
    the settings rework, because it changes what a source click in the tree does).
  - The player's close and open of the tree are remembered in `char.treeOpen` (round 5d), and
    `char.treeFolded` (round 3 R2: whether the right pane is folded away) is written by the fold mark
    on the Recipe tree's title bar. Both are char-scope rows drawn by no control (`skipRender`),
    declared last with no subsection so neither draws a heading; a profile switch, copy or reset leaves
    them, and the page's Defaults button resets both (the fold through the row's onChange, the window
    with it). The Defaults tooltip names them, and Show waypoints with.
  - `tree.minimized` (MIN-TC: the floating tree folded to its title bar) is a profile row drawn by no
    control, written by the minimize mark (shown only while the tree floats); the page's Defaults
    resets it with the page's rows and expands the window through its onChange.

## Mats Bar

Six tabs (the window redo's R5, spec 8; the General tab since the settings rework; Counts and names
since the settings review of 2026-12-30, D-8), one per schema group; the rows and the two host tabs are `settings/PageMatsBar.lua`'s, the Items tab's
`settings/PageMatsBarItems.lua`'s (R6, spec 9). Every row but Show the mats bar is dimmed while the bar
is off, and its tooltip ends *Needs Show the mats bar.* on the General tab or *Needs Show the mats bar
(Mats Bar > General).* on the others (options-ui-§21, *Dependent rows*); the Items tab's editors carry
the same tail.

- **General** (tab, first).
  - Show the mats bar (`bar.enabled`), the page's switch, unheaded (options-ui-§7, §14).
  - *Visibility*: When the bar shows (`bar.show`: always, out of combat only, on hover; General
    visibility on the General page > Master controls applies as well, and the tooltip says Out of
    combat only with its Only in combat never shows the bar), Combat opacity (%) (`bar.combatAlpha`),
    Faded opacity (%) (`bar.fadeAlpha`, 100% does not fade; beside Opacity), then Opacity, a path-less
    mirror of the Master controls' `alpha` (the `afterSubgroup[Visibility]` hook). Both opacity rows'
    tooltips end *Multiplied by Master opacity on the General page > Master controls.*
- **Layout** (tab).
  - *Bar*: Bar layout (`bar.layout`: bar or grid), Growth direction
    (`bar.grow`: right, left, up, down), Buttons before wrap (0 = never) (`bar.wrapAfter`, 0 to 24),
    Wrap growth direction (`bar.wrapGrow`: down or up for a bar growing sideways, right or left for one growing
    up or down; dimmed at 0; a change of Growth direction writes the wrap the bar reads, so the dropdown
    always shows one of its values), Icon size (px) (`bar.iconSize`, 24 to 64), Spacing (px)
    (`bar.spacing`, 0 to 16), Padding (px) (`bar.padding`, 0 to 16), Sort the grid (`bar.gridSort`:
    most held first, or by name), then Scale, a path-less mirror of the Master controls' `scale` (the
    `afterSubgroup[Bar]` hook, drawn once after the last row shown). Under the grid, Buttons before
    wrap, Wrap growth direction and the whole Flyout block are hidden (`shownWhen`: the grid neither wraps nor
    opens a flyout), and under the bar Sort the grid is hidden; the page redraws when Bar layout changes
    (options-ui-§22, side finding S-1 of the settings rework). Wrap growth direction still dims at Buttons before
    wrap 0.
  - *Flyout*: Opens on (`bar.flyout`: hover or click), Flyout growth direction (`bar.flyGrow`: away from the
    screen edge, up, down, left, right), Maximum items in one column (`bar.flyColumnMax`, 1 to 12), Items per row after that
    (`bar.flyCols`, 1 to 12), Sort the flyout (`bar.flySort`: biggest stack first, by name, by quality), Flyout
    scale (%) (`bar.flyScale`, 50% to 200%; its tooltip ends *Multiplied by Master scale on the General
    page > Master controls.*), Flyout spacing (px) (`bar.flyGap`, 0 to 16), Close delay
    (seconds) (`bar.flyCloseDelay`, 0 to 2; dimmed while Opens on is On click).
- **Look** (tab).
  - *Backdrop and border*: Show bar backdrop (`bar.backdrop`, alone on its line), Backdrop color
    (`bar.backdropColor`) beside its Use class color (`bar.backdropColorClassColor`), its Use the skin's
    color (`bar.backdropColorFromSkin`) on the next line, Show bar border (`bar.border`, alone on its line),
    Border color (`bar.borderColor`) beside its Use class color (`bar.borderColorClassColor`), its Use
    the skin's color (`bar.borderColorFromSkin`) on the next line, Border thickness (px, 0 = the skin's)
    (`bar.borderSize`, 0 to 8; 0 follows the skin's bar border), and Show header (`bar.header`, on: the
    title strip with the Character and Account switch, MH-01). Each swatch opens its own line
    (`startsLine`), its Use class color immediately to its right (options-ui-§17, LibKa0s#135 S-2):
    off by default, the player's class (the bar is no unit's), first ahead of the skin's color, the
    swatch's opacity kept and the swatch never dimmed by it.
    Each Use the skin's color starts on (the skin's `bar.bg` or
    `bar.border` draws, the swatch stays live and is not read); off, the swatch's color draws and
    survives a skin switch; on again, the row is back on the skin with nothing else reset. A skin
    with a real border style draws it while the thickness is 0, so Show bar border reads ticked and is
    dimmed meanwhile. The border block is written by hand, not composed by `O.BorderGroup` (a register
    row in docs/ARCHITECTURE.md). A color is dimmed while its switch is off.
  - *Flyout* (the look design's ML-03, [the design](superpowers/specs/2026-12-24-matsbar-look-design.md);
    hidden under the grid, which has no flyout, options-ui-§22, one note in its place saying so and
    where Bar layout is picked): Use its own backdrop and border (`bar.flyOwnLook`, default off: the flyout shares the bar's), then the same hand-written
    block over `bar.fly*`: Show flyout backdrop (`bar.flyBackdrop`), Backdrop color
    (`bar.flyBackdropColor`) with its Use class color and Use the skin's color, Show flyout border
    (`bar.flyBorder`), Border color (`bar.flyBorderColor`) with its two companions, Border thickness
    (`bar.flyBorderSize`, 0 to 8, 0 the skin's). Every default copies the bar's, so ticking the switch
    changes nothing until a row moves; every row but the switch is dimmed while it is off. Part of
    the same register row as the bar's block.
  - *Slots*: Slot border color (`bar.slotBorder`: The border color below, Item quality, or Category,
    the category's accent; it names where the edge's color comes from), then the shared slot look
    (ML-02), styling the bar's category buttons, the flyout's slots and the grid's alike: the
    canonical Border block composed by `O.BorderGroup` over `bar.slot*` (Border style, Border
    thickness (px, 0 = the skin's), Border color beside its Use class color, Use the skin's border,
    Use the skin's color; on the skin's icon edge by default, so the library's 1 px HUD edge alone
    draws; the three color rows are dimmed while Slot border color names quality or category, whose
    color wins while the style and thickness still come from the block), and the background pair
    composed by `O.ColorPair` (Background color `bar.slotBg` beside its Use class color, Use the
    skin's color `bar.slotBgFromSkin`, on by default: the skin's `tc.matsSlotBg`, clear, so no
    fill). While a fill shows, the icon is inset `C.MATS_BAR.BG_INSET` (2) pixels past any edge of
    ours, at most a quarter of the slot, so the fill reads as a frame around opaque icons (ML-05). Then Icon zoom (%) (`bar.iconZoom`, 8 to 25 off each side: 8 is the library's `ICON_CROP`, the least, and a smaller stored value draws at 8).
- **Counts and names** (tab, out of Look and its Slots since D-8 of the 2026-12-30 settings review:
  options-ui-§31 and §34).
  - Show counts (`bar.counts`, both numbers) and Gray a 0 held only elsewhere (`bar.awayGray`, off: a
    mat held only elsewhere draws its 0 in the count's own color, its icon still darkened; on, the
    `tc.matsAway` gray of before; MS-01, [the design](superpowers/specs/2026-12-24-matsbar-stack-design.md);
    dimmed while Show counts is off or the account mode is inactive), unheaded.
  - *Bags count* (ML-01): the canonical Font block composed by `O.FontGroup` over `bar.count*` (Font,
    Font size (default 12), Font color beside its Use class color, Font flags, Font shadow, then Use
    the skin's font, Use the skin's color and Use the skin's shadow, all three on by default, so the
    count draws in the skin's HUD font and `hud.text` as before), then Count position
    (`bar.countPoint`: a corner or the center) and X offset (px) and Y offset (px) (`bar.countX`,
    `bar.countY`, -20 to 20, on top of the 2 px inset; under Under the count they move the pair). Dimmed while Show counts is off.
  - *Account total* (ML-01): the same block over `bar.total*` (Font size default 10; the color
    follows the skin like the count's, so the total draws in the count's color), then Total position
    (`bar.totalPoint`: Under the count, the default since MS-01, which stacks the total as `/N`
    under the count in the count's corner (at a bottom corner the total takes the corner and the
    count sits on it); Opposite the count, which mirrors the count's corner vertically and draws the
    bare number; or a fixed corner, the center, the top or the bottom) and its X and Y offset
    (`bar.totalX`, `bar.totalY`; under Under the count, the second line's nudge off the count). Dimmed while Show counts is off or the account mode is inactive
    (Count the whole account off, or neither Loot History nor Syndicator answers).
  - *Category names*: Show category names (`bar.labels`),
    Label text (`bar.labelText`: the name, or a short name for Elemental, Enchant and Leather), Label
    position (`bar.labelPoint`: below or above the slot), Label font size (`bar.labelSize`, 6 to 16, scaled
    by the skin's HUD size), Category accents (`bar.accents`: each category's name in its family's
    accent token, `tc.catHerb` ... `tc.catOther`). Every row under the switch dims while it is off.
  The composed rows' labels and tooltips are this addon's enUS keys, passed to the composer.
- **Items** (tab, the page's own render, `opts.tabs` keyed by the Items group; the window redo's R6,
  `settings/PageMatsBarItems.lua`):
  - *Locations* (first; the account-wide mats bar, 2026-12-24,
    [the design](superpowers/specs/2026-12-24-matsbar-account-design.md)): Count the whole account
    (`bar.account`, default on; its tooltip says it adds the bank, mail, auctions and alts with the
    account total in each slot's corner, and needs Loot History or Syndicator; the bar header's
    Character and Account switch writes it too), then a one-line help
    (a tick counts a location, the handle sets the priority, mail and auctions count as of each
    character's last visit), then a drag list with one row per location in the order the bar ranks
    them (`NS.MatsBar.Locations`): Bags, Bank, Mail, Auctions (this character), then Alts' bags,
    Alts' banks, Alts' mail, Alts' auctions, each row the library's handle and a checkbox writing its
    tick (`bar.where.<key>`, each hinted on hover). A drop writes the whole order (`bar.whereOrder`).
    The list is `settings/LocationList.lua`, a port of Ka0s Search Master's Sections list on
    LibKa0s-Widgets-1.0's ReorderPool (options-ui-§18), built once and parked with the Order tab's list
    by the page's Park; the box and the drop each refuse in combat (`O.RefuseInCombat`) and write
    nothing. The boxes are dimmed while the bar is off or the account count is inactive (the switch
    off, or no source that can enumerate the account: `NS.MatsBar.AccountActive`), and their tooltip
    ends *Needs Show the mats bar (Mats Bar > General).* or *Needs Count the whole account, and Loot
    History or Syndicator.*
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
  (`bar.order`, shared by both layouts; LibKa0s-Widgets-1.0's ReorderPool, LibKa0s#161, owns the rows,
  the handle, the row box and the drag, options-ui-§18, and a drop writes the whole order through the
  seam; the list is built once and each render rebinds its rows, building none).

The page's Defaults button resets every tab, the player's own lists included: LibKa0s's page reset
has no per-row veto. So its tooltip leads with them: Always show, Never show, the mats moved to another
category, My categories and the category order. It then says the Scale and Opacity drawn here belong to
the General page > Master controls and are not reset here. Because it reaches those lists, the button
confirms first (options-ui-§13): it parks the `TRADECRAFT_RESET_MATSBAR_PAGE` popup (Yes / No, naming the
page and the lists in the tooltip's words) as the page's `defaultsOnClick`, and the press and the accept
both refuse in combat through LibKa0s's `O.RefuseInCombat` (options-ui-§2). The other pages reset on the
click; none of them holds a curated list.

## Tooltips

- **General** (tab, the page's only one): Add TradeCraft to item tooltips (`tooltip.enabled`), Show
  where it comes from (`tooltip.source`) and Show recipes that use it (`tooltip.usedIn`), the block's two
  lines, both on (D-6), Hold Shift for detail (`tooltip.shiftDetail`). The last three dim while the first
  is off, and Hold Shift for detail while Show where it comes from is; each tooltip ends with what it
  needs.

## Shopping and Tracker

- **Shopping and tracker** (tab, the page's only one):
  - *Shopping list*: Open at a vendor (`shop.autoOpen`), Shopping list scale (`shop.scale`, as Recipe
    tree scale).
  - *Tracker*: Say when a tracked craft is ready (`tracker.toast`), Toast duration
    (seconds) (`tracker.toastDuration`, 2 to 30, 8, dimmed while the toast is off; its place,
    `tracker.toastPoint`, is a drag in test mode, drawn by no control and put back by the page's Defaults;
    D-3), Lock the tracker
    (`tracker.locked`), Hide in combat (`tracker.hideInCombat`, off: down at the combat edge, back
    after it, the player's own open or close untouched), Tracker scale (`tracker.scale`, as Recipe tree
    scale), Tracker opacity (`tracker.alpha`, 10% to 100%, 100%; D-2).
  - `char.trackerOpen` (round 5: whether the tracker shows) is a char-scope row drawn by no control
    (`skipRender`), declared last with no subsection: the tracker's close mark, the Recipe tree's
    tracker mark and `/tc track` write it, for this character, and the page's Defaults resets it.
  - `shop.minimized` and `tracker.minimized` (MIN-TC: the window folded to its title bar) are profile
    rows drawn by no control, declared last: each window's minimize mark writes its own, and the
    page's Defaults resets both (the Defaults tooltip names them).
- The waypoint arrow moved to Recipe Tree > Sources in the settings rework (its tab named General until LibKa0s#135's G-31-follow-up).

## Profiles

AceDBOptions drawn by AceConfigDialog into a canvas page, untabbed ([profiles.md](profiles.md)).

## The launcher

The minimap button and broker object (launcher): left-click opens this panel, right-click the menu
Enabled · Locked (the mats bar) · Test mode · Show window (the Recipe tree) · Mats bar · Open settings ·
Open skin selector, each entry onto its verb's own handler. The Show window entry, `/tc toggle` and the key binding share one handler.

## Fixed by design

What the addon draws or times with no setting on purpose, ruled by the owner (*Ruled* names the day and the
settings review's bundle). A review does not ask about a row again unless its *Re-open when* has happened.
A new fixed element is added here with its reason, or gets a setting.

| Element | Where | Fixed value | Why | Re-open when | Ruled |
|---|---|---|---|---|---|
| Have mats chip over the recipe list | `modules/RecipeList.lua`, `buildChip` | shown | It is the filter's only switch; hiding it would strand the filter | The filter gets a key or a command | 2026-12-31, settings/2026-12-30 |
| Buttons under the reagents | `modules/ReagentBadges.lua`, `buildButtons` | shown | They are how a player opens the tree and fills the shopping list | A player asks to hide them | 2026-12-31, settings/2026-12-30 |
| Recipe tree side button | `modules/TreeReopen.lua`, `buildSideTab` | shown, sized like its neighbors | It is the way back to a closed tree and matches the game's side tabs | The documented deviation for its art is reopened | 2026-12-31, settings/2026-12-30 |
| Font size of the count on a recipe row | `core/Constants.lua`, `C.RECIPE_LIST.PIP_FONT_SIZE` | 9 | Every count draws at one size, the owner's call when it was built, and it has to fit the game's row | The game's rows get taller | 2026-12-31, settings/2026-12-30 |
| Recipe tree size and columns | `core/Constants.lua`, `C.RECIPE_TREE` (`W`, `FLOAT_H`, `TREE_W`) | 820 by 480, 330 tree pane | Layout of a two-pane window; scale covers its size | A player asks for a resizable tree | 2026-12-31, settings/2026-12-30 |
| Shopping window width and rows | `core/Constants.lua`, `C.SHOP_WINDOW` (`WIDTH`, `ROWS_MAX`) | 300 px, 12 rows | Layout inside the window; what a vendor sells comes first | A player's list passes 12 often | 2026-12-31, settings/2026-12-30 |
| Tracker width and row heights | `core/Constants.lua`, `C.TRACKER` (`WIDTH`, `BAND_H`, `LEAF_H`) | 310 px, 26 and 36 px | The title has to clear four marks; scale covers its size | A mark leaves the title band | 2026-12-31, settings/2026-12-30 |
| Ready to craft toast size | `core/Constants.lua`, `C.TRACKER` (`TOAST_W`, `TOAST_H`) | 360 by 72 | Four lines of text are laid for it | The card's lines change | 2026-12-31, settings/2026-12-30 |
| Mats bar header height, least width and flyout padding | `core/Constants.lua`, `C.MATS_BAR` (`HEADER_H`, `MIN_WIDTH`, `FLY_PAD`) | 24, 160 and 4 px | The title and two icons need that room | The header's content changes | 2026-12-31, settings/2026-12-30 |
| Darkening of an icon held only elsewhere | `core/Constants.lua`, `C.MATS_BAR.AWAY_SHADE` | 0.6 | A state mark that must read the same beside every skin | A player cannot tell the two apart | 2026-12-31, settings/2026-12-30 |
| Profession chooser layout | `modules/ProfessionChooser.lua` | fixed | A dialog answered once per profile | The chooser gains a third choice | 2026-12-31, settings/2026-12-30 |
| Deepest sub-recipe level | `modules/Craftability.lua`, `Craft.MAX_DEPTH` | 4 | It bounds the work of one tree, and Sub-recipe depth picks any level up to it | A player needs a fifth level | 2026-12-31, settings/2026-12-30 |
| Most crafts at once | `core/Constants.lua`, `C.TREE.QTY_MAX` | 99 | A ceiling against a typing slip; no player crafts more in one go | A player asks for more | 2026-12-31, settings/2026-12-30 |
| Player-made categories | `core/Constants.lua`, `C.MATS_BAR` (`CUSTOM_MAX`, `NAME_MAX`) | 12, names of 24 letters | Keeps the bar and its menus on screen | A player reaches 12 | 2026-12-31, settings/2026-12-30 |
| Auction house's cut | `core/Constants.lua`, `C.PRICES.AUCTION_CUT` | 5% | The game's own fee, not a preference | The game changes its fee | 2026-12-31, settings/2026-12-30 |
| Wait after a purchase | `core/Constants.lua`, `C.SHOP_WINDOW.BUY_SETTLE` | 1.5 seconds | Stops a second click from buying the same mats again | The game confirms a purchase sooner | 2026-12-31, settings/2026-12-30 |
| Lines in tooltips and source lists | `modules/Tooltip.lua`, `MAX_SOURCES`; `core/Constants.lua`, `C.SHOP_WINDOW.TIP_FOR_MAX` and `C.TAUGHT.TIP_ROWS` | 12 sources, 8 recipes, 8 teachers | A longer tooltip leaves the screen; the rest is counted as +N more | A player asks for the full list | 2026-12-31, settings/2026-12-30 |
| Work timings: passes, slices and polls | `core/Constants.lua`, `C.RECIPE_LIST` (`PASS_DELAY`, `SLICE_MS`, `HOVER_POLL`, `NAME_RECHECK`) | 0.25 s, 2 ms, 0.05 s, 0.25 s | They keep the list inside the frame budget and mean nothing to a player | The performance budgets change | 2026-12-31, settings/2026-12-30 |
