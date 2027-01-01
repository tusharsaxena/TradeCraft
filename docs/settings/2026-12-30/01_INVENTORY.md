# 01 Inventory: Ka0s TradeCraft settings (2026-12-30)

- **Addon:** TradeCraft 2.2.0 at `a4908ed`, branch `feat/2026-12-30-pre-release`
- **Clients:** Forever (interface 16001)
- **Vendored library:** LibKa0s v1.150.0
- **Standard:** v2.153.1
- **Earlier bundle:** `docs/settings-rework/2026-12-09/` (rulings in its `APPROVAL.md`)
- **Baseline:** 1085 tests passed, 0 failed, 1 skipped; luacheck 0 / 0 in 145 files; the seed tests pass
- **Sources:** the schema as the headless harness loads it, and the code. No screenshot was asked for or used.

Marks: `R:` a settings row, `T:` a skin token, `L:` the library, `K:` a `Kit.skinValues` row, `F` a candidate for the fixed-by-design list, `/:` a slash command, `—` no control. *hot* means read on a per-row, per-frame or per-tooltip path.

## Rows

142 schema rows: 114 drawn by the page flow and 28 drawn by a host tab, an editor or no control. The profile page is AceDBOptions.

Stored paths, not keys, are listed. A blank Section means the row stands under no heading.

| # | Page | Tab | Section | Path | Type | Label (chars) | Default | Min / max / step | Flags | Composed by | Declared at | Read by | Changes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | general | Master controls |  | `enabled` | bool | Enable Ka0s TradeCraft (22) | true |  | startsLine | library MasterControls | `settings/General.lua (MasterControls)` | core (stand-down) | whole addon |
| 2 | general | Master controls |  | `visibility` | string | General visibility (18) | always (Always) |  |  | library MasterControls | `settings/General.lua (MasterControls)` | MatsBar visibleNow | mats bar |
| 3 | general | Master controls |  | `scale` | number | Master scale (12) | 1 | 0.5 / 2 / 0.05 | startsLine | library MasterControls | `settings/General.lua (MasterControls)` | MatsBar | mats bar |
| 4 | general | Master controls |  | `alpha` | number | Master opacity (14) | 1 | 0 / 1 / 0.05 | pct | library MasterControls | `settings/General.lua (MasterControls)` | MatsBar MB.Alpha | mats bar |
| 5 | general | Master controls |  | `locked` | bool | Lock frame (10) | true |  | startsLine | library MasterControls | `settings/General.lua (MasterControls)` | MatsBar, header | mats bar |
| 6 | general | Master controls |  | `state.debugConsole` | bool | Debug console (13) | nil |  |  | library MasterControls | `settings/General.lua (MasterControls)` | library DebugLog | debug console |
| 7 | general | Master controls |  | `global.minimap.shown` | bool | Minimap button (14) | true |  | startsLine | library MasterControls | `settings/General.lua (MasterControls)` | library Launcher | minimap button |
| 8 | general | Master controls |  | `state.testMode` | bool | Test mode (9) | false |  |  | library MasterControls | `settings/General.lua (MasterControls)` | TestMode | every surface |
| 9 | general | Master controls |  | `announceLoad` | bool | Announce load-time indexing in chat (35) | true |  | startsLine | host | `settings/General.lua:64` | core/AnnounceSetup.lua | one chat line |
| 10 | general | Window |  | `general.fade` | bool | Fade windows and displays (25) | true |  |  | library FadeRows | `settings/General.lua:126` | core/WidgetsSetup.lua (fader) | windows and displays |
| 11 | general | Window |  | `general.fadeIn` | number | Fade-in duration (s) (20) | 0.2 | 0 / 1 / 0.05 | disabledIf | library FadeRows | `settings/General.lua:126` | core/WidgetsSetup.lua (fader) | windows and displays |
| 12 | general | Window |  | `general.fadeOut` | number | Fade-out duration (s) (21) | 0.2 | 0 / 1 / 0.05 | disabledIf | library FadeRows | `settings/General.lua:126` | core/WidgetsSetup.lua (fader) | windows and displays |
| 13 | general | Window |  | `general.toolScale` | number | Tool window scale (17) | 1 | 0.5 / 2 / 0.05 |  | library FadeRows | `settings/General.lua:126` | core/WidgetsSetup.lua (fader) | windows and displays |
| 14 | general | Skin (key Appearance) |  | `skin.source` | string | Skin source (11) | ka0s (Ka0s skins) |  | skipRender | host, drawn by the library tab | `settings/General.lua:152` | library Skin | every surface |
| 15 | general | Skin (key Appearance) |  | `skin.skin` | string | Skin (4) | forever (WoW Forever) |  | skipRender | host, drawn by the library tab | `settings/General.lua:157` | library Skin | every surface |
| 16 | general | Skin (key Appearance) |  | `skin.ignorePanel` | bool | Ignore settings panel (21) | true |  | skipRender | host, drawn by the library tab | `settings/General.lua:162` | library Skin | every surface |
| 17 | general | Skin (key Appearance) |  | `skin.ignoreFonts` | bool | Ignore fonts (12) | false |  | skipRender | host, drawn by the library tab | `settings/General.lua:166` | library Skin | every surface |
| 18 | general | Skin (key Appearance) |  | `skin.font` | string | Font (4) |  |  | skipRender | host, drawn by the library tab | `settings/General.lua:170` | library Skin | every surface |
| 19 | general | Skin (key Appearance) |  | `skin.texture` | string | Texture (7) |  |  | skipRender | host, drawn by the library tab | `settings/General.lua:174` | library Skin | every surface |
| 20 | general | Skin (key Appearance) |  | `skin.outline` | string | Font outline (12) | hud (HUD text only) |  | skipRender | host, drawn by the library tab | `settings/General.lua:178` | library Skin | every surface |
| 21 | general | Skin (key Appearance) |  | `skin.pickerSeen` | bool | Skin picker seen (16) | false |  | skipRender | host, drawn by the library tab | `settings/General.lua:183` | library Skin | every surface |
| 22 | list | Recipe list |  | `list.pips` | bool | Show mats pips (14) | true |  |  | host | `settings/Pages.lua:59` | RecipeList | recipe rows |
| 23 | list | Recipe list |  | `list.filterMode` | string | Have mats filter (16) | dim (Dim) |  |  | host | `settings/Pages.lua:61` | nothing yet: Hide acts as Dim | recipe rows |
| 24 | list | Recipe list |  | `list.elsewhere` | bool | Count the bank and alts (23) | true |  | disabledIf | host | `settings/Pages.lua:74` | Holdings | pips, tree, shopping list |
| 25 | list | Recipe list |  | `profession.owner` | string | Profession window (17) | ask (Ask when the window opens) |  | disabledIf | host | `settings/Pages.lua:80` | ProfessionChoice | recipe rows |
| 26 | tree | Recipe tree | Window | `tree.open` | bool | Open the Recipe tree with the Professions window (48) | true |  |  | host | `settings/Pages.lua:93` | RecipeTree | Recipe tree window |
| 27 | tree | Recipe tree | Window | `tree.dock` | bool | Dock beside the Professions window (34) | true |  |  | host | `settings/Pages.lua:95` | RecipeTree | Recipe tree window |
| 28 | tree | Recipe tree | Window | `tree.locked` | bool | Lock the Recipe tree (20) | false |  |  | host | `settings/Pages.lua:97` | RecipeTree | Recipe tree window |
| 29 | tree | Recipe tree | Window | `tree.altClick` | bool | Alt+click opens the Recipe tree (31) | true |  |  | host | `settings/Pages.lua:99` | RecipeTree | Recipe tree window |
| 30 | tree | Recipe tree | What it shows | `tree.depth` | number | Sub-recipe depth (16) | 4 | 1 / 4 / 1 |  | host | `settings/Pages.lua:102` | TreeModel, Tracker | Recipe tree |
| 31 | tree | Recipe tree | What it shows | `tree.showPredicted` | bool | Show predicted yield (20) | true |  |  | host | `settings/Pages.lua:104` | TreeModel | Recipe tree |
| 32 | tree | Recipe tree | Sources | `tree.fullDB` | string | Load ForeverDB_Full (19) | tree (When the Recipe tree first opens) |  |  | host | `settings/Pages.lua:107` | RecipeTree | data load |
| 33 | tree | Recipe tree | Sources | `waypoint.provider` | string | Show waypoints with (19) | auto (Automatic) |  |  | library ProviderRow | `settings/Pages.lua:35` | core/WaypointSetup.lua | arrow, TomTom or chat |
| 34 | tree | Recipe tree |  | `char.treeFolded` | bool | Fold the Recipe tree's details pane (35) | false |  | skipRender | host | `settings/Pages.lua:122` | RecipeTree | Recipe tree window |
| 35 | tree | Recipe tree |  | `char.treeOpen` | bool | Show the Recipe tree (20) | true |  | skipRender | host | `settings/Pages.lua:129` | RecipeTree | Recipe tree window |
| 36 | tree | Recipe tree |  | `tree.minimized` | bool | Minimize the Recipe tree (24) | false |  | skipRender | host | `settings/Pages.lua:134` | RecipeTree | Recipe tree window |
| 37 | bar | General |  | `bar.enabled` | bool | Show the mats bar (17) | true |  |  | host | `settings/PageMatsBar.lua:466` | MatsBar, MatsBarItems | mats bar |
| 38 | bar | General | Visibility | `bar.show` | string | When the bar shows (18) | always (Always) |  | disabledIf | host | `settings/PageMatsBar.lua:469` | MatsBar | mats bar |
| 39 | bar | General | Visibility | `bar.combatAlpha` | number | Combat opacity (%) (18) | 1 | 0 / 1 / 0.05 | disabledIf pct | host | `settings/PageMatsBar.lua:473` | MatsBar MB.Alpha | mats bar |
| 40 | bar | General | Visibility | `bar.fadeAlpha` | number | Faded opacity (%) (17) | 1 | 0 / 1 / 0.05 | disabledIf pct | host | `settings/PageMatsBar.lua:476` | MatsBar MB.Alpha | mats bar |
| 41 | bar | Layout | Bar | `bar.layout` | string | Layout (6) | bar (Bar) |  | disabledIf | host | `settings/PageMatsBar.lua:90` | MatsBar, MatsBarItems | mats bar |
| 42 | bar | Layout | Bar | `bar.grow` | string | Bar grows (9) | right (Right) |  | disabledIf | host | `settings/PageMatsBar.lua:122` | MatsBar, MatsBarItems | mats bar |
| 43 | bar | Layout | Bar | `bar.wrapAfter` | number | Buttons before wrap (0 = never) (31) | 0 | 0 / 24 / 1 | disabledIf shownWhen | host | `settings/PageMatsBar.lua:125` | MatsBar, MatsBarItems | mats bar |
| 44 | bar | Layout | Bar | `bar.wrapGrow` | string | Wrap grows (10) | down (Down) |  | disabledIf shownWhen | host | `settings/PageMatsBar.lua:128` | MatsBar, MatsBarItems | mats bar |
| 45 | bar | Layout | Bar | `bar.iconSize` | number | Icon size (px) (14) | 46 | 24 / 64 / 1 | disabledIf | host | `settings/PageMatsBar.lua:132` | MatsBarSlot | bar and flyout icons |
| 46 | bar | Layout | Bar | `bar.spacing` | number | Spacing (px) (12) | 4 | 0 / 16 / 1 | disabledIf | host | `settings/PageMatsBar.lua:134` | MatsBar, MatsBarItems | mats bar |
| 47 | bar | Layout | Bar | `bar.padding` | number | Padding (px) (12) | 4 | 0 / 16 / 1 | disabledIf | host | `settings/PageMatsBar.lua:136` | MatsBar, MatsBarItems | mats bar |
| 48 | bar | Layout | Bar | `bar.gridSort` | string | Sort the grid (13) | count (Most held first) |  | disabledIf shownWhen | host | `settings/PageMatsBar.lua:138` | MatsBar, MatsBarItems | mats bar |
| 49 | bar | Layout | Flyout | `bar.flyout` | string | Opens on (8) | hover (On hover) |  | disabledIf shownWhen | host | `settings/PageMatsBar.lua:145` | MatsBarBar, MatsBarSlot | flyout |
| 50 | bar | Layout | Flyout | `bar.flyGrow` | string | Icons grow (10) | auto (Away from the screen edge) |  | disabledIf shownWhen | host | `settings/PageMatsBar.lua:147` | MatsBarBar, MatsBarSlot | flyout |
| 51 | bar | Layout | Flyout | `bar.flyColumnMax` | number | Column holds up to (18) | 6 | 1 / 12 / 1 | disabledIf shownWhen | host | `settings/PageMatsBar.lua:151` | MatsBarBar, MatsBarSlot | flyout |
| 52 | bar | Layout | Flyout | `bar.flyCols` | number | Then rows of (12) | 4 | 1 / 12 / 1 | disabledIf shownWhen | host | `settings/PageMatsBar.lua:153` | MatsBarBar, MatsBarSlot | flyout |
| 53 | bar | Layout | Flyout | `bar.flySort` | string | Sort (4) | count (Biggest stack first) |  | disabledIf shownWhen | host | `settings/PageMatsBar.lua:156` | MatsBarBar, MatsBarSlot | flyout |
| 54 | bar | Layout | Flyout | `bar.flyScale` | number | Flyout scale (%) (16) | 1 | 0.5 / 2 / 0.05 | disabledIf shownWhen pct | host | `settings/PageMatsBar.lua:159` | MatsBarBar | flyout |
| 55 | bar | Layout | Flyout | `bar.flyGap` | number | Gap from the bar (px) (21) | 4 | 0 / 16 / 1 | disabledIf shownWhen | host | `settings/PageMatsBar.lua:161` | MatsBarBar, MatsBarSlot | flyout |
| 56 | bar | Layout | Flyout | `bar.flyCloseDelay` | number | Close after leaving (seconds) (29) | 0.3 | 0 / 2 / 0.1 | disabledIf shownWhen | host | `settings/PageMatsBar.lua:163` | MatsBarBar, MatsBarSlot | flyout |
| 57 | bar | Look | Backdrop and border | `bar.backdrop` | bool | Bar backdrop (12) | true |  | solo disabledIf | host | `settings/PageMatsBar.lua:224` | MatsBar, MatsBarItems | mats bar |
| 58 | bar | Look | Backdrop and border | `bar.backdropColor` | color | Backdrop color (14) | {0,0,0,0.5} |  | startsLine disabledIf | host | `settings/PageMatsBar.lua:224` | MatsBar, MatsBarItems | mats bar |
| 59 | bar | Look | Backdrop and border | `bar.backdropColorClassColor` | bool | Use class color (15) | false |  | disabledIf | host | `settings/PageMatsBar.lua:224` | MatsBar, MatsBarItems | mats bar |
| 60 | bar | Look | Backdrop and border | `bar.backdropColorFromSkin` | bool | Use the skin's color (20) | true |  | disabledIf | host | `settings/PageMatsBar.lua:224` | MatsBar, MatsBarItems | mats bar |
| 61 | bar | Look | Backdrop and border | `bar.border` | bool | Bar border (10) | true |  | solo disabledIf | host | `settings/PageMatsBar.lua:224` | MatsBar, MatsBarItems | mats bar |
| 62 | bar | Look | Backdrop and border | `bar.borderColor` | color | Border color (12) | {0,0,0,1} |  | startsLine disabledIf | host | `settings/PageMatsBar.lua:224` | MatsBar, MatsBarItems | mats bar |
| 63 | bar | Look | Backdrop and border | `bar.borderColorClassColor` | bool | Use class color (15) | false |  | disabledIf | host | `settings/PageMatsBar.lua:224` | MatsBar, MatsBarItems | mats bar |
| 64 | bar | Look | Backdrop and border | `bar.borderColorFromSkin` | bool | Use the skin's color (20) | true |  | disabledIf | host | `settings/PageMatsBar.lua:224` | MatsBar, MatsBarItems | mats bar |
| 65 | bar | Look | Backdrop and border | `bar.borderSize` | number | Border thickness (px, 0 = the skin's) (37) | 0 | 0 / 8 / 1 | disabledIf | host | `settings/PageMatsBar.lua:224` | MatsBar, MatsBarItems | mats bar |
| 66 | bar | Look | Backdrop and border | `bar.header` | bool | Show header (11) | true |  | solo disabledIf | host | `settings/PageMatsBar.lua:230` | MatsBarHeader | bar header |
| 67 | bar | Look | Flyout | `bar.flyOwnLook` | bool | Give the flyout its own backdrop and border (43) | false |  | solo disabledIf shownWhen | host | `settings/PageMatsBar.lua:244` | MatsBarBar, MatsBarSlot | flyout |
| 68 | bar | Look | Flyout | `bar.flyBackdrop` | bool | Flyout backdrop (15) | true |  | solo disabledIf shownWhen | host | `settings/PageMatsBar.lua:247` | MatsBarBar, MatsBarSlot | flyout |
| 69 | bar | Look | Flyout | `bar.flyBackdropColor` | color | Backdrop color (14) | {0,0,0,0.5} |  | startsLine disabledIf shownWhen | host | `settings/PageMatsBar.lua:247` | MatsBarBar, MatsBarSlot | flyout |
| 70 | bar | Look | Flyout | `bar.flyBackdropColorClassColor` | bool | Use class color (15) | false |  | disabledIf shownWhen | host | `settings/PageMatsBar.lua:247` | MatsBarBar, MatsBarSlot | flyout |
| 71 | bar | Look | Flyout | `bar.flyBackdropColorFromSkin` | bool | Use the skin's color (20) | true |  | disabledIf shownWhen | host | `settings/PageMatsBar.lua:247` | MatsBarBar, MatsBarSlot | flyout |
| 72 | bar | Look | Flyout | `bar.flyBorder` | bool | Flyout border (13) | true |  | solo disabledIf shownWhen | host | `settings/PageMatsBar.lua:247` | MatsBarBar, MatsBarSlot | flyout |
| 73 | bar | Look | Flyout | `bar.flyBorderColor` | color | Border color (12) | {0,0,0,1} |  | startsLine disabledIf shownWhen | host | `settings/PageMatsBar.lua:247` | MatsBarBar, MatsBarSlot | flyout |
| 74 | bar | Look | Flyout | `bar.flyBorderColorClassColor` | bool | Use class color (15) | false |  | disabledIf shownWhen | host | `settings/PageMatsBar.lua:247` | MatsBarBar, MatsBarSlot | flyout |
| 75 | bar | Look | Flyout | `bar.flyBorderColorFromSkin` | bool | Use the skin's color (20) | true |  | disabledIf shownWhen | host | `settings/PageMatsBar.lua:247` | MatsBarBar, MatsBarSlot | flyout |
| 76 | bar | Look | Flyout | `bar.flyBorderSize` | number | Border thickness (px, 0 = the skin's) (37) | 0 | 0 / 8 / 1 | disabledIf shownWhen | host | `settings/PageMatsBar.lua:247` | MatsBarBar, MatsBarSlot | flyout |
| 77 | bar | Look | Slots | `bar.slotBorder` | string | Slot border color (17) | skin (The border color below) |  | disabledIf | host | `settings/PageMatsBar.lua:400` | MatsBarSlot | bar and flyout icons |
| 78 | bar | Look | Slots | `bar.slotBorderStyle` | string | Border style (12) | Solid |  | startsLine disabledIf | library BorderGroup | `settings/PageMatsBar.lua:388` | MatsBarSlot | bar and flyout icons |
| 79 | bar | Look | Slots | `bar.slotBorderSize` | number | Border thickness (px, 0 = the skin's) (37) | 0 | 0 / 16 / 1 | disabledIf | library BorderGroup | `settings/PageMatsBar.lua:388` | MatsBarSlot | bar and flyout icons |
| 80 | bar | Look | Slots | `bar.slotBorderColor` | color | Border color (12) | {0,0,0,1} |  | startsLine disabledIf | library BorderGroup | `settings/PageMatsBar.lua:388` | MatsBarSlot | bar and flyout icons |
| 81 | bar | Look | Slots | `bar.slotUseClassColorBorder` | bool | Use class color (15) | false |  | disabledIf | library BorderGroup | `settings/PageMatsBar.lua:388` | MatsBarSlot | bar and flyout icons |
| 82 | bar | Look | Slots | `bar.slotBorderStyleFromSkin` | bool | Use the skin's border (21) | true |  | startsLine disabledIf | library BorderGroup | `settings/PageMatsBar.lua:388` | MatsBarSlot | bar and flyout icons |
| 83 | bar | Look | Slots | `bar.slotBorderColorFromSkin` | bool | Use the skin's color (20) | true |  | disabledIf | library BorderGroup | `settings/PageMatsBar.lua:388` | MatsBarSlot | bar and flyout icons |
| 84 | bar | Look | Slots | `bar.slotBg` | color | Background color (16) | {0,0,0,0.5} |  | startsLine disabledIf | library ColorPair | `settings/PageMatsBar.lua:391` | MatsBarSlot | bar and flyout icons |
| 85 | bar | Look | Slots | `bar.slotBgClassColor` | bool | Use class color (15) | false |  | disabledIf | library ColorPair | `settings/PageMatsBar.lua:391` | MatsBarSlot | bar and flyout icons |
| 86 | bar | Look | Slots | `bar.slotBgFromSkin` | bool | Use the skin's color (20) | true |  | startsLine disabledIf | library ColorPair | `settings/PageMatsBar.lua:391` | MatsBarSlot | bar and flyout icons |
| 87 | bar | Look | Slots | `bar.iconZoom` | number | Icon zoom (%) (13) | 8 | 8 / 25 / 1 | disabledIf | host | `settings/PageMatsBar.lua:406` | MatsBarSlot | bar and flyout icons |
| 88 | bar | Look | Slots | `bar.counts` | bool | Show counts (11) | true |  | disabledIf | host | `settings/PageMatsBar.lua:409` | MatsBarSlot | count number |
| 89 | bar | Look | Slots | `bar.labels` | bool | Show category names (19) | true |  | disabledIf | host | `settings/PageMatsBar.lua:411` | MatsBarSlot | category names |
| 90 | bar | Look | Slots | `bar.labelText` | string | Label text (10) | name (Category name) |  | disabledIf | host | `settings/PageMatsBar.lua:413` | MatsBarSlot | category names |
| 91 | bar | Look | Slots | `bar.labelPoint` | string | Label position (14) | below (Below the slot) |  | disabledIf | host | `settings/PageMatsBar.lua:415` | MatsBarSlot | category names |
| 92 | bar | Look | Slots | `bar.labelSize` | number | Label size (10) | 10 | 6 / 16 / 1 | disabledIf | host | `settings/PageMatsBar.lua:417` | MatsBarSlot | category names |
| 93 | bar | Look | Slots | `bar.accents` | bool | Category accents (16) | false |  | disabledIf | host | `settings/PageMatsBar.lua:420` | MatsBarSlot | category names |
| 94 | bar | Look | Bags count | `bar.countFont` | string | Font (4) | Ka0s Prototype |  | startsLine disabledIf | library FontGroup | `settings/PageMatsBar.lua:334` | MatsBarSlot | count number |
| 95 | bar | Look | Bags count | `bar.countFontSize` | number | Font size (9) | 12 | 6 / 32 / 1 | disabledIf | library FontGroup | `settings/PageMatsBar.lua:334` | MatsBarSlot | count number |
| 96 | bar | Look | Bags count | `bar.countFontColor` | color | Font color (10) | {1,1,1,1} |  | startsLine disabledIf | library FontGroup | `settings/PageMatsBar.lua:334` | MatsBarSlot | count number |
| 97 | bar | Look | Bags count | `bar.countUseClassColorFont` | bool | Use class color (15) | false |  | disabledIf | library FontGroup | `settings/PageMatsBar.lua:334` | MatsBarSlot | count number |
| 98 | bar | Look | Bags count | `bar.countFontFlags` | string | Font flags (10) | @skin (From skin) |  | disabledIf | library FontGroup | `settings/PageMatsBar.lua:334` | MatsBarSlot | count number |
| 99 | bar | Look | Bags count | `bar.countFontShadow` | bool | Font shadow (11) | false |  | disabledIf | library FontGroup | `settings/PageMatsBar.lua:334` | MatsBarSlot | count number |
| 100 | bar | Look | Bags count | `bar.countFontFromSkin` | bool | Use the skin's font (19) | true |  | startsLine disabledIf | library FontGroup | `settings/PageMatsBar.lua:334` | MatsBarSlot | count number |
| 101 | bar | Look | Bags count | `bar.countFontColorFromSkin` | bool | Use the skin's color (20) | true |  | disabledIf | library FontGroup | `settings/PageMatsBar.lua:334` | MatsBarSlot | count number |
| 102 | bar | Look | Bags count | `bar.countFontShadowFromSkin` | bool | Use the skin's shadow (21) | true |  | startsLine disabledIf | library FontGroup | `settings/PageMatsBar.lua:334` | MatsBarSlot | count number |
| 103 | bar | Look | Bags count | `bar.countPoint` | string | Count position (14) | BOTTOMRIGHT (Bottom right) |  | startsLine disabledIf | host | `settings/PageMatsBar.lua:450` | MatsBarSlot | count number |
| 104 | bar | Look | Bags count | `bar.countX` | number | X offset (px) (13) | 0 | -20 / 20 / 1 | startsLine disabledIf | host | `settings/PageMatsBar.lua:452` | MatsBarSlot | count number |
| 105 | bar | Look | Bags count | `bar.countY` | number | Y offset (px) (13) | 0 | -20 / 20 / 1 | disabledIf | host | `settings/PageMatsBar.lua:452` | MatsBarSlot | count number |
| 106 | bar | Look | Bags count | `bar.awayGray` | bool | Gray a 0 held only elsewhere (28) | false |  | startsLine disabledIf | host | `settings/PageMatsBar.lua:453` | MatsBarSlot | count number |
| 107 | bar | Look | Account total | `bar.totalFont` | string | Font (4) | Ka0s Prototype |  | startsLine disabledIf | library FontGroup | `settings/PageMatsBar.lua:334` | MatsBarSlot | account total |
| 108 | bar | Look | Account total | `bar.totalFontSize` | number | Font size (9) | 10 | 6 / 32 / 1 | disabledIf | library FontGroup | `settings/PageMatsBar.lua:334` | MatsBarSlot | account total |
| 109 | bar | Look | Account total | `bar.totalFontColor` | color | Font color (10) | {1,1,1,1} |  | startsLine disabledIf | library FontGroup | `settings/PageMatsBar.lua:334` | MatsBarSlot | account total |
| 110 | bar | Look | Account total | `bar.totalUseClassColorFont` | bool | Use class color (15) | false |  | disabledIf | library FontGroup | `settings/PageMatsBar.lua:334` | MatsBarSlot | account total |
| 111 | bar | Look | Account total | `bar.totalFontFlags` | string | Font flags (10) | @skin (From skin) |  | disabledIf | library FontGroup | `settings/PageMatsBar.lua:334` | MatsBarSlot | account total |
| 112 | bar | Look | Account total | `bar.totalFontShadow` | bool | Font shadow (11) | false |  | disabledIf | library FontGroup | `settings/PageMatsBar.lua:334` | MatsBarSlot | account total |
| 113 | bar | Look | Account total | `bar.totalFontFromSkin` | bool | Use the skin's font (19) | true |  | startsLine disabledIf | library FontGroup | `settings/PageMatsBar.lua:334` | MatsBarSlot | account total |
| 114 | bar | Look | Account total | `bar.totalFontColorFromSkin` | bool | Use the skin's color (20) | true |  | disabledIf | library FontGroup | `settings/PageMatsBar.lua:334` | MatsBarSlot | account total |
| 115 | bar | Look | Account total | `bar.totalFontShadowFromSkin` | bool | Use the skin's shadow (21) | true |  | startsLine disabledIf | library FontGroup | `settings/PageMatsBar.lua:334` | MatsBarSlot | account total |
| 116 | bar | Look | Account total | `bar.totalPoint` | string | Total position (14) | stack (Under the count) |  | startsLine disabledIf | host | `settings/PageMatsBar.lua:458` | MatsBarSlot | account total |
| 117 | bar | Look | Account total | `bar.totalX` | number | X offset (px) (13) | 0 | -20 / 20 / 1 | startsLine disabledIf | host | `settings/PageMatsBar.lua:461` | MatsBarSlot | account total |
| 118 | bar | Look | Account total | `bar.totalY` | number | Y offset (px) (13) | 0 | -20 / 20 / 1 | disabledIf | host | `settings/PageMatsBar.lua:461` | MatsBarSlot | account total |
| 119 | bar | Items |  | `bar.mode` | string | Bar shows (9) | held (Every mat I hold, minus Never show) |  | disabledIf | host | `settings/PageMatsBarItems.lua:115` | MatsBar, MatsBarItems | mats bar |
| 120 | bar | Items |  | `bar.always` | map | Always show (11) | empty |  | skipRender disabledIf | host | `settings/PageMatsBarItems.lua:118` | MatsBar, MatsBarItems | mats bar |
| 121 | bar | Items |  | `bar.hidden` | map | Never show (10) | empty |  | skipRender disabledIf | host | `settings/PageMatsBarItems.lua:120` | MatsBar, MatsBarItems | mats bar |
| 122 | bar | Items |  | `bar.catOf` | map | Category for an item (20) | empty |  | skipRender disabledIf | host | `settings/PageMatsBarItems.lua:122` | MatsBar, MatsBarItems | mats bar |
| 123 | bar | Items |  | `bar.custom` | map | My categories (13) | empty |  | skipRender disabledIf | host | `settings/PageMatsBarItems.lua:124` | MatsBar, MatsBarItems | mats bar |
| 124 | bar | Items |  | `bar.account` | bool | Count the whole account (23) | true |  | disabledIf | host | `settings/PageMatsBarItems.lua:128` | MatsBar, MatsBarItems | mats bar |
| 125 | bar | Items |  | `bar.where.bags` | bool | Bags (4) | true |  | skipRender disabledIf | host | `settings/PageMatsBarItems.lua:131` | MatsBar, MatsBarItems | mats bar |
| 126 | bar | Items |  | `bar.where.bank` | bool | Bank (4) | true |  | skipRender disabledIf | host | `settings/PageMatsBarItems.lua:131` | MatsBar, MatsBarItems | mats bar |
| 127 | bar | Items |  | `bar.where.mail` | bool | Mail (4) | true |  | skipRender disabledIf | host | `settings/PageMatsBarItems.lua:131` | MatsBar, MatsBarItems | mats bar |
| 128 | bar | Items |  | `bar.where.auctions` | bool | Auctions (8) | true |  | skipRender disabledIf | host | `settings/PageMatsBarItems.lua:131` | MatsBar, MatsBarItems | mats bar |
| 129 | bar | Items |  | `bar.where.altBags` | bool | Alts' bags (10) | true |  | skipRender disabledIf | host | `settings/PageMatsBarItems.lua:131` | MatsBar, MatsBarItems | mats bar |
| 130 | bar | Items |  | `bar.where.altBank` | bool | Alts' banks (11) | true |  | skipRender disabledIf | host | `settings/PageMatsBarItems.lua:131` | MatsBar, MatsBarItems | mats bar |
| 131 | bar | Items |  | `bar.where.altMail` | bool | Alts' mail (10) | true |  | skipRender disabledIf | host | `settings/PageMatsBarItems.lua:131` | MatsBar, MatsBarItems | mats bar |
| 132 | bar | Items |  | `bar.where.altAuctions` | bool | Alts' auctions (14) | true |  | skipRender disabledIf | host | `settings/PageMatsBarItems.lua:131` | MatsBar, MatsBarItems | mats bar |
| 133 | bar | Items |  | `bar.whereOrder` | map | Locations (9) | {bags,bank,mail,auctions,altBags,altBank,altMail,altAuctions} |  | skipRender disabledIf | host | `settings/PageMatsBarItems.lua:134` | MatsBar, MatsBarItems | mats bar |
| 134 | bar | Order |  | `bar.order` | map | Category order (14) | {Herb,Ore,Bar,Stone,Cloth,Leather,Meat,Fish,Egg,Spice,Elemental,Enchant,Parts,Other} |  | skipRender | host | `settings/PageMatsBar.lua:519` | MatsBar, MatsBarItems | mats bar |
| 135 | tooltip | General |  | `tooltip.enabled` | bool | Add TradeCraft to item tooltips (31) | true |  |  | host | `settings/Pages.lua:146` | Tooltip | item tooltips |
| 136 | tooltip | General |  | `tooltip.shiftDetail` | bool | Hold Shift for detail (21) | true |  | disabledIf | host | `settings/Pages.lua:148` | Tooltip | item tooltips |
| 137 | shop | Shopping and tracker | Shopping list | `shop.autoOpen` | bool | Open at a vendor (16) | true |  |  | host | `settings/Pages.lua:162` | Shopping, ShoppingWindow | shopping window |
| 138 | shop | Shopping and tracker | Tracker | `tracker.toast` | bool | Say when a tracked craft is ready (33) | true |  |  | host | `settings/Pages.lua:166` | Tracker | tracker |
| 139 | shop | Shopping and tracker | Tracker | `tracker.locked` | bool | Lock the tracker (16) | false |  |  | host | `settings/Pages.lua:168` | Tracker | tracker |
| 140 | shop | Shopping and tracker |  | `char.trackerOpen` | bool | Show the tracker (16) | true |  | skipRender | host | `settings/Pages.lua:174` | Tracker | tracker |
| 141 | shop | Shopping and tracker |  | `shop.minimized` | bool | Minimize the shopping list (26) | false |  | skipRender | host | `settings/Pages.lua:179` | Shopping, ShoppingWindow | shopping window |
| 142 | shop | Shopping and tracker |  | `tracker.minimized` | bool | Minimize the tracker (20) | false |  | skipRender | host | `settings/Pages.lua:183` | Tracker | tracker |

The tooltips are in the words table of `03_PROPOSAL.md`, today beside proposed. Three rows drawn by the flow with no path of their own repeat a Master control: Opacity under Mats bar > General > Visibility, Scale under Mats bar > Layout > Bar (`settings/PageMatsBar.lua`, `mirror`).

## Elements a player sees

| Element | Where | Today | Control |
|---|---|---|---|
| Recipe row: craftable count (pip) | `modules/RecipeList.lua:827` | shown | R: `list.pips`, hot |
| Recipe row: pip font size | `modules/RecipeList.lua:802` | 9 | F |
| Recipe row: profit per craft | `modules/RecipeList.lua:848` | shown with the pips | — (rides `list.pips`), hot |
| Recipe row: name in its difficulty color | `modules/RecipeList.lua:763` | on | T: color; — for whether it is colored, hot |
| Recipe row: owned count after the name | `modules/RecipeList.lua:863` | shown with the pips | R: `list.elsewhere`, `list.pips`, hot |
| Have mats chip | `modules/RecipeList.lua:961` | shown over the list | F |
| Reagent source badge | `modules/ReagentBadges.lua:262` | shown on every reagent | — |
| Buttons under the reagents (Recipe tree, Add to shopping list) | `modules/ReagentBadges.lua:313` | shown | F |
| Recipe tree side button | `modules/TreeReopen.lua:132` | shown while the Professions window is | F (documented deviation for its art) |
| Recipe tree window: size | `core/Constants.lua:83` | 820 wide, 480 tall floating | — |
| Recipe tree window: scale | `modules/RecipeTree.lua:370` | 1 | — |
| Recipe tree window: place, lock, dock, fold | `modules/RecipeTree.lua:187` | center, unlocked, docked | R: `tree.dock`, `tree.locked`; marks on its title bar |
| Shopping window: scale | `modules/ShoppingWindow.lua:480` | 1 | — |
| Shopping window: rows shown | `core/Constants.lua:240` | 12 | F |
| Tracker: scale, opacity, combat | `modules/Tracker.lua:397` | 1, 100%, always | — |
| Tracker: place and lock | `modules/Tracker.lua:397` | dragged | R: `tracker.locked` |
| Ready to craft toast: whether it shows | `modules/Tracker.lua:115` | on | R: `tracker.toast` |
| Ready to craft toast: time on screen | `modules/TrackerToast.lua:215` | 8 seconds (the library default) | — |
| Ready to craft toast: place | `modules/TrackerToast.lua:215` | the library default | — |
| Ready to craft toast: size | `core/Constants.lua:253` | 360 by 72 | F |
| Item tooltip: source line | `modules/Tooltip.lua:197` | shown | —, hot |
| Item tooltip: Used in line | `modules/Tooltip.lua:219` | shown | —, hot |
| Mats bar: size, look, flyout, counts, names | `modules/MatsBarSlot.lua` | see rows | R: `bar.*`, T: HUD tokens, hot |
| Mats bar: header strip | `modules/MatsBarHeader.lua` | 24 px tall | R: `bar.header`; height F |
| Mats bar: darkening of an icon held only elsewhere | `core/Constants.lua:226` | 0.6 | F |
| Profession chooser: size and layout | `modules/ProfessionChooser.lua` | fixed | F; its EllesmereUI sample colors K: |
| Skill bar gloss | `modules/TreeCardBar.lua:85` | white base | T: `tc.barGloss*`, K: |
| Waypoint arrow | `core/WaypointSetup.lua:66` | the library's | R: `waypoint.provider`, L: |
| Every other color, font, border and background | `core/SkinSetup.lua:99` | Ka0s skin | T: `tc.*` and shared tokens |

## Behaviors with a knob

| Knob | Where | Today | Control |
|---|---|---|---|
| Sub-recipe depth, upper limit | `modules/Craftability.lua:31` | 4 | F |
| Most crafts asked for at once | `core/Constants.lua:128` | 99 | F |
| Player-made categories and their name length | `core/Constants.lua:224` | 12, 24 letters | F |
| Auction house's cut in the profit | `core/Constants.lua:183` | 5% | F |
| Wait after a purchase before the next click counts | `core/Constants.lua:240` | 1.5 s | F |
| Recipes listed in a shopping row tooltip | `core/Constants.lua:239` | 8 | F |
| Sources listed while Shift is held | `modules/Tooltip.lua:67` | 12 | F |
| Pattern sources ranked by distance, and listed | `core/Constants.lua:160` | 40, 8 | F |
| Recipe list work: pass delay and slice | `core/Constants.lua:268` | 0.25 s, 2 ms | F, hot |
| Hover and name color polls | `core/Constants.lua:286` | 0.05 s, 0.25 s | F, hot |
| Flyout close delay after crossing the header | `core/Constants.lua:222` | at least 0.3 s | F; the ordinary delay is R: `bar.flyCloseDelay` |
| When the shopping list opens by itself | `modules/Shopping.lua:290` | once a visit | R: `shop.autoOpen` |
| Which addon answers account counts | `modules/Holdings.lua` | Loot History, else Syndicator | R: `list.elsewhere`, `bar.account` |

## Density

The ceiling is 12 rows to a section and 6 sections to a tab (options-ui-§34).

| Page | Tab | Rows by section |
|---|---|---|
| General | Master controls | 9 and 2 buttons |
| General | Window | 4 |
| Recipe list | Recipe list | 4 |
| Recipe tree | Recipe tree | Window 4, What it shows 2, Sources 2 |
| Mats bar | General | 1, then Visibility 4 |
| Mats bar | Layout | Bar 9, Flyout 8 (one of the two layouts hides some) |
| Mats bar | Look | Backdrop and border 10, Flyout 10, **Slots 17**, **Bags count 13**, Account total 12 |
| Mats bar | Items | 6 headed editors |
| Mats bar | Order | 1 list |
| Tooltips | General | 2 |
| Shopping and tracker | Shopping and tracker | Shopping list 1, Tracker 2 |

## Renderer rules this layout depends on

- Tabs come from each row's `group`, in declaration order; a host tab is added through the page's `tabs` option.
- A heading draws when `subgroup` changes. A row with no `subgroup` after a headed one is reported as a stray, so an unheaded row leads its tab.
- `skipRender` rows and rows whose `shownWhen` fails are not drawn, and still reset with the page.
- The library adds `Default: <value>.` at hover, and only on rows stamped with `defaultAfter`. Its composers stamp theirs; a hand-written row carries none (`libs/LibKa0s/OptionsDefaultLine.lua:12`).
