# 03 Proposal: Ka0s TradeCraft settings (2026-12-30)

Nothing here is built. Each decision waits for the owner's ruling, saved as a question in `docs/pre-release-checklist/attempt.json` under the id beside it.

## Target panel

With every decision taken. New rows are marked (new), moved ones (moved).

- **General**: unchanged but for the reset popup.
- **Recipe List** > Recipe list. *Recipe rows*: Show mats pips, Show profit per craft (new), Color names by difficulty (new), Have mats filter, Count the bank and alts, Profession window. *Reagents*: Show source badges (new).
- **Recipe Tree** > Recipe tree. *Window*: the four rows of today and Recipe tree scale (new). *What it shows* and *Sources*: as today.
- **Mats Bar** > General, Layout, Look, Counts and names (new tab), Items, Order.
- **Tooltips** > General: Add TradeCraft to item tooltips, Show where it comes from (new), Show recipes that use it (new), Hold Shift for detail.
- **Shopping and Tracker** > Shopping and tracker. *Shopping list*: Open at a vendor, Shopping list scale (new). *Tracker*: Say when a tracked craft is ready, Toast duration (seconds) (new), Lock the tracker, Hide in combat (new), Tracker scale (new), Tracker opacity (new).
- **Profiles**: unchanged.

## Decisions

### D-1 (`SETTINGS:gap:modules/TreeChrome.lua:window-scale`)

Should the Recipe tree, the shopping list and the tracker each get a scale setting?

- **Today:** All three always draw at one size. Master scale changes the mats bar only.
- **After:** Three new sliders, 50% to 200%, all starting at 100%: Recipe tree scale, Shopping list scale and Tracker scale. Nothing looks different until one is moved.
- **Recommendation:** Yes: window size is the most common thing a player wants to change.
- **Evidence:** `modules/TreeChrome.lua:624`

### D-2 (`SETTINGS:gap:modules/Tracker.lua:opacity-and-combat`)

Should the tracker get an opacity setting and a Hide in combat checkbox?

- **Today:** While something is tracked, the tracker is always fully opaque and stays on screen in combat.
- **After:** Two new settings under Shopping and tracker > Tracker: Tracker opacity (starts at 100%) and Hide in combat (starts off). Nothing changes until you use them.
- **Recommendation:** Yes: it is the one display besides the mats bar that sits over play, and the mats bar has both.
- **Evidence:** `modules/Tracker.lua:441`

### D-3 (`SETTINGS:gap:modules/TrackerToast.lua:duration-and-place`)

Should the Ready to craft message get a setting for how long it stays, and be movable?

- **Today:** It always shows for 8 seconds in one fixed spot. A code comment says test mode lets you drag it, but it does not move.
- **After:** A Toast duration (seconds) slider, 2 to 30, starting at 8. In test mode the message can be dragged, and its place is saved; it starts where it is now.
- **Recommendation:** Yes: a message that covers something cannot be moved today.
- **Evidence:** `modules/TrackerToast.lua:215`

### D-4 (`SETTINGS:gap:modules/RecipeList.lua:row-parts`)

Should the profit and the name colors on recipe rows get their own checkboxes?

- **Today:** Both can only be hidden by turning Show mats pips off, which hides the craftable counts too.
- **After:** Two new checkboxes on the Recipe list page, both starting on: Show profit per craft and Color names by difficulty. Both still need Show mats pips.
- **Recommendation:** Yes: they are three separate marks on one row, and a player may want only one of them.
- **Evidence:** `modules/RecipeList.lua:848`

### D-5 (`SETTINGS:gap:modules/ReagentBadges.lua:badges`)

Should the source badges on the reagents (Vendor, Gathered, Crafted) get a checkbox?

- **Today:** The badges always show, over the bottom of each reagent's slot.
- **After:** A Show source badges checkbox on the Recipe list page, starting on. Off hides the badges and their tooltips; the two buttons under the reagents stay.
- **Recommendation:** Yes: they draw over the game's own window with no way to turn them off.
- **Evidence:** `modules/ReagentBadges.lua:262`

### D-6 (`SETTINGS:gap:modules/Tooltip.lua:lines`)

Should the Tooltips page let you pick which TradeCraft lines an item tooltip shows?

- **Today:** Item tooltips get both lines (where it comes from, and how many of your recipes use it) or neither.
- **After:** Two new checkboxes, both starting on: Show where it comes from and Show recipes that use it. With both off, no TradeCraft lines are added.
- **Recommendation:** Yes: the standard names tooltip lines as something a player picks. It is a small change.
- **Evidence:** `modules/Tooltip.lua:197`

### D-7 (`SETTINGS:gap:docs/settings-panel.md:fixed-by-design`)

Do you agree with the list of things that stay fixed on purpose, and should it be written into the settings doc?

- **Today:** Nothing records which sizes, limits and timings have no setting on purpose, so each later review asks again.
- **After:** docs/settings-panel.md ends with a Fixed by design table of 18 rows, each with its reason and what would reopen it (the draft is in docs/settings/2026-12-30/03_PROPOSAL.md). No code changes.
- **Recommendation:** Yes: internal limits, work timings and layout inside windows.
- **Evidence:** `docs/settings-panel.md:280`

### D-8 (`SETTINGS:move:bar/Look`)

Should the long Look tab of the Mats bar page be split, with counts and names on a new tab?

- **Today:** Look holds 62 settings in five sections, one with 17 rows and one with 13, over the limit of 12.
- **After:** A new Counts and names tab after Look holds Show counts, Gray a 0 held only elsewhere, Bags count, Account total and Category names. Look keeps Backdrop and border, Flyout and Slots. No section passes 12 rows, your saved settings stay as they are, and the grid layout gets a line saying its flyout settings are hidden.
- **Recommendation:** Yes: nothing is lost, and each part is easier to find.
- **Evidence:** `settings/PageMatsBar.lua:399`

### D-9 (`SETTINGS:words:all/page-names`)

Should the page names in the sidebar be capitalized, and the tooltips of the pages' Defaults buttons follow one pattern?

- **Today:** The sidebar reads Recipe list, Recipe tree, Mats bar, Shopping and tracker. The Recipe list Defaults tooltip does not mention that it also resets Profession window.
- **After:** The sidebar reads Recipe List, Recipe Tree, Mats Bar, Shopping and Tracker, and every "(Page > Tab)" pointer follows. Each Defaults tooltip starts "Restore every <Page> setting on this profile to its default:" and names everything it resets.
- **Recommendation:** Yes: the wording rule for all your addons, and the missing name is a real gap.
- **Evidence:** `settings/Pages.lua:197`

### D-10 (`SETTINGS:words:all/defaults`)

Should every setting's tooltip say its default value?

- **Today:** About a third of the tooltips give the default; 75 do not.
- **After:** All of them do, taken from the setting itself so it cannot go out of date. The lock and opacity tooltips on the Recipe tree, Tracker and Mats bar > General also take the shared wording. The exact words are in docs/settings/2026-12-30/03_PROPOSAL.md.
- **Recommendation:** Yes: tooltip text only.
- **Evidence:** `libs/LibKa0s/OptionsDefaultLine.lua:12`

### D-11 (`SETTINGS:words:general/Master controls`)

Should the Reset all settings question warn that things you added are discarded too?

- **Today:** "Everything you have configured in it is discarded"
- **After:** "Everything you have configured or added in it is discarded", which covers your Always show and Never show lists and your own categories.
- **Recommendation:** Yes: it is the fixed text for all your addons, and the reset does delete those lists.
- **Evidence:** `settings/General.lua:23`

### D-12 (`SETTINGS:words:tree/Recipe tree`)

Should two labels on the Recipe tree page be reworded?

- **Today:** "Open the Recipe tree with the Professions window" (48 letters, over the limit of 40) and "Load ForeverDB_Full".
- **After:** "Open with the Professions window" and "Load the full ForeverDB".
- **Recommendation:** Yes: labels only, nothing works differently.
- **Evidence:** `settings/Pages.lua:93`

### D-13 (`SETTINGS:words:bar/Layout`)

Should the Mats bar's Layout tab use the same words as your other addons?

- **Today:** Layout, Bar grows, Wrap grows, Icons grow, Column holds up to, Then rows of, Sort, Gap from the bar (px), Close after leaving (seconds).
- **After:** Bar layout, Growth direction, Wrap growth direction, Flyout growth direction, Maximum items in one column, Items per row after that, Sort the flyout, Flyout spacing (px), Close delay (seconds). Close delay is also dimmed while the flyout opens on a click, where it does nothing.
- **Recommendation:** Yes: players of several Ka0s addons then see one word for one thing.
- **Evidence:** `settings/PageMatsBar.lua:122`

### D-14 (`SETTINGS:words:bar/Look`)

Should the Mats bar's look settings be reworded, and say what each one needs?

- **Today:** Labels such as Bar backdrop, Bar border, Label size and "Give the flyout its own backdrop and border" (43 letters). A dimmed setting says it needs the bar, but not that it needs Show counts or the border switch.
- **After:** Show bar backdrop, Show bar border, Show flyout backdrop, Show flyout border, Label font size and "Use its own backdrop and border". Each dimmed setting names the switch it needs, and Category accents is dimmed while Show category names is off.
- **Recommendation:** Yes: a dimmed setting should say how to wake it.
- **Evidence:** `settings/PageMatsBar.lua:244`

## New settings in full

Every one is stored per profile, at a new path with a default, so none needs a migration. Each default is what the addon does today. Scope is the profile and Clients is Forever for all. Each gets a test that the default changes nothing and that the write applies at once, a smoke row with a blank Result, a row in `docs/schema.md` and `docs/settings-panel.md`, and its words in `locales/enUS.lua`.

| For | Element | Control | Label | Tooltip | Default | Range | Placement | Hot path | Apply | Stored key |
|---|---|---|---|---|---|---|---|---|---|---|
| D-1 | Recipe tree window scale | slider | Recipe tree scale | Scales the Recipe tree window. Default: 1. | 1 | 0.5 to 2, step 0.05 | Recipe Tree > Recipe tree > Window, last | no | `frame:SetScale` on write, then place again, docked or floating | `tree.scale` |
| D-1 | Shopping window scale | slider | Shopping list scale | Scales the shopping list window. Default: 1. | 1 | 0.5 to 2, step 0.05 | Shopping and Tracker > Shopping list, last | no | `frame:SetScale` on write | `shop.scale` |
| D-1 | Tracker scale | slider | Tracker scale | Scales the tracker. Default: 1. | 1 | 0.5 to 2, step 0.05 | Shopping and Tracker > Tracker | no | `frame:SetScale` on write | `tracker.scale` |
| D-2 | Tracker opacity | slider, percent | Tracker opacity | Opacity of the tracker. Default: 100%. | 1 | 0.1 to 1, step 0.05 | Shopping and Tracker > Tracker, last | no | `SetAlpha` on write, unless a fade is running | `tracker.alpha` |
| D-2 | Tracker in combat | checkbox | Hide in combat | Hide the tracker in combat. Default: off. | false |  | Shopping and Tracker > Tracker, after Lock the tracker | no (two combat events) | `TR.Refresh` on write and at the combat edges | `tracker.hideInCombat` |
| D-3 | Toast duration | slider | Toast duration (seconds) | How long the Ready to craft toast stays on screen. Default: 8 seconds. Needs Say when a tracked craft is ready. | 8 | 2 to 30, step 1 | Shopping and Tracker > Tracker, after Say when a tracked craft is ready | no | read by the toast each time one shows | `tracker.toastDuration` |
| D-3 | Toast place | drag in test mode | none | none | the library's default point |  | on screen; Reset position does not touch it, the page Defaults does | no | the library's `getPosition` and `setPosition` | `tracker.toastPoint` |
| D-4 | Profit on a recipe row | checkbox | Show profit per craft | Show the profit per craft at the right of each recipe. Default: on. Needs Show mats pips. | true |  | Recipe List > Recipe rows | yes: cache in an upvalue refreshed on write and on a profile change | repaint the shown rows | `list.profit` |
| D-4 | Name color on a recipe row | checkbox | Color names by difficulty | Color each recipe's name by how likely it is to raise your skill. Default: on. Needs Show mats pips. | true |  | Recipe List > Recipe rows | yes: same cache | repaint the shown rows, giving the game's color back | `list.diffColors` |
| D-5 | Source badges | checkbox | Show source badges | Show where each reagent comes from on its slot in the Professions window. Default: on. | true |  | Recipe List > Reagents | no | repaint the shown reagents | `list.badges` |
| D-6 | Tooltip source line | checkbox | Show where it comes from | Show the item's source in its tooltip. Default: on. Needs Add TradeCraft to item tooltips. | true |  | Tooltips > General | yes: join the memo key and drop the memo on write | next tooltip fill | `tooltip.source` |
| D-6 | Tooltip Used in line | checkbox | Show recipes that use it | Show how many of your recipes use the item in its tooltip. Default: on. Needs Add TradeCraft to item tooltips. | true |  | Tooltips > General | yes: same memo | next tooltip fill | `tooltip.usedIn` |

Hold Shift for detail also needs Show where it comes from once D-6 is built, and its tooltip says so. Tracker opacity starts at 0.1 so the tracker cannot be lost while its lock still works.

## Counts and names (D-8)

| Section | Rows | Count |
|---|---|---|
| none, at the top | Show counts, Gray a 0 held only elsewhere | 2 |
| Bags count | the font block, Count position, X offset, Y offset | 12 |
| Account total | the font block, Total position, X offset, Y offset | 12 |
| Category names | Show category names, Label text, Label position, Label size, Category accents | 5 |

Look keeps Backdrop and border (10), Flyout (10) and Slots (11). Under the grid layout Look shows one note in the Flyout section's place: "The flyout settings are hidden while Bar layout is Grid (Mats Bar > Layout)." Items and Order stay the last two tabs.

```
Mats Bar
[General] [Layout] [Look] [Counts and names] [Items] [Order]

  [x] Show counts            [ ] Gray a 0 held only elsewhere

  Bags count
  Font [..........]          Font size  ---o---
  Font color [ ]             [ ] Use class color
  ...
  Category names
  [x] Show category names    Label text [Category name]
```

## Words, today and proposed (D-10 to D-14)

Every hand-written row that is drawn. Default lines come from the library's `defaultAfter` stamp, not from typed text. Needs tails are shown without the page names' new capitals; D-9 changes those everywhere at once. If D-13 or D-14 is refused, a tail names the label as it stays.

| Path | Label today | Label proposed | Tooltip today | Tooltip proposed |
|---|---|---|---|---|
| `announceLoad` | Announce load-time indexing in chat | same | Print one line in chat when load-time indexing is done, with the time each part took. The work shared by Ka0s addons (the ForeverDB load, the recipe index) is announced once, by one addon. | Print one line in chat when load-time indexing is done, with the time each part took. The work shared by Ka0s addons (the ForeverDB load, the recipe index) is announced once, by one addon. Default: on. |
| `list.pips` | Show mats pips | same | Mark each recipe in the Professions window's list with how many you can craft from the mats in your bags. | Mark each recipe in the Professions window's list with how many you can craft from the mats in your bags. Off also hides the profit per craft, the name colors and how many of the made item you own. Default: on. |
| `list.filterMode` | Have mats filter | same | What the Have mats filter does to recipes you hold no mats for: dim them, or hide them. Hide dims too until hiding rows is confirmed safe on WoW Forever. | What the Have mats filter does to recipes you hold no mats for: dim them, or hide them. Hide dims too until hiding rows is confirmed safe on WoW Forever. Default: Dim. |
| `list.elsewhere` | Count the bank and alts | same | Count what your bank and your other characters hold, through Ka0s Loot History (recommended) or Syndicator. Without either, TradeCraft counts your bags alone. The counts reach the recipe list's pips, the Recipe tree's Have column and the shopping list. | Count what your bank and your other characters hold, through Ka0s Loot History (recommended) or Syndicator. Without either, TradeCraft counts your bags alone. The counts reach the recipe list's pips, the Recipe tree's Have column and the shopping list. Default: on. |
| `profession.owner` | Profession window | same | Who styles the Professions window's recipe rows while EllesmereUI's profession restyle is installed. TradeCraft: its craftable count, name color and profit; EllesmereUI's Profession Tabs option goes off (account-wide, after a reload). EllesmereUI: its recipe icons, difficulty dot and skill-up chance; TradeCraft paints no rows but keeps its row tooltip, badges, tree, shopping list and tracker. | Who styles the Professions window's recipe rows while EllesmereUI's profession restyle is installed. TradeCraft: its craftable count, name color and profit; EllesmereUI's Profession Tabs option goes off (account-wide, after a reload). EllesmereUI: its recipe icons, difficulty dot and skill-up chance; TradeCraft paints no rows but keeps its row tooltip, badges, tree, shopping list and tracker. Default: Ask when the window opens. |
| `tree.open` | Open the Recipe tree with the Professions window | Open with the Professions window | Dock the Recipe tree beside the Professions window every time it opens. Closing the tree hides it until the Professions window opens again. | Dock the Recipe tree beside the Professions window every time it opens. Closing the tree hides it until the Professions window opens again. Default: on. |
| `tree.dock` | Dock beside the Professions window | same | Show the Recipe tree on the Professions window's right edge while it is open. The dock mark and dragging the title bar also set this. | Show the Recipe tree on the Professions window's right edge while it is open. The dock mark and dragging the title bar also set this. Default: on. |
| `tree.locked` | Lock the Recipe tree | same | Keep the Recipe tree from moving: its title bar does not drag, so a docked tree does not tear off to float. The lock mark on its title bar also sets this. | Stop the Recipe tree being dragged, so a docked tree does not tear off to float. The lock mark on its title bar also sets this. Default: off. |
| `tree.altClick` | Alt+click opens the Recipe tree | same | Alt+click an item link to open the Recipe tree on that item. | Alt+click an item link to open the Recipe tree on that item. Default: on. |
| `tree.depth` | Sub-recipe depth | same | How many levels of sub-recipes the Recipe tree expands. | How many levels of sub-recipes the Recipe tree expands. Default: 4. |
| `tree.showPredicted` | Show predicted yield | same | Show how many each craft makes, from the recipe data. | Show how many each craft makes, from the recipe data. Default: on. |
| `tree.fullDB` | Load ForeverDB_Full | Load the full ForeverDB | When the full ForeverDB loads for drop rates and spots: on the Recipe tree's first open, out of combat, or never. A tooltip never loads it. | When ForeverDB_Full, the drop rates and spots, loads: on the Recipe tree's first open, out of combat, or never. A tooltip never loads it. Default: When the Recipe tree first opens. |
| `waypoint.provider` | Show waypoints with | same | Who shows a source's nearest spot when you click it in the Recipe tree. Automatic and TomTom: TomTom's arrow when TomTom is loaded, otherwise TradeCraft's arrow. TradeCraft's arrow: TradeCraft's own, else TomTom's. Chat only: no arrow. Every waypoint set says so in one chat line. | Who shows a source's nearest spot when you click it in the Recipe tree. Automatic and TomTom: TomTom's arrow when TomTom is loaded, otherwise TradeCraft's arrow. TradeCraft's arrow: TradeCraft's own, else TomTom's. Chat only: no arrow. Every waypoint set says so in one chat line. Default: Automatic. |
| `bar.enabled` | Show the mats bar | same | Show a bar of the trade goods in your bags, one icon per category. | Show a bar of the trade goods in your bags, one icon per category. Default: on. |
| `bar.show` | When the bar shows | same | When the bar is seen: always, only out of combat, or only while you point at it. General visibility on the General page > Master controls applies as well, so Out of combat only with its Only in combat never shows the bar. Needs Show the mats bar. | When the bar is seen: always, only out of combat, or only while you point at it. General visibility on the General page > Master controls applies as well, so Out of combat only with its Only in combat never shows the bar. Default: Always. Needs Show the mats bar. |
| `bar.combatAlpha` | Combat opacity (%) | same | How opaque the bar is in combat. 100% does not change it. Needs Show the mats bar. Multiplied by Master opacity on the General page > Master controls. | Opacity of the mats bar in combat. 100% does not change it. Default: 100%. Needs Show the mats bar. Multiplied by Master opacity on the General page > Master controls. |
| `bar.fadeAlpha` | Faded opacity (%) | same | How opaque the bar is while you are not pointing at it or its open flyout. 100% does not fade. Needs Show the mats bar. Multiplied by Master opacity on the General page > Master controls. | Opacity of the mats bar while you are not pointing at it or its open flyout. 100% does not fade. Default: 100%. Needs Show the mats bar. Multiplied by Master opacity on the General page > Master controls. |
| `bar.layout` | Layout | Bar layout | A row of categories with a flyout each, or a grid of every item. Needs Show the mats bar (Mats bar > General). | A row of categories with a flyout each, or a grid of every item. Default: Bar. Needs Show the mats bar (Mats bar > General). |
| `bar.grow` | Bar grows | Growth direction | Which way the bar adds buttons from its first category. The grid takes only whether this runs across or down: Up or Down lays its rows as columns. Needs Show the mats bar (Mats bar > General). | Which way new buttons are added from the first category. The grid takes only whether this runs across or down: Up or Down lays its rows as columns. Default: Right. Needs Show the mats bar (Mats bar > General). |
| `bar.wrapAfter` | Buttons before wrap (0 = never) | same | How many buttons stand in a line before the bar starts another. 0 never wraps. The grid never wraps. Needs Show the mats bar (Mats bar > General). | How many buttons stand in a line before the bar starts another. 0 never wraps. The grid never wraps. Default: 0. Needs Show the mats bar (Mats bar > General). |
| `bar.wrapGrow` | Wrap grows | Wrap growth direction | Which way each new line of buttons goes, across the way the bar grows. Needs Show the mats bar (Mats bar > General). | Which way new lines of buttons are added, across the way the bar grows. Default: Down. Needs Buttons before wrap (0 = never) above 0. Needs Show the mats bar (Mats bar > General). |
| `bar.iconSize` | Icon size (px) | same | The size of each icon. Needs Show the mats bar (Mats bar > General). | Width and height of each icon, in pixels. Default: 46 px. Needs Show the mats bar (Mats bar > General). |
| `bar.spacing` | Spacing (px) | same | The gap between icons. Needs Show the mats bar (Mats bar > General). | Gap between icons, in pixels. Default: 4 px. Needs Show the mats bar (Mats bar > General). |
| `bar.padding` | Padding (px) | same | The space between the bar's edge and its icons. Needs Show the mats bar (Mats bar > General). | Space between the bar's edge and its icons, in pixels. Default: 4 px. Needs Show the mats bar (Mats bar > General). |
| `bar.gridSort` | Sort the grid | same | How the grid orders the items in each category's row. Needs Show the mats bar (Mats bar > General). | How the grid orders the items in each category's row. Default: Most held first. Needs Show the mats bar (Mats bar > General). |
| `bar.flyout` | Opens on | same | Whether a category's items open when you point at it or when you click it. Needs Show the mats bar (Mats bar > General). | Whether a category's items open when you point at it or when you click it. Default: On hover. Needs Show the mats bar (Mats bar > General). |
| `bar.flyGrow` | Icons grow | Flyout growth direction | Which way a category's items open from its button: away from the nearer screen edge, or always one way. Needs Show the mats bar (Mats bar > General). | Which way new items are added from a category's button: away from the nearer screen edge, or always one way. Default: Away from the screen edge. Needs Show the mats bar (Mats bar > General). |
| `bar.flyColumnMax` | Column holds up to | Maximum items in one column | How many items open as one column. More than that open in rows. Needs Show the mats bar (Mats bar > General). | The most items the flyout shows as one column. More than that open in rows. Default: 6. Needs Show the mats bar (Mats bar > General). |
| `bar.flyCols` | Then rows of | Items per row after that | How many items stand in each row once a category holds more than one column does. Needs Show the mats bar (Mats bar > General). | How many items stand in each row once a category holds more than one column does. Default: 4. Needs Show the mats bar (Mats bar > General). |
| `bar.flySort` | Sort | Sort the flyout | How a category's items are ordered, the first nearest its button. Needs Show the mats bar (Mats bar > General). | How a category's items are ordered, the first nearest its button. Default: Biggest stack first. Needs Show the mats bar (Mats bar > General). |
| `bar.flyScale` | Flyout scale (%) | same | The flyout's size against the bar's. Needs Show the mats bar (Mats bar > General). Multiplied by Master scale on the General page > Master controls. | Scales the flyout. Default: 100%. Needs Show the mats bar (Mats bar > General). Multiplied by Master scale on the General page > Master controls. |
| `bar.flyGap` | Gap from the bar (px) | Flyout spacing (px) | The space between a category's button and its flyout. Needs Show the mats bar (Mats bar > General). | Gap between a category's button and its flyout, in pixels. Default: 4 px. Needs Show the mats bar (Mats bar > General). |
| `bar.flyCloseDelay` | Close after leaving (seconds) | Close delay (seconds) | How long a flyout opened on hover stays up after the pointer leaves it. Needs Show the mats bar (Mats bar > General). | How long to wait before a flyout opened on hover closes, after the pointer leaves it. Default: 0.3 seconds. Needs Opens on set to On hover. Needs Show the mats bar (Mats bar > General). |
| `bar.backdrop` | Bar backdrop | Show bar backdrop | Fill the bar and its flyouts behind the icons. Needs Show the mats bar (Mats bar > General). | Fill the bar and its flyouts behind the icons. Default: on. Needs Show the mats bar (Mats bar > General). |
| `bar.backdropColor` | Backdrop color | same | The backdrop's color, drawn while Use class color and Use the skin's color are off. Not read while Use class color is on, except for its opacity, which always applies. Needs Show the mats bar (Mats bar > General). | The backdrop's color, drawn while Use class color and Use the skin's color are off. Not read while Use class color is on, except for its opacity, which always applies. Default: the skin's color. Needs Show bar backdrop. Needs Show the mats bar (Mats bar > General). |
| `bar.backdropColorClassColor` | Use class color | same | Draw the backdrop in your class's color, ahead of the skin's. The Backdrop color swatch's opacity still applies. Needs Show the mats bar (Mats bar > General). | Draw the backdrop in your class's color, ahead of the skin's. The Backdrop color swatch's opacity still applies. Default: off. Needs Show bar backdrop. Needs Show the mats bar (Mats bar > General). |
| `bar.backdropColorFromSkin` | Use the skin's color | same | Draw the backdrop in the skin's color. The Backdrop color swatch is not read while this is on, and Use class color comes first. Needs Show the mats bar (Mats bar > General). | Draw the backdrop in the skin's color. The Backdrop color swatch is not read while this is on, and Use class color comes first. Default: on. Needs Show bar backdrop. Needs Show the mats bar (Mats bar > General). |
| `bar.border` | Bar border | Show bar border | Draw an edge around the bar and its flyouts. A skin with a border style of its own draws it while Border thickness is 0. Needs Show the mats bar (Mats bar > General). | Draw an edge around the bar and its flyouts. A skin with a border style of its own draws it while Border thickness is 0. Default: on. Needs Show the mats bar (Mats bar > General). |
| `bar.borderColor` | Border color | same | The border's color, drawn while Use class color and Use the skin's color are off. Not read while Use class color is on, except for its opacity, which always applies. Needs Show the mats bar (Mats bar > General). | The border's color, drawn while Use class color and Use the skin's color are off. Not read while Use class color is on, except for its opacity, which always applies. Default: the skin's color. Needs Show bar border. Needs Show the mats bar (Mats bar > General). |
| `bar.borderColorClassColor` | Use class color | same | Draw the border in your class's color, ahead of the skin's. The Border color swatch's opacity still applies. Needs Show the mats bar (Mats bar > General). | Draw the border in your class's color, ahead of the skin's. The Border color swatch's opacity still applies. Default: off. Needs Show bar border. Needs Show the mats bar (Mats bar > General). |
| `bar.borderColorFromSkin` | Use the skin's color | same | Draw the border in the skin's color. The Border color swatch is not read while this is on, and Use class color comes first. Needs Show the mats bar (Mats bar > General). | Draw the border in the skin's color. The Border color swatch is not read while this is on, and Use class color comes first. Default: on. Needs Show bar border. Needs Show the mats bar (Mats bar > General). |
| `bar.borderSize` | Border thickness (px, 0 = the skin's) | same | The border's width. 0 keeps the skin's own border. Needs Show the mats bar (Mats bar > General). | Border edge width, in pixels. 0 keeps the skin's own border. Default: 0 px. Needs Show bar border. Needs Show the mats bar (Mats bar > General). |
| `bar.header` | Show header | same | Put a title strip on top of the bar, with a switch between this character's bags and the whole account. Needs Show the mats bar (Mats bar > General). | Put a title strip on top of the bar, with a switch between this character's bags and the whole account. Default: on. Needs Show the mats bar (Mats bar > General). |
| `bar.flyOwnLook` | Give the flyout its own backdrop and border | Use its own backdrop and border | Draw the flyout with the backdrop and border below. While this is off the flyout shares the bar's. Needs Show the mats bar (Mats bar > General). | Draw the flyout with the backdrop and border below. While this is off the flyout shares the bar's. Default: off. Needs Show the mats bar (Mats bar > General). |
| `bar.flyBackdrop` | Flyout backdrop | Show flyout backdrop | Fill the flyout behind its icons. Needs Show the mats bar (Mats bar > General). | Fill the flyout behind its icons. Default: on. Needs Use its own backdrop and border. Needs Show the mats bar (Mats bar > General). |
| `bar.flyBackdropColor` | Backdrop color | same | The backdrop's color, drawn while Use class color and Use the skin's color are off. Not read while Use class color is on, except for its opacity, which always applies. Needs Show the mats bar (Mats bar > General). | The backdrop's color, drawn while Use class color and Use the skin's color are off. Not read while Use class color is on, except for its opacity, which always applies. Default: the skin's color. Needs Use its own backdrop and border. Needs Show flyout backdrop. Needs Show the mats bar (Mats bar > General). |
| `bar.flyBackdropColorClassColor` | Use class color | same | Draw the backdrop in your class's color, ahead of the skin's. The Backdrop color swatch's opacity still applies. Needs Show the mats bar (Mats bar > General). | Draw the backdrop in your class's color, ahead of the skin's. The Backdrop color swatch's opacity still applies. Default: off. Needs Use its own backdrop and border. Needs Show flyout backdrop. Needs Show the mats bar (Mats bar > General). |
| `bar.flyBackdropColorFromSkin` | Use the skin's color | same | Draw the backdrop in the skin's color. The Backdrop color swatch is not read while this is on, and Use class color comes first. Needs Show the mats bar (Mats bar > General). | Draw the backdrop in the skin's color. The Backdrop color swatch is not read while this is on, and Use class color comes first. Default: on. Needs Use its own backdrop and border. Needs Show flyout backdrop. Needs Show the mats bar (Mats bar > General). |
| `bar.flyBorder` | Flyout border | Show flyout border | Draw an edge around the flyout. A skin with a border style of its own draws it while Border thickness is 0. Needs Show the mats bar (Mats bar > General). | Draw an edge around the flyout. A skin with a border style of its own draws it while Border thickness is 0. Default: on. Needs Use its own backdrop and border. Needs Show the mats bar (Mats bar > General). |
| `bar.flyBorderColor` | Border color | same | The border's color, drawn while Use class color and Use the skin's color are off. Not read while Use class color is on, except for its opacity, which always applies. Needs Show the mats bar (Mats bar > General). | The border's color, drawn while Use class color and Use the skin's color are off. Not read while Use class color is on, except for its opacity, which always applies. Default: the skin's color. Needs Use its own backdrop and border. Needs Show flyout border. Needs Show the mats bar (Mats bar > General). |
| `bar.flyBorderColorClassColor` | Use class color | same | Draw the border in your class's color, ahead of the skin's. The Border color swatch's opacity still applies. Needs Show the mats bar (Mats bar > General). | Draw the border in your class's color, ahead of the skin's. The Border color swatch's opacity still applies. Default: off. Needs Use its own backdrop and border. Needs Show flyout border. Needs Show the mats bar (Mats bar > General). |
| `bar.flyBorderColorFromSkin` | Use the skin's color | same | Draw the border in the skin's color. The Border color swatch is not read while this is on, and Use class color comes first. Needs Show the mats bar (Mats bar > General). | Draw the border in the skin's color. The Border color swatch is not read while this is on, and Use class color comes first. Default: on. Needs Use its own backdrop and border. Needs Show flyout border. Needs Show the mats bar (Mats bar > General). |
| `bar.flyBorderSize` | Border thickness (px, 0 = the skin's) | same | The border's width. 0 keeps the skin's own border. Needs Show the mats bar (Mats bar > General). | Border edge width, in pixels. 0 keeps the skin's own border. Default: 0 px. Needs Use its own backdrop and border. Needs Show flyout border. Needs Show the mats bar (Mats bar > General). |
| `bar.slotBorder` | Slot border color | same | Where each icon's edge takes its color: the Border color below (with its Use class color and Use the skin's color), the item's quality, or its category's accent. Needs Show the mats bar (Mats bar > General). | Where each icon's edge takes its color: the Border color below (with its Use class color and Use the skin's color), the item's quality, or its category's accent. Default: The border color below. Needs Show the mats bar (Mats bar > General). |
| `bar.iconZoom` | Icon zoom (%) | same | How much of each icon's art is cut off each side, so its own dark rim does not read as a second edge. 8% is the least. Needs Show the mats bar (Mats bar > General). | How much of each icon's art is cut off each side, so its own dark rim does not read as a second edge. 8% is the least. Default: 8%. Needs Show the mats bar (Mats bar > General). |
| `bar.counts` | Show counts | same | Write how many you hold on each icon, and the account total beside it while Count the whole account is on. Needs Show the mats bar (Mats bar > General). | Write how many you hold on each icon, and the account total beside it while Count the whole account is on. Default: on. Needs Show the mats bar (Mats bar > General). |
| `bar.labels` | Show category names | same | Write each category's name by its icon. Needs Show the mats bar (Mats bar > General). | Write each category's name by its icon. Default: on. Needs Show the mats bar (Mats bar > General). |
| `bar.labelText` | Label text | same | The category's name in full, or a shorter form of the longer names. Needs Show the mats bar (Mats bar > General). | The category's name in full, or a shorter form of the longer names. Default: Category name. Needs Show category names. Needs Show the mats bar (Mats bar > General). |
| `bar.labelPoint` | Label position | same | Whether a category's name sits under its icon or over it. Needs Show the mats bar (Mats bar > General). | Whether a category's name sits under its icon or over it. Default: Below the slot. Needs Show category names. Needs Show the mats bar (Mats bar > General). |
| `bar.labelSize` | Label size | Label font size | The size of the category names, before the skin's HUD text size scales it. Needs Show the mats bar (Mats bar > General). | Height of the category names, in points, before the skin's HUD text size scales it. Default: 10. Needs Show category names. Needs Show the mats bar (Mats bar > General). |
| `bar.accents` | Category accents | same | Write each category's name in its category's color. Needs Show the mats bar (Mats bar > General). | Write each category's name in its category's color. Default: off. Needs Show category names. Needs Show the mats bar (Mats bar > General). |
| `bar.countPoint` | Count position | same | Which corner of the icon the count sits in. Needs Show the mats bar (Mats bar > General). | Which corner of the icon the count sits in. Default: Bottom right. Needs Show counts. Needs Show the mats bar (Mats bar > General). |
| `bar.countX` | X offset (px) | same | Moves the count right (positive) or left (negative) from its place. Under the count, the total moves with it. Needs Show the mats bar (Mats bar > General). | Moves the count right (positive) or left (negative) from its place. Under the count, the total moves with it. Default: 0 px. Needs Show counts. Needs Show the mats bar (Mats bar > General). |
| `bar.countY` | Y offset (px) | same | Moves the count up (positive) or down (negative) from its place. Under the count, the total moves with it. Needs Show the mats bar (Mats bar > General). | Moves the count up (positive) or down (negative) from its place. Under the count, the total moves with it. Default: 0 px. Needs Show counts. Needs Show the mats bar (Mats bar > General). |
| `bar.awayGray` | Gray a 0 held only elsewhere | same | Draws the bags count of a mat you hold only elsewhere (bank, mail, auctions or alts) in gray. Off, its 0 is in the count's own color; the icon is darkened either way. Needs Show the mats bar (Mats bar > General). | Draws the bags count of a mat you hold only elsewhere (bank, mail, auctions or alts) in gray. Off, its 0 is in the count's own color; the icon is darkened either way. Default: off. Needs Show counts. Needs Count the whole account (Mats bar > Items). Needs Show the mats bar (Mats bar > General). |
| `bar.totalPoint` | Total position | same | Where the account total sits on the icon. Under the count stacks it below the count as /total; Opposite the count takes the corner across from the count. Drawn while Count the whole account is on and Loot History or Syndicator answers. Needs Show the mats bar (Mats bar > General). | Where the account total sits on the icon. Under the count stacks it below the count as /total; Opposite the count takes the corner across from the count. Drawn while Count the whole account is on and Loot History or Syndicator answers. Default: Under the count. Needs Show counts. Needs Count the whole account (Mats bar > Items). Needs Show the mats bar (Mats bar > General). |
| `bar.totalX` | X offset (px) | same | Moves the number right (positive) or left (negative) from its place. Needs Show the mats bar (Mats bar > General). | Moves the number right (positive) or left (negative) from its place. Default: 0 px. Needs Show counts. Needs Count the whole account (Mats bar > Items). Needs Show the mats bar (Mats bar > General). |
| `bar.totalY` | Y offset (px) | same | Moves the number up (positive) or down (negative) from its place. Needs Show the mats bar (Mats bar > General). | Moves the number up (positive) or down (negative) from its place. Default: 0 px. Needs Show counts. Needs Count the whole account (Mats bar > Items). Needs Show the mats bar (Mats bar > General). |
| `bar.mode` | Bar shows | same | Every mat in your bags less the Never show list, or only the mats on your Always show list. Needs Show the mats bar (Mats bar > General). | Every mat in your bags less the Never show list, or only the mats on your Always show list. Default: Every mat I hold, minus Never show. Needs Show the mats bar (Mats bar > General). |
| `bar.account` | Count the whole account | same | Show mats from your bank, mail, auctions and alts too, with the account total in each slot's corner. Needs Loot History or Syndicator. Needs Show the mats bar (Mats bar > General). | Show mats from your bank, mail, auctions and alts too, with the account total in each slot's corner. Default: on. Needs Loot History or Syndicator. Needs Show the mats bar (Mats bar > General). |
| `tooltip.enabled` | Add TradeCraft to item tooltips | same | Add a short TradeCraft block to item tooltips outside TradeCraft: where the item comes from, and how many of your recipes use it. | Add a short TradeCraft block to item tooltips outside TradeCraft: where the item comes from, and how many of your recipes use it. Default: on. |
| `tooltip.shiftDetail` | Hold Shift for detail | same | Hold Shift over an item to list every source: vendors first, then drops, nodes and containers. Needs Add TradeCraft to item tooltips. | Hold Shift over an item to list every source: vendors first, then drops, nodes and containers. Default: on. Needs Add TradeCraft to item tooltips. |
| `shop.autoOpen` | Open at a vendor | same | Open the shopping list when you talk to a vendor who sells something on it. | Open the shopping list when you talk to a vendor who sells something on it. Default: on. |
| `tracker.toast` | Say when a tracked craft is ready | same | Show a message when your bags hold the mats for a tracked craft. | Show a message when your bags hold the mats for a tracked craft. Default: on. |
| `tracker.locked` | Lock the tracker | same | Keep the tracker where it is. Unlock it to drag it by its title bar. | Stop the tracker being dragged by its title bar. Default: off. |

The Font, Border and color rows the library composes for the counts and slots keep their words and gain the same Needs tails through the composer's `needs` field: Show counts for both number blocks, and Count the whole account (Mats bar > Items) for the total's.

### Page Defaults tooltips (D-9)

| Page | Tooltip proposed |
|---|---|
| Recipe List | Restore every Recipe List setting on this profile to its default: Show mats pips, Have mats filter, Count the bank and alts and Profession window. |
| Recipe Tree | Restore every Recipe Tree setting on this profile to its default: Show waypoints with and whether the floating tree is minimized among them. Also resets, for this character, the fold of the details pane and whether the tree comes back with the Professions window. |
| Mats Bar | Restore every Mats Bar setting on this profile to its default: your Always show and Never show lists, the mats moved to another category, My categories, the category order and every tab of this page. The Scale and Opacity drawn here belong to the General page and stay. |
| Tooltips | Restore every Tooltips setting on this profile to its default: Add TradeCraft to item tooltips and Hold Shift for detail. |
| Shopping and Tracker | Restore every Shopping and Tracker setting on this profile to its default: Open at a vendor, Say when a tracked craft is ready, Lock the tracker and whether each window is minimized. Also resets whether the tracker shows for this character. |

A page that gains a row from D-1 to D-6 names it here too.

### Reset popup (D-11)

> Reset this profile to the addon's defaults? Everything you have configured or added in it is discarded — your other profiles are not affected.

## Fixed by design, draft (D-7)

| Element | Where | Fixed value | Why | Re-open when | Ruled |
|---|---|---|---|---|---|
| Have mats chip over the recipe list | `modules/RecipeList.lua:961` | shown | It is the filter's only switch; hiding it would strand the filter | The filter gets a key or a command | pending |
| Buttons under the reagents | `modules/ReagentBadges.lua:313` | shown | They are how a player opens the tree and fills the shopping list | A player asks to hide them | pending |
| Recipe tree side button | `modules/TreeReopen.lua:132` | shown, sized like its neighbors | It is the way back to a closed tree and matches the game's side tabs | The documented deviation for its art is reopened | pending |
| Font size of the count on a recipe row | `core/Constants.lua:266` | 9 | Every count draws at one size, the owner's call when it was built, and it has to fit the game's row | The game's rows get taller | pending |
| Recipe tree size and columns | `core/Constants.lua:83` | 820 by 480, 330 tree pane | Layout of a two-pane window; scale covers its size | A player asks for a resizable tree | pending |
| Shopping window width and rows | `core/Constants.lua:240` | 300 px, 12 rows | Layout inside the window; what a vendor sells comes first | A player's list passes 12 often | pending |
| Tracker width and row heights | `core/Constants.lua:248` | 310 px, 26 and 36 px | The title has to clear four marks; scale covers its size | A mark leaves the title band | pending |
| Ready to craft toast size | `core/Constants.lua:253` | 360 by 72 | Four lines of text are laid for it | The card's lines change | pending |
| Mats bar header height, least width and flyout padding | `core/Constants.lua:225` | 24, 160 and 4 px | The title and two icons need that room | The header's content changes | pending |
| Darkening of an icon held only elsewhere | `core/Constants.lua:226` | 0.6 | A state mark that must read the same beside every skin | A player cannot tell the two apart | pending |
| Profession chooser layout | `modules/ProfessionChooser.lua` | fixed | A dialog answered once per profile | The chooser gains a third choice | pending |
| Deepest sub-recipe level | `modules/Craftability.lua:31` | 4 | It bounds the work of one tree, and Sub-recipe depth picks any level up to it | A player needs a fifth level | pending |
| Most crafts at once | `core/Constants.lua:128` | 99 | A ceiling against a typing slip; no player crafts more in one go | A player asks for more | pending |
| Player-made categories | `core/Constants.lua:224` | 12, names of 24 letters | Keeps the bar and its menus on screen | A player reaches 12 | pending |
| Auction house's cut | `core/Constants.lua:183` | 5% | The game's own fee, not a preference | The game changes its fee | pending |
| Wait after a purchase | `core/Constants.lua:240` | 1.5 seconds | Stops a second click from buying the same mats again | The game confirms a purchase sooner | pending |
| Lines in tooltips and source lists | `modules/Tooltip.lua:67` | 12 sources, 8 recipes, 8 teachers | A longer tooltip leaves the screen; the rest is counted as +N more | A player asks for the full list | pending |
| Work timings: passes, slices and polls | `core/Constants.lua:268` | 0.25 s, 2 ms, 0.05 s, 0.25 s | They keep the list inside the frame budget and mean nothing to a player | The performance budgets change | pending |

The colors in the profession chooser's EllesmereUI sample and the white base of the skill bar are already in `Kit.skinValues` (`tests/run.lua:98`) and are not repeated.

## Standards check

- options-ui-§25 to §30: every new setting is complete in one change, starts at today's value, is stored in the profile and is cached where its path is hot.
- options-ui-§31 and §34: no section over 12 rows and no tab over 6 sections. A headed row never precedes an unheaded one.
- options-ui-§32 and §33: every drawn row says its default and its needs, in the glossary's words.
- options-ui-§21: labels at 40 characters or fewer; sidebar names in Title Case; tab names in sentence case.
- Stored paths do not move for a layout or wording change.

## Trade-offs

- D-1 to D-6 add eleven rows. The pages they land on are short, and none passes 7 rows in a section.
- The label changes in D-12 to D-14 reach the README, the docs and the smoke rows that quote them.
- Leaving D-9 to D-14 costs no player anything but clarity. D-11 is the one where a player could lose lists without being told.
