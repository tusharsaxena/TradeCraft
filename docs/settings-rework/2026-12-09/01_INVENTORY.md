# Settings rework 2026-12-09: inventory and diagnosis

Phase 1 of `/dev-copilot:wow-settings-rework`, read-only. Checked against the Ka0s WoW Addon Standard
**v2.128.0** (2026-12-08; the sibling `WowAddonStandards` checkout, clean, HEAD `913f5eb` equal to
`origin/master`) and the vendored **LibKa0s v1.129.0**. This is the first settings-rework bundle in this
repo. The newest audit (`docs/audits/2026-12-08/`) has no settings finding; its one settings register row
(options-ui-§16, the Mats bar border block) is read below.

The inventory is built from the row files (`settings/General.lua`, `settings/Pages.lua`,
`settings/PageMatsBar.lua`, `settings/PageMatsBarItems.lua`, `settings/Profiles.lua`), not from
`docs/settings-panel.md`.

## 1. The pages

TOC order of the settings files (`TradeCraft.toc:183-199`): `Schema`, `Slash`, `OptionsSetup`,
`RowMakers`, `General`, `PageMatsBarItems`, `PageMatsBar`, `Pages`, `Profiles`. Pages register in that
order, so the sidebar reads:

| # | Page (title) | Key | Builder | Tabs now | Defaults |
|---|---|---|---|---|---|
| — | Ka0s TradeCraft (landing) | — | library `BuildLandingPage` (`NS.LANDING`, `settings/General.lua:12-19`) | none (exempt, options-ui-§13) | none |
| 1 | General | `general` | `settings/General.lua:150-164` | Master controls, Skin (key `Appearance`), Keybindings | Reset all (`ResetAllTooltip(KEYBINDS_UNCHANGED)`) |
| 2 | Recipe list | `list` | `settings/Pages.lua:147-164` | Recipe list | page |
| 3 | Recipe tree | `tree` | same | Recipe tree | page |
| 4 | Mats bar | `bar` | same, with `BAR_PAGE.opts` and `Park` | Layout, Look, Items, Order | page |
| 5 | Tooltips | `tooltip` | same | Item tooltip | page |
| 6 | Shopping and tracker | `shop` | same | Shopping list, Tracker, Waypoints | page |
| 7 | Profiles | `profiles` | `settings/Profiles.lua` (AceConfigDialog) | none (exempt) | none |

Six sub-pages plus Profiles: **seven** subcategories under the landing page.

Page jumps into the panel: the mats bar's menu and a category's right-click open `bar`
(`modules/MatsBar.lua:406`, `modules/MatsBarSlot.lua:309`); the tracker's and the shopping window's
settings marks open `shop` (`modules/Tracker.lua:292`, `modules/ShoppingWindow.lua:458`); the launcher
and `/tc config` open the landing page (`core/LauncherSetup.lua:51`, `settings/Slash.lua:33`).

## 2. The row inventory

Column key: **Flags** lists `solo` / `skipRender` / `disabledIf` / `shownWhen` (none of the rows carries
`solo` or `shownWhen` today). **Read by** is the first reader outside the row file. **Surface** is what the
row actually changes.

### General (`general`)

| Path | Tab (`group`) | Subsection | Type | Flags | Read by | Surface it changes |
|---|---|---|---|---|---|---|
| `enabled` | Master controls | — | bool (composed) | | `NS.SyncEnabledHold` (`core/LifecycleSetup.lua:24`, wired at `settings/General.lua:64`), `core/LauncherSetup.lua:54` | the whole addon |
| `visibility` | Master controls | — | string (composed) | | `modules/MatsBar.lua:73` | the mats bar (when it shows) |
| `scale` | Master controls | — | number (composed) | | `modules/MatsBar.lua:517` | the mats bar (size); **also drawn on Mats bar > Layout** as a path-less mirror |
| `alpha` | Master controls | — | number (composed) | | `modules/MatsBar.lua:320` | the mats bar (opacity); **also drawn on Mats bar > Look** as a mirror |
| `locked` | Master controls | — | bool (composed) | | `modules/MatsBar.lua:223`, `core/LauncherSetup.lua:56` | the mats bar (drag) |
| `state.debugConsole` | Master controls | — | bool (composed, session) | | `NS.DebugLog:ConsoleCheckbox()` | the debug console |
| `global.minimap.shown` | Master controls | — | bool (composed) | | `NS.Launcher:SetShown` (`settings/General.lua:86-89`) | the minimap button |
| `state.testMode` | Master controls | — | bool (composed, session) | | `NS.ToggleTestMode` (`settings/General.lua:92-95`) | placeholders on the bar, tree, tracker, tooltip |
| *Reset position* / *Reset all settings* | Master controls | — | buttons (`masterTail`, afterGroup) | | `NS.MatsBar.ResetPosition`, `confirmResetAll` | the bar's place; the profile |
| `skin.source` … `skin.outline`, `skin.pickerSeen` (8 rows) | Appearance (host tab, label *Skin*) | — | mixed | all `skipRender` | `NS.ApplySkinChoice` and siblings (`settings/General.lua:113-145`) | every surface's look |
| `NS.BINDINGS` (Show window, Toggle Recipe tree) | Keybindings (host tab, last) | — | library tab | | `H.KeybindingsTab` (`settings/General.lua:149`) | the client's key bindings |

No Sim mode row: TradeCraft ships no simulator (`settings/General.lua:39`).

### Recipe list (`list`), one tab *Recipe list*

| Path | Subsection | Type | Flags | Read by | Surface it changes |
|---|---|---|---|---|---|
| `list.pips` (`settings/Pages.lua:31`) | — | bool | | `modules/RecipeList.lua:690`, `:707`, `:721`, `:742` | the Professions window's recipe list (pips) |
| `list.filterMode` (`:33`) | — | string | | **nothing** (`modules/RecipeList.lua:66-68`: "Hide" dims too) | nothing yet: both values dim (docs/known-limitations.md:93) |
| `list.elsewhere` (`:46`) | — | bool | `disabledIf` (no data addon); function tooltip | `modules/Holdings.lua:83` → `NS.Holdings:Active` | **a data source read by three surfaces**: the recipe list's pips and tooltip (`modules/Craftability.lua:234`, `modules/RecipeList.lua:332-348`), the Recipe tree's Have column and bank/alt chip (`modules/TreeRows.lua:91`, `:131`, `modules/TreeModel.lua:210`), and the shopping list's still-to-buy count (`modules/Shopping.lua:76`) |

### Recipe tree (`tree`), one tab *Recipe tree*

| Path | Subsection | Type | Flags | Read by | Surface it changes |
|---|---|---|---|---|---|
| `tree.dock` (`settings/Pages.lua:53`) | — | bool | | `modules/RecipeTree.lua:116` | the tree window (placement) |
| `tree.locked` (`:55`) | — | bool | | `modules/RecipeTree.lua:128` | the tree window (drag) |
| `tree.open` (`:59`) | — | bool | | `modules/RecipeTree.lua:120` | the tree window (opens with the Professions window) |
| `char.treeFolded` (`:64`) | — | bool (char) | `skipRender` | `modules/RecipeTree.lua` (`ApplyFold`) | the tree window (details pane); **reset by this page's Defaults** |
| `tree.depth` (`:68`) | — | number | | `modules/TreeModel.lua:82` | the tree's contents (display depth; the shopping list reads every level, `modules/Shopping.lua:154`) |
| `tree.fullDB` (`:70`) | — | string | | `modules/TreeView.lua:84`, `:96` | a data load (drop rates and spots the tree's sources show) |
| `tree.showPredicted` (`:74`) | — | bool | | `modules/TreeModel.lua:92` | the tree's contents (yield words) |
| `tree.altClick` (`:76`) | — | bool | | `modules/RecipeTree.lua:719` | how the tree opens (Alt+click on any item link) |
| `char.treeOpen` (`:115`, declared in `shopRows`) | — | bool (char) | `skipRender` | `modules/RecipeTree.lua:120` | the tree window (remembered close); **reset by this page's Defaults** |

### Mats bar (`bar`), four tabs

Every row but `bar.enabled` carries `disabledIf = offOr(...)` (dimmed while the bar is off,
`settings/PageMatsBar.lua:66-70`). Surface for every row: the mats bar HUD unless the column says otherwise.

| Path | Tab | Subsection | Type | Extra flags | Read by |
|---|---|---|---|---|---|
| `bar.enabled` (`:104`) | Layout | Bar | bool | **the page's master switch; no `disabledIf`** | `modules/MatsBar.lua` |
| `bar.layout` (`:106`) | Layout | Bar | string (bar, grid) | | `modules/MatsBar.lua` |
| `bar.grow` (`:108`) | Layout | Bar | string | `onChange = growChanged` | `NS.MatsBar.Look` |
| `bar.wrapAfter` (`:111`) | Layout | Bar | number | dimmed under grid | `NS.MatsBar.Look` |
| `bar.wrapGrow` (`:114`) | Layout | Bar | string | dimmed under grid or at 0 | `NS.MatsBar.Look` |
| `bar.iconSize` (`:118`), `bar.spacing` (`:120`), `bar.padding` (`:122`) | Layout | Bar | number | | `NS.MatsBar.Look` |
| `bar.gridSort` (`:124`) | Layout | Bar | string | grid-only, **live under the bar layout** | `modules/MatsBarGrid.lua` |
| *Scale* mirror of `scale` | Layout | Bar | path-less row | `afterSubgroup[Bar]` (`:389`) | `NS.SetByPath("scale")` |
| `bar.flyout` … `bar.flyCloseDelay` (8 rows, `:130-148`) | Layout | Flyout | mixed | dimmed under grid | `modules/MatsBarBar.lua` |
| `bar.backdrop` (`:158`) | Look | Backdrop and border | bool | | `modules/MatsBar.lua` |
| `bar.backdropColor` (`:159`), `bar.backdropColorFromSkin` (`:162`) | Look | Backdrop and border | color, bool | dimmed while no backdrop | same |
| `bar.border` (`:165`) | Look | Backdrop and border | bool | dimmed while the skin's style wins | same |
| `bar.borderColor` (`:171`), `bar.borderColorFromSkin` (`:173`), `bar.borderSize` (`:175`) | Look | Backdrop and border | color, bool, number | dimmed with no border | same |
| `bar.fadeAlpha` (`:178`) | Look | **Backdrop and border** | number (%) | | `modules/MatsBar.lua:325`: **the whole bar's alpha**, not the backdrop |
| *Opacity* mirror of `alpha` | Look | **Backdrop and border** | path-less row | `afterSubgroup[Backdrop and border]` (`:389`) | `NS.SetByPath("alpha")`: the whole bar's alpha |
| `bar.slotBorder` … `bar.labelSize` (8 rows, `:185-203`) | Look | Slots | mixed | labels and count rows dimmed with their switch | `modules/MatsBarSlot.lua` |
| `bar.show` (`:210`) | Look | When to show | string (always, nocombat, hover) | | `modules/MatsBar.lua:76`, `:324`: **visibility**, alongside General's `visibility` |
| `bar.combatAlpha` (`:214`) | Look | When to show | number (%) | | `modules/MatsBar.lua:322`: the whole bar's alpha |
| `bar.accents` (`:216`) | Look | **Colors (one row)** | bool | | `modules/MatsBarSlot.lua:90`, `:410`: the category name's color |
| `bar.mode` (`settings/PageMatsBarItems.lua:75`) | Items (host tab keyed by the group) | *Which items* (host-drawn `Section`) | string | | `modules/MatsBarItems.lua` |
| `bar.always`, `bar.hidden`, `bar.catOf`, `bar.custom` (`:78-84`) | Items | host-drawn | map | `skipRender`; **player-curated lists** | `modules/MatsBarItems.lua`, `modules/MatsBar.lua` |
| `bar.order` (`settings/PageMatsBar.lua:231`) | Order (host tab keyed by the group) | host-drawn | map | `skipRender`; **player-curated order** | `NS.MatsBar.Order` |

### Tooltips (`tooltip`), one tab *Item tooltip*

| Path | Type | Flags | Read by | Surface |
|---|---|---|---|---|
| `tooltip.enabled` (`settings/Pages.lua:86`) | bool | | `modules/Tooltip.lua:259` | item tooltips outside TradeCraft |
| `tooltip.shiftDetail` (`:88`) | bool | `disabledIf` unless `tooltip.enabled` | `modules/Tooltip.lua:264` | the same block's Shift detail |

### Shopping and tracker (`shop`), three tabs

| Path | Tab | Type | Flags | Read by | Surface |
|---|---|---|---|---|---|
| `shop.autoOpen` (`settings/Pages.lua:97`) | Shopping list | bool | | `modules/Shopping.lua:279` | the shopping window at a vendor |
| `tracker.toast` (`:101`) | Tracker | bool | | `modules/Tracker.lua:104` | a ready message |
| `tracker.locked` (`:103`) | Tracker | bool | | `modules/Tracker.lua:145` | the tracker HUD (drag) |
| `char.trackerOpen` (`:109`) | Tracker | bool (char) | `skipRender` | `modules/Tracker.lua` | the tracker (shown or not); **reset by this page's Defaults** |
| `waypoint.arrow` (`:118`) | Waypoints | bool | | `core/WaypointSetup.lua:124`, `:150` | **what a source click in the Recipe tree does** (`modules/TreeCardList.lua:369`, `modules/TreeView.lua:253`): an arrow, or a chat line |

### Profiles (`profiles`)

AceDBOptions through AceConfigDialog (`settings/Profiles.lua`), untabbed, no Defaults button.

### Library drop-ins, host tabs, hooks

- **Composed:** Master controls (`H.MasterControls`, `settings/General.lua:44-60`), words the composer's,
  four `notes` appended (`:52-57`). Skin tab (`H.AppearanceTab`), Keybindings tab (`H.KeybindingsTab`):
  their page, tab and words are the library's.
- **Host tabs:** Mats bar `Items` and `Order` (`settings/PageMatsBar.lua:388`), each keyed by its group,
  so it takes that group's place in the strip.
- **Hooks:** Mats bar `afterSubgroup = { Bar = mirror(scale), ["Backdrop and border"] = mirror(alpha) }`
  (`:389`). General `afterGroup = { [Master controls] = masterTail }` (`settings/General.lua:159`). No
  `beforeClear`; the Mats bar renderer parks the Order list before it clears (`settings/Pages.lua:155`).
- **Optional-library registration:** only Profiles skips registration (`settings/Profiles.lua:14`) when
  AceDBOptions, AceConfig, AceConfigDialog or AceGUI is missing. Every page with schema rows of its own
  registers unconditionally.
- **Duplicates:** *Scale* and *Opacity* are drawn on General > Master controls and on Mats bar > Layout /
  Look. The ruling is the owner-approved window redo spec, item 8 (`docs/superpowers/specs/2026-12-04-tradecraft-window-redo-design.md:90`,
  `:101`: "icon size, spacing, padding, scale" under Layout and "opacity, and fade when not hovered" under
  Look), built in `4be8b37`. It is a recorded ruling, not a carry-over, so the mirrors stay.
- **Location strings:** no `<Page> > <Tab>` string exists in `locales/enUS.lua`. Two strings name a
  settings location in prose instead: `"%s is hidden from the mats bar. Unhide it on the Mats bar settings
  page."` (`locales/enUS.lua:29`) and `"Always show is empty. Add mats on the Mats bar settings' Items
  tab."` (`:75`). No dependent-row tail (`Needs ...`) exists anywhere.
- **Defaults tooltips** (`settings/Pages.lua:133-142`): Recipe list names "the mats pips and the Have
  mats filter" but not *Count the bank and alts*; Mats bar names "layout, look, hidden mats and category
  order" but not *Always show*, the category moves or *My categories*, and not that the *Scale* and
  *Opacity* drawn there are General's; Recipe tree, Tooltips and Shopping and tracker say only "the
  page's settings", although Recipe tree's and Shopping and tracker's also reset per-character rows
  drawn by no control.

## 3. The renderer's rules (read from `libs/LibKa0s/`)

- **Tab order.** `O.RenderTabbedSchema` partitions the page's rows by `group` in declaration order
  (`OptionsTabbed.lua:45-57`), then adds host tabs: one keyed by a group takes that group's place,
  any other goes before its `before` key or last (`:84-120`). So a page's first tab is the group of
  its first declared row. For the feature pages `NS.SchemaForPage` filters `NS.Schema` by page in
  registration order (`settings/Schema.lua:230-236`), so declaration order inside `Pages.lua` and
  `PageMatsBar.lua` decides.
- **Subsection headings.** `startSubgroup` draws a heading whenever `row.subgroup` differs from the
  last one drawn in this group (`OptionsFlow.lua:107-112`); `startGroup` resets the tracker per group
  (`:91`). A subgroup that comes back after another draws its heading twice. The check runs **before**
  the `skipRender` test (`:367-370`), so a `skipRender` row carrying a new `subgroup` still draws a heading.
- **Rows with no `subgroup`** draw no heading and leave the tracker alone (`:108`): a master switch can
  lead a tab unheaded, and a `skipRender` row with no subgroup does not break a run.
- **Hooks.** `afterSubgroup[name]` fires on the last row of a contiguous run of that subgroup in that
  group, once per render per group (`:181-193`), **including when that last row is `skipRender`**
  (`endSubgroup` runs for every row, `:384`). `afterGroup` fires on a group's last row (`:165-171`). The
  pending line is flushed first, so a hook's widget always opens a fresh line.
- **Pairing.** Two drawn rows share a line; `solo`, `wide`, `startsLine` and `note` open a fresh one
  (`:120`, `:376-380`).
- **Host tabs** draw their own content; neither `afterSubgroup` nor `beforeGroup` reaches one
  (`OptionsTabbed.lua:221-222`).
- **Defaults.** `O.RestoreDefaults(pageKey)` resets **every** row on the page through
  `d.applyDefault`, maps and `skipRender` rows included (`Options.lua:921-940`). There is no per-row
  veto for a page reset; `skipRestoreAll` applies to the global reset only.

## 4. Diagnosis: where a player gets lost

| # | Pattern | Evidence | What the player sees |
|---|---|---|---|
| D-1 | A tab named for one subject holds rows that change another | `bar.fadeAlpha` and the *Opacity* mirror sit under **Look > Backdrop and border** (`settings/PageMatsBar.lua:178`, `:389`) but change the whole bar's alpha (`modules/MatsBar.lua:315-325`) | Looking for "how see-through is the bar", the player finds it under the backdrop's heading, after the border thickness |
| D-2 | One decision's inputs split across pages and tabs | When the bar is seen: General > Master controls > *General visibility* (`modules/MatsBar.lua:73`), Mats bar > Look > When to show > *Show the bar* (`:76`, `:324`), *In combat* (`:322`), and *Fade when not hovered* and *Opacity* under Backdrop and border | Five inputs to one question on two pages and two subsections; the *Show the bar* tooltip has to explain how its *Out of combat only* combines with General's |
| D-3 | A page-wide switch on one tab, its dependents on others with nothing saying where it is | *Show the mats bar* (`bar.enabled`) leads **Layout > Bar** (`:104-105`); every row on Look and every editor on Items is dimmed while it is off (`:66-70`, `settings/PageMatsBarItems.lua:93`), and no tooltip names it | On Look or Items with the bar off, everything is gray and nothing says why |
| D-4 | A color companion paired beside the wrong control | Declaration order pairs `[Bar backdrop][Backdrop color] / [Use the skin's color][Bar border] / [Border color][Use the skin's color] / [Border thickness][Fade when not hovered]` (`:158-178`, two per line, `OptionsFlow.lua:379`) | The backdrop's *Use the skin's color* sits beside *Bar border* and reads as the border's |
| D-5 | A one-row subsection | Look > *Colors* holds *Category accents* alone (`:216-217`); the row colors the category names, which Slots already sets up (`bar.labels`, `:197-205`) | A heading for one checkbox, apart from the name rows it changes |
| D-6 | A row filed under the wrong page | *Show the waypoint arrow* is on **Shopping and tracker > Waypoints** (`settings/Pages.lua:118`), but it changes what a source click **in the Recipe tree** does (`modules/TreeCardList.lua:369`; its own tooltip says "when you click it in the Recipe tree") | The player asking "why did clicking a source in the tree print a chat line" looks on the Recipe tree page and does not find it |
| D-7 | Thin tabs | Shopping and tracker: *Tracker* is one line (two paired rows) and *Waypoints* one row, under three tabs (options-ui-§13, two-line floor) | Three tabs to hold four checkboxes |
| D-8 | An overloaded single tab with no subsections | Recipe tree's one tab holds the window's placement (dock, lock, open with the Professions window), the tree's contents (depth, yield), a data load (ForeverDB_Full) and an opener (Alt+click) with no heading (options-ui-§7: more than one subject needs subsection headings) | Seven unrelated rows in one undivided grid |
| D-9 | A shared row with no word of the surfaces it reaches | *Count the bank and alts* (`list.elsewhere`) changes the recipe list, the Recipe tree's Have column and the shopping list (§2 above); it sits on Recipe list and its tooltip names no surface | The player who wants bank counts in the tree or the shopping list does not look under Recipe list |
| D-10 | Defaults tooltips that under-state what they reset | §2, *Defaults tooltips*. Above all, the Mats bar Defaults also wipes **Always show, Never show, the category moves, My categories and the category order** (`Options.lua:921-940` resets every row of the page; the lists are page `bar`) | A player resetting the bar's colors loses every list and category they built, and the tooltip did not warn them |
| D-11 | Labels without units or opacity words | *Icon size*, *Spacing*, *Padding*, *Gap from the bar*, *Border thickness* (px); *Close after leaving* (seconds); *Flyout scale*, *Icon zoom* (%); *In combat* and *Fade when not hovered* set an alpha (options-ui-§21, *Units* and *Opacity*) | A slider labeled *In combat* does not say it sets opacity |
| D-12 | Location strings in prose | `locales/enUS.lua:29`, `:75` name the Mats bar's Items tab in prose rather than as `Mats bar > Items` (options-ui-§21, *Location strings*) | Minor; the words differ from every other Ka0s addon's |

Patterns checked and **not** found: a page named for a code module (every title names a player surface);
a name colliding with another label; a duplicate Keybindings tab; a subsection heading drawn twice; a page
whose rows hide behind an optional library.
