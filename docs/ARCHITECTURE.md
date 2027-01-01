# Architecture — Ka0s TradeCraft

The engineer brief and the hub of the doc set (documentation-§3). Topic detail lives in the pages the
Documentation map lists; this file keeps a summary and one link per topic.

## Overview

Ka0s TradeCraft adds recipe mats, their sources and a mats bar to WoW Forever's Professions window:
pips and a Have mats filter on the recipe list, badges in the schematic, a Recipe tree of reagents and
sub-recipes with each item's sources, a bar of the trade goods in your bags, tooltip lines, a
shopping list and a tracker. The design is
[docs/superpowers/specs/2026-12-04-tradecraft-design.md](superpowers/specs/2026-12-04-tradecraft-design.md)
and the plan [docs/superpowers/plans/2026-12-04-tradecraft.md](superpowers/plans/2026-12-04-tradecraft.md).
v0.2.0's changes (the Ka0s window chrome on every window, one Recipe tree in two placements, a
second, used-in tree window and the moves between the trees (retired in round 3), the recipe card, the mats bar's new look) are
[docs/superpowers/specs/2026-12-04-tradecraft-v0.2.0-design.md](superpowers/specs/2026-12-04-tradecraft-v0.2.0-design.md)
and [docs/superpowers/plans/2026-12-04-tradecraft-v0.2.0.md](superpowers/plans/2026-12-04-tradecraft-v0.2.0.md).
The window redo after v0.2.0 (the Recipe tree at one width with Character Ledger header bands, a go
column and the shop mark; the card in ItemTree's layout; no TradeCraft block on our own surfaces and
two lines elsewhere; the tracker as a Ka0s HUD; the mats bar's Layout, Look, Counts and names, Items and Order tabs,
its item resolver and its right-click menus) is
[docs/superpowers/specs/2026-12-04-tradecraft-window-redo-design.md](superpowers/specs/2026-12-04-tradecraft-window-redo-design.md)
and [docs/superpowers/plans/2026-12-04-tradecraft-window-redo.md](superpowers/plans/2026-12-04-tradecraft-window-redo.md).
Recipe Tree round 3 (an ItemTree skill bar, an icon header on both cards and an always-visible row
↗; then the 820 px window with a foldable right pane, the reagent card's Sources and Used in tabs and
the retirement of v0.2.0's used-in tree window, whose job the mat view and the Used in tab took:
the card list, `NS.TreeCardList` painting `NS.ReagentCard`'s model under the header, and the mat view,
`NS.RecipeTree.ShowUsedIn`'s one-band root that a mats-bar slot click opens) is
[docs/superpowers/specs/2026-12-05-tradecraft-recipe-tree-round3-design.md](superpowers/specs/2026-12-05-tradecraft-recipe-tree-round3-design.md)
and [docs/superpowers/plans/2026-12-05-tradecraft-recipe-tree-round3.md](superpowers/plans/2026-12-05-tradecraft-recipe-tree-round3.md).
Recipe Tree round 4 (the owner's feedback on round 3: the right pane on the window's fill, the card's
sections as header bands with striped rows, the card icon's item tooltip, a slimmer skill-bar pin,
the Sources list's Chance / Price column, no row ↗, a distinct hover and selection, the recipe
row's reagent tooltip, the side button in the side-tab column, one border-width split to the
footer, no qty stepper and the root band's double-click fold) is
[docs/superpowers/specs/2026-12-06-tradecraft-recipe-tree-round4-design.md](superpowers/specs/2026-12-06-tradecraft-recipe-tree-round4-design.md).
Recipe Tree round 5 (the owner's in-game review of round 4: the side button in the host's side-tab
art, the row tooltip's re-hook, a movable shopping list its buttons open, the tracker mark, quantity
controls, the tracker's remembered close, the tree opening with every Professions window and the pip
in its difficulty color) is
[docs/superpowers/specs/2026-12-06-tradecraft-recipe-tree-round5-design.md](superpowers/specs/2026-12-06-tradecraft-recipe-tree-round5-design.md),
built from [docs/superpowers/plans/2026-12-06-tradecraft-recipe-tree-round5.md](superpowers/plans/2026-12-06-tradecraft-recipe-tree-round5.md).
The bank and alt counts (issues #1 and #3: read from Ka0s Loot History or Syndicator, never captured
here) are [docs/superpowers/specs/2026-12-06-bank-alt-counts-design.md](superpowers/specs/2026-12-06-bank-alt-counts-design.md).
The 2026-12-07 review sweep (the standards audit and the WoW review, collated and fixed) follows
[docs/superpowers/plans/2026-12-07-review-sweep.md](superpowers/plans/2026-12-07-review-sweep.md).
The richer *Ready to craft* toast that opens its recipe, and Shift-click into the open auction house's
search box (owner feedback 2026-12-18) are
[docs/superpowers/specs/2026-12-18-toast-ah-search-design.md](superpowers/specs/2026-12-18-toast-ah-search-design.md),
built from [docs/superpowers/plans/2026-12-18-toast-ah-search.md](superpowers/plans/2026-12-18-toast-ah-search.md).
The account-wide mats bar (every mat the account holds, the bags count and the account total per slot,
ranked by a Locations list; owner request 2026-12-24, the mockup's variant A) is
[docs/superpowers/specs/2026-12-24-matsbar-account-design.md](superpowers/specs/2026-12-24-matsbar-account-design.md),
built from [docs/superpowers/plans/2026-12-24-matsbar-account.md](superpowers/plans/2026-12-24-matsbar-account.md).
Its round 2 (the counters' font and place, the slots' border and background, the flyout's own backdrop;
owner request 2026-12-24) is
[docs/superpowers/specs/2026-12-24-matsbar-look-design.md](superpowers/specs/2026-12-24-matsbar-look-design.md),
built from [docs/superpowers/plans/2026-12-24-matsbar-look.md](superpowers/plans/2026-12-24-matsbar-look.md).
Its round 3 (the counters stacked, the count over "/total", no gray 0; owner request 2026-12-24) is
[docs/superpowers/specs/2026-12-24-matsbar-stack-design.md](superpowers/specs/2026-12-24-matsbar-stack-design.md),
built from [docs/superpowers/plans/2026-12-24-matsbar-stack.md](superpowers/plans/2026-12-24-matsbar-stack.md).
The mats bar's header with its Character and Account switch (TradeCraft#7) and who teaches an unlearned
recipe (TradeCraft#8) are
[docs/superpowers/specs/2026-12-30-matsbar-header-trainers-design.md](superpowers/specs/2026-12-30-matsbar-header-trainers-design.md),
built from [docs/superpowers/plans/2026-12-30-matsbar-header-trainers.md](superpowers/plans/2026-12-30-matsbar-header-trainers.md).

**Clients: WoW Forever only (clients-§2, clients-§9).** The recipe data (LibKa0s-Recipes-1.0) and the
optional source data (the ForeverDB addon, through LibKa0s-ForeverDB-1.0) exist only on WoW Forever.
The TOC carries `## Interface: 16001` with `## AllowLoadGameType: camelot` and
`## ExcludeLoadGameType: standard`.

Every surface the two designs name ships, in five layers:

- **The substrate** (the plan's M1): the Ace3 entry, one LibKa0s setup file per major (a descriptor
  and a degradation stub each), the schema and its pages, the launcher, the skin seam, the Show
  window key binding, and the event dispatcher with the stand-down latch.
- **The data core** (M2): bag counts per debounced generation (`NS.Counts`), the learned-recipe
  cache (`NS.Known`), recipe facts (`NS.RecipeFacts`), craftability with the "+N" sub-recipe
  simulation (`NS.Craft`), source classification (`NS.Classify`), the bank and alt counts read from
  Ka0s Loot History or Syndicator (`NS.Holdings`; its account read, `AccountItems`, splits every item
  the account holds per location for the mats bar) and the generated mat-category seed.
- **The Professions window** (M3, M4): a mats pip on each recipe row, the Have mats filter and Add
  to shopping list and Add to tracker on the row's right-click menu (`NS.RecipeList`, R9-TC1); a source badge on each reagent of the selected recipe, its best source on hover,
  and the "Recipe tree ›" and "Add to shopping list" buttons under them (`NS.ReagentBadges`).
  Beside EllesmereUI's profession restyle, a per-profile choice of who styles the recipe rows
  (`NS.ProfessionChoice`, `profession.owner`, R9-TC4) asked once through a chooser
  (`NS.ProfessionChooser`), written back to EllesmereUI's Profession Tabs option at login.
- **The Recipe tree and the mats bar** (M5, M6): a recipe or an item expanded into its reagents and
  their sub-recipes with the roll-up of what is left to gather and buy (`NS.TreeModel`), drawn by one
  view (`NS.TreeView`) in one window, the Recipe tree (`NS.RecipeTree`, v0.2.0's M2), a child of
  UIParent with two placements: docked beside the Professions window's right edge (past other
  addons' side tabs, following the window through a follower frame of ours) or floating. Its
  `Recipe tree ›` button opens and closes it; since round 5 it docks with every show of the
  Professions window while `tree.open` (a drawn preference) holds, unless the player left it closed
  (`char.treeOpen`, round 5d). The Professions window carries the tree's own side tab while it shows, made from the
  client's `LargeSideTabButtonTemplate` (`Ability_Repair`, checked while the tree shows, a click
  toggles it) in the column of side tabs on the window's right edge, in the first slot no other
  addon's tab takes (`NS.TreeReopen`; its host look is an accepted deviation below); dragging the
  docked title bar floats it, the dock mark returns it, and the lock mark (`tree.locked`) holds it.
  It wears the shared Ka0s window chrome (`NS.TreeChrome`, v0.2.0's M3): the title
  `TradeCraft - Recipe Tree` (820 px wide in both placements, its marks shop, track, fold, dock, lock,
  minimize (only while it floats), settings and close; the fold mark folds the right pane away to the 342 px tree pane alone,
  remembered per character in `char.treeFolded`; the right pane sits on the window's own fill, as the
  tree pane does, behind a 1 px hairline, round 4), the column header, Character
  Ledger-style header bands for the recipe and its crafted reagents, striped rows with tooltips, a
  neutral hover and a gold selection with a left edge (`NS.TreeRows`, round 4; the go column went), an
  action bar and the library Footer. Its right pane follows the selected row (v0.2.0's M5,
  `NS.TreeCard` over the pure `NS.RecipeCard`, laid out as ItemTree's tooltip by the window redo's R2:
  a gold title, gold section heads 8 px apart, right-aligned values in coins): the recipe row shows
  the recipe card (craft counts, the four-band skill bar with its thresholds under it,
  `NS.TreeCardBar`, the skill-up chance in its band's color, where each gathered
  reagent comes from,
  the cost table priced vendor first then by Auctionator (`NS.Prices`, read only) and the sell and
  auction lines with their profit per craft, under Profit / Loss); a reagent row shows the reagent card (held and needed
  under its icon header, then round 3 R3's Sources and Used in tabs: `NS.TreeCardList` painting
  `NS.ReagentCard`'s models, the sources in folding bands by kind with waypoints, the recipes using
  it with a click that opens one). A row's Ctrl-click shows where its item is used (its card's Used in
  tab, or for the recipe root the mat view, `NS.RecipeTree.ShowUsedIn`: the made item alone). Round 4
  gave the card's sections the card list's look (header bands, striped rows), the icon its item
  tooltip, the skill bar a slim pin under one caret, and the Sources list a Chance / Price column.
  A recipe not learned yet opens its card with Taught by: the nearest trainer, or the pattern and its
  best source (`NS.RecipeTaught`, TradeCraft#8).
  `/tc show|hide|toggle`, the binding, `/tc tree <item>` and an item link's Alt+click open it too. The mats bar scans the bags by mat category once
  per bag generation (`NS.MatsBar`), and with Count the whole account on and Loot History or
  Syndicator answering, every mat the account holds in a ticked location once per holdings generation
  too: each slot its bags count and, stacked under it as `/N` by default, the account total, a mat held only
  elsewhere dimmed, and the mats ranked by the Locations list's order (`NS.MatsBar.Locations`,
  `settings/LocationList.lua`; the account-wide design of 2026-12-24); a header over either layout
  switches between the bags and the account (`NS.MatsBarHeader`, TradeCraft#7); deciding what shows and where through one resolver
  (`NS.MatsBarItems`: Always show, Never show, category moves and the player's own categories, the
  window redo's R6), laid out and painted by the Mats Bar page's General, Layout, Look and Counts and names tabs (R5; the General tab
  since the settings rework, `docs/settings-rework/2026-12-09/`), and draws one button per category with a flyout
  (`NS.MatsBarBar`) or one row per category (`NS.MatsBarGrid`), every slot in ConsumableMaster's
  macro-bar look from the skin's HUD tokens (`NS.MatsBarSlot`, v0.2.0's M7) and its tooltip the
  game's own item tooltip with the slot's two extra lines and no TradeCraft block (owner ruling 8,
  the window redo's R3; a reagent or mat row of either tree shows the same); a slot's right-click opens its menu (Move to category, Always show,
  Never show, Open the shopping list; a category button's: the shopping list and Mats bar settings,
  `NS.MatsBarSlot.MenuRows`), and its click shows where the mat is used: the Recipe tree's mat view
  (`NS.RecipeTree.ShowUsedIn`, round 3 R4), the mat alone as one band with the card on its Used in
  tab (Recipe / Uses / Status / Can), floating, or docked while the Professions window is open. v0.2.0's
  separate used-in window (M4) and its back and forward retired with round 3 R4. A Recipe tree row's
  moves (`NS.TreeNav`): Ctrl-click and the row menu's first row show where its
  item is used (`TN.ShowUsedIn`), Shift-click links the item, and the menu offers Show where it's used,
  Show in Professions, Link to chat, Add to shopping list and Add to tracker. Test mode's sample acts on nothing
  through any of them (`NS.TreeNav.Live`).
- **The extras** (M7, M8): the item tooltip's block (`NS.Tooltip`), the shopping list and its
  window beside the merchant (`NS.Shopping`, `NS.ShoppingWindow`, `TradeCraft - Shopping List` on the
  shared chrome since v0.2.0's M6), the tracker
  with its ready toast (`NS.Tracker`, a Ka0s HUD since the window redo's R4: a title band, a folding
  band per recipe and a bar per mat, `NS.TrackerRows`), waypoints to a source (`NS.Waypoint`), test mode's samples on
  every surface (`NS.TestMode`), the probe (`NS.Probe`), the diagnostics sections and the perf
  buckets over every hot path.

## Module Map

Every file, its responsibility and why the TOC orders it as it does: [module-map.md](module-map.md).
In short: `core/` holds the identity, the constants, one setup file per LibKa0s major (Media, Env,
Core, Skin, Bus, Widgets, Lifecycle, Perf, DebugLog, Launcher, ForeverDB, Recipes, Announce, WaypointArrow), the compat
layer, the AceAddon entry with the event dispatcher and test mode (`core/TradeCraft.lua`) and the
store (`core/Database.lua`); `defaults/` holds the defaults tree and the generated mat-category
seed; `modules/` holds the data core (counts, bank and alt holdings, known recipes, recipe facts,
craftability, classification), the recipe list's pips and Have mats filter, the reagent source badges, test mode's samples, the Recipe tree (model, view, its one window, the card and a row's moves), who teaches a recipe, the mats bar and its header, the item tooltip's block, the
shopping list and its window, the tracker, the probe and the diagnostics sections; `settings/` the schema, the slash table, the panel's pages and the Mats Bar page's Locations drag list (`settings/LocationList.lua`).

**Library surfaces taken over (IR-R-TradeCraft, LibKa0s v1.138.0).** Every icon's art is cropped by
LibKa0s-Core-1.0's `ICON_CROP` (0.08) through `core/CoreSetup.lua`'s seam (`NS.CropIcon`,
`NS.SetIcon`, `NS.IconFloor`, `NS.IconText`), the mats bar's Icon zoom floored at it; no file but the
seam and the tree chrome sets texture coordinates. The waypoint provider list, its labels, its row
and its TomTom call are LibKa0s-WaypointArrow-1.0's (LibKa0s#141; `core/Compat.lua` no longer reads
TomTom). The item tooltip block's colors come from LibKa0s-TooltipBlock-1.0's line roles (#142). The
stand-down withdraws a pending ForeverDB load and Full's `"failed"` is the library's (#155). The
tooltip's idle warm builds the recipe index stepped (#158). The Mats Bar page's category order and its Locations list are
LibKa0s-Widgets-1.0 ReorderPools (#161), TradeCraft's two reorder lists, so no site stays on
ReorderList.

## Settings Schema

The SavedVariables shape, every default and the migration path: [schema.md](schema.md). One write
seam, `NS.SetByPath` (architecture-§5), over LibKa0s-Schema-1.0; the panel, the CLI and the resets
read the same rows. Pages: General, Recipe List, Recipe Tree, Mats Bar, Tooltips, Shopping and Tracker,
Profiles ([settings-panel.md](settings-panel.md)). A feature page's first tab is General where it holds
the page's switch (Mats Bar, Tooltips) and is otherwise named for what it holds (options-ui-§13, G-31);
the layout was last reorganized by the settings rework (`docs/settings-rework/2026-12-09/`), and the
settings review of 2026-12-30 (`docs/settings/2026-12-30/`) added the Mats Bar's Counts and names tab. The
account-wide mats bar adds `bar.account` (Count the whole account, default on), a tick per location
(`bar.where.<key>`, all eight on) and their priority (`bar.whereOrder`, a `map` row), drawn first on the
Mats Bar page's Items tab; no schema step, since AceDB fills the new keys from the defaults. The bar's
header adds `bar.header` (Show header, default on), and its switch writes `bar.account`.

## Message Bus

Eleven messages in one strict catalog (`NS.MSG`, `core/Bus.lua`, over LibKa0s-Bus-1.0's `Catalog`,
so a misspelled name raises); `NS.Bus` is the same table as `NS.MSG`. One publisher target
(`NS.bus`) sends, and every consumer registers on its own target from `NS.NewBusTarget()`, all taken
down by the stand-down. Each message's sender, payload and subscribers are in
[message-bus.md](message-bus.md). The mats bar follows `HOLDINGS_CHANGED` as well as `BAGS_CHANGED`
since the account-wide design: an alt's mail scanned or a data source come or gone recounts it in
place, and while its account mode is off only the header's switch is lit again.

## Slash Commands

`/tc` and `/tradecraft`, 25 verbs over one dispatcher: [slash-dispatch.md](slash-dispatch.md).
Round 3 R4's retirement of the used-in tree window left the count at 25: no verb and no launcher entry
opened that window, so nothing was aliased, removed or added (pinned by `tests/test_launcher.lua`).

## Event Subscriptions

One dispatcher (`NS.FEATURE_EVENTS`, `core/TradeCraft.lua`): `PLAYER_REGEN_DISABLED` (test mode ends;
the bar's visibility ladder; the tracker's Hide in combat), `PLAYER_REGEN_ENABLED` (the ladder; the tracker back; the profession window chooser held back by combat; no
ForeverDB load runs here since the perf-loads run: LibKa0s-ForeverDB-1.0's scheduler hears combat's
end itself and loads on a later frame, `docs/performance.md` *Data addons*),
`ITEM_DATA_LOAD_RESULT` (an open tree, the mats bar, the shopping window or the tracker, waiting on an uncached item, repaints once),
`GET_ITEM_INFO_RECEIVED` (the hovered mats-bar slot's item tooltip refills when its item arrives),
`MERCHANT_SHOW` / `MERCHANT_UPDATE` / `MERCHANT_CLOSED` (the shopping window's auto-open, its stock repaint and close), `ZONE_CHANGED_NEW_AREA` (the tooltip memo, the recipe card's kept gathered zones and who teaches a recipe drop), `BAG_UPDATE_DELAYED` (the bag
generation's debounce) and `TRADE_SKILL_LIST_UPDATE` / `TRADE_SKILL_DATA_SOURCE_CHANGED` (the
learned-recipe cache; the data-source change also shows or hides the Have mats chip for the new
view, retries a recipe-list or reagent-badge hook that failed, and restarts the Have mats pass). The
recipe list, the reagent badges and the Recipe tree's follower hang on Blizzard_Professions through
`EventUtil.ContinueOnAddOnLoaded`, not an event row; the Recipe tree's selection comes from one
EventRegistry callback (`ProfessionsRecipeListMixin.Event.OnRecipeSelected`), registered on every
stand-up and unregistered by the stand-down. Registered on enable and on every stand-up, all taken down by the stand-down
([data-flow.md](data-flow.md)).

## Taint Notes

Every frame is a plain insecure frame, nothing writes a field onto a Blizzard frame, and every
hook is a secure post-hook or an owned callback. The full notes, frame by frame, are in
[taint.md](taint.md).

## Known Limitations

The bank and alts count only through Ka0s Loot History or Syndicator, several WoW Forever API shapes are assumed until `/tc probe`
or a smoke row confirms them, and 225 of the 289 smoke checks have passed in the client (counted 2027-01-01; 64 are pending). The full list is in
[known-limitations.md](known-limitations.md).

## Documentation map

### Required (documentation-§3, Tier 1)

| Doc | Covers |
|---|---|
| `ARCHITECTURE.md` | This file — the hub: overview, module map summary, schema, bus, slash, events, pointers to taint and limitations, this map, deviations |
| `scope.md` | What TradeCraft answers, and what it deliberately leaves alone |
| `module-map.md` | Every non-vendored file, its responsibility and the TOC's load order |
| `schema.md` | The SavedVariables shape, every default and the migration path |
| `settings-panel.md` | The `Page \| Covers` table and the page → tab → row tree |
| `data-flow.md` | Lifecycle, events, the stand-down, test mode, what the surfaces draw |
| `common-tasks.md` | Recipes: add a setting, a slash verb, a message, an event, a locale string, a perf bucket, a probe fact |

### Conditional (documentation-§3, Tier 2)

| Doc | Status | Trigger |
|---|---|---|
| `slash-dispatch.md` | Present | Eight verbs or more in `NS.COMMANDS` (25 as measured on 2026-12-25) |
| `forever-quirks.md` | Present | Clients is `Forever` (forever-quirks-§1); holds the vendored Forever catalog |
| `forever-probes.md` | Present | Clients is `Forever` and 15 of its 16 probes are unanswered (2026-12-25); the own section of `forever-quirks.md` points at it |
| `debug.md` | Present | The diagnostics dump and the probe are debug surfaces beyond the default console (debug-logging-§14) |
| `profiles.md` | Present | The Profiles page ships in the options UI |
| `perf-analysis/README.md` | Present | The performance harness is wired (`core/PerfSetup.lua`) |
| `compat-layer.md` | Present | The compat family (`core/Compat.lua`, `core/CompatMerchant.lua`) publishes three or more addon-specific shims (83 counted by the standard's grep, 2026-12-30: 77 in `core/Compat.lua`, 6 in `core/CompatMerchant.lua`) |
| `known-limitations.md` | Present | Known Limitations passed 60 lines (74 at v0.2.0); the hub keeps a pointer |
| `taint.md` | Present | Taint Notes passed 60 lines (76 at v0.2.0); the hub keeps a pointer |
| `midnight-quirks.md` | Not applicable | Clients is `Forever`: the Retail catalog is carried only where Clients includes Retail |
| `message-bus.md` | Present | 11 messages, more than ten (2026-12-07) |

### Verification and record (documentation-§3)

| Doc | Covers |
|---|---|
| `testing.md` | How to run the harness and lint under the Forever profile; the green commit gate |
| `smoke-tests.md` | The in-game smoke-test suite, on WoW Forever |
| `test-cases.md` | The generated case inventory (authoritative pass count) |
| `performance.md` | The addon performance page: buckets, brackets, the capture workflow |
| `automated-tests/README.md` | What the automated-test record is and how to produce it |
| `automated-tests/RESULTS.md` | One row per run; generated by the runner, never hand-edited apart from the watch list's `Disposition` column (automated-tests-§4) |

### Addon-specific (documentation-§3, Tier 3)

| Doc | Covers |
|---|---|
| `validate-seeds.md` | The seed-validation contract `/dev-copilot:wow-validate-seeds` runs: the generated mat-category seed (`defaults/MatCategories_Forever.lua`, flavor `forever-matcats`), its tools, rulings, bundles and gate |
| `curseforge.json` | The CurseForge-only project settings (categories, flags, relations, logo hash) that `/dev-copilot:wow-update-curseforge-project` manages; absent keys are unmanaged |

Frozen and generated material is out of the map and named once per directory, in documentation-§3's
own list (v2.129.0): `docs/audits/`, `docs/reviews/`, `docs/automated-tests/<run>/`,
`docs/perf-analysis/<run>/`, `docs/revendor/<date>-v<tag>/`, `docs/seed-research/<date>-<flavor>/`,
`docs/test-sim/<date>/`, `docs/settings-rework/<date>/`, `docs/settings/<date>/`,
`docs/debug-coverage/<date>/`, `docs/pre-release-checklist/`, `docs/superpowers/` and
`docs/investigations/`. The kit's US-English gate skips the same stores itself (kit revision 73), so
this repo declares no prose waiver. `docs/audits/`, `docs/reviews/`, `docs/automated-tests/<run>/`,
`docs/perf-analysis/<run>/`, `docs/revendor/<date>-v<tag>/`, `docs/settings-rework/2026-12-09/`,
`docs/settings/2026-12-30/`, `docs/settings/2026-12-31/`, `docs/settings/2026-12-31-2/`, `docs/settings/2026-12-31-3/`, `docs/settings/2026-12-31-4/`, `docs/debug-coverage/2026-12-30/`, `docs/debug-coverage/2026-12-31/`, `docs/debug-coverage/2026-12-31-2/`, `docs/debug-coverage/2026-12-31-3/`, `docs/pre-release-checklist/`,
`docs/test-sim/2026-12-09/`, `docs/test-sim/2026-12-14/`, `docs/test-sim/2026-12-16/`, `docs/test-sim/2026-12-26/`, `docs/test-sim/2026-12-30/`, `docs/test-sim/2026-12-31/`, `docs/test-sim/2026-12-31-2/`, `docs/test-sim/2026-12-31-3/`, `docs/superpowers/`,
`docs/seed-research/2026-12-04-forever-matcats/` and `docs/seed-research/2026-12-30-forever-matcats/` exist today.

## Documented deviations

| Rule | What differs | Why | Decided | Re-check trigger |
|---|---|---|---|---|
| skinning-§1 / skinning-§9 (the side button) | The Recipe tree's side button (`modules/TreeReopen.lua`) is made from the client's `LargeSideTabButtonTemplate` and draws its art, with the game icon `Ability_Repair`, not the Ka0s skin: no `NS.Skin` call or SkinPaint reaches it, so its art matches its neighbors'. The icon itself still takes the library's 0.08 crop through `NS.SetIcon` (skinning-§11, the owner's R10 of 2026-12-21: all game icon art; IR-R-TradeCraft review), so no skinning-§11 deviation is claimed. A client without the template gets the round 4 Ka0s look | It sits in the Professions window's own side-tab column beside the client's, ForeverCore's and SkillUp's tabs, all from that template; the owner ruled that matching them is the point (round 5: "does not match the look and feel of the other tabs"), as OutfitterReborn's `DEV-SKIN-SHEET-BUTTON` did for the character window | 2026-12-06 owner ruling ([round 5](superpowers/specs/2026-12-06-tradecraft-recipe-tree-round5-design.md)) | The standard gains a host-matched ingress exception, or the client changes its side tabs |
| standalone-windows, *Tooltip placement* (rule 1: the body rule's side) | The recipe row's tooltip on the Professions window (`modules/RecipeList.lua`) opens on the LEFT of the window first (`place.prefer = "left"`), on the right only when the left has no room, and then past the docked Recipe tree (the tree is in its group) | On the right it covers the docked Recipe tree, which stands on the window's right edge; the owner ruled it opens on the left (round 5b: "right overlaps the recipe tree window") | 2026-12-06 owner ruling (round 5b) | The standard gains a side rule for tooltips on a host's window with a Ka0s panel docked to it, or the tree stops docking on the right |
| frame-layering-§1 (T1: a HUD at `MEDIUM`) | The tracker (`modules/Tracker.lua`), a HUD display, sits at `HIGH` (`LAYERS.STRATA.TRACKER`), toplevel, and is raised again each time the Recipe tree's window shows, so it is drawn over the tree, docked or floating. It can also cover other `HIGH` windows where they overlap, the Settings panel among them | The owner wants the tracker readable over the Recipe tree while crafting (round 5b: "raise the strata of the tracker window to be higher than the recipe tree window"); the floating tree is a T4 window at `HIGH`, so `MEDIUM` cannot be over it | 2026-12-06 owner ruling (round 5b) | The standard gains a tier for a HUD that must sit over the addon's own windows, or the owner reports it covering the Settings panel |
| frame-layering-§1 (T4, the window tier) | The docked Recipe tree takes ProfessionsFrame's strata (`Compat.FrameStrata`, MEDIUM when unreadable); only the floating placement is `HIGH` (`LAYERS.STRATA.WINDOW`) (v0.2.0 plan D10) | Docked, the tree is part of the Professions window's layout: at HIGH it would cover the panels the client pushes beside ProfessionsFrame (the character pane) and other addons' side tabs. This keeps v0.1.0's docked layering | 2026-12-04, v0.2.0 plan | Smoke TREE-15 fails, or the standard adds a docked-companion tier |
| library-stack-§7 (a documented-internal `__` member is not contract) | Three header marks set `btn.__tip`, `LibKa0s-Widgets-1.0`'s private field that `WidgetsHeader` reads on each hover, so their tooltips follow the state: the Recipe tree's dock mark (the placement: Undock / Dock beside the Professions window / Docks beside the Professions window when it opens), its fold mark (round 3 R2, the fold: Hide details / Show details since the M6 minimize rollout's ruling D6, `modules/RecipeTree.lua` `paintFold`), and the tracker's lock mark (`modules/Tracker.lua`, locked or not) | v1.135.0 (re-checked 2026-12-16: `WidgetsHeader` moves to minor 7 for the locked grip on expand, and its minimize mark and `W.Fold` still write `__tip`; no `SetTip` arrives) publishes no tooltip setter on a header mark (only `spec.tip` at build); rebuilding the mark on each state change would drop its art and crop | 2026-12-04, v0.2.0 M2 review; widened 2026-12-05 (round 3 R2 review) to the fold mark and the tracker's lock mark | Every re-vendor of LibKa0s: a public `btn:SetTip` (or a tip function) replaces the writes; a renamed field turns `recipe tree: the dock mark docks and undocks`, the `test_tree_fold` fold-mark case (`recipe tree: the fold mark folds the right pane away to 342 px and back`) and `tracker: a title band TradeCraft - Tracker with lock, minimize, settings and close marks` (its tooltip read through the library's OnEnter) red |
| options-ui-§16 (border groups composed by `O.BorderGroup`; anti-pattern #73) | The Mats Bar page's Look tab writes its border block by hand in `settings/PageMatsBar.lua` (Show bar border, Border color with `bar.borderColorClassColor` and `bar.borderColorFromSkin`, Border thickness), and the backdrop's swatch with `bar.backdropColorClassColor` and `bar.backdropColorFromSkin`, instead of composing them. The flyout's own backdrop and border (Look > Flyout, `bar.flyOwnLook` and `bar.fly*`: Show flyout backdrop, Backdrop color with its two companions, Show flyout border, Border color with its two companions, Border thickness; the look design's ML-03, 2026-12-24) is the same block from the same writer (`backdropBlock`), so the two cannot drift. The slots' border (ML-02) is composed by `O.BorderGroup` and is not part of this row | The bar draws no border-style picker (a thickness of 0 follows the skin's bar border through `S.BarBorder`), so the composer's Border style row would govern nothing; its words are English, not locale keys. Everything options-ui-§17 and skinning-§6 ask is kept: each swatch's Use class color immediately to its right (default off, player-scoped, LibKa0s#135 S-2, 2026-12-13), its `<color>FromSkin` companion (default true in the row and the defaults) on the next line, the swatch live, the color resolved class, then skin, then swatch through `NS.FollowColor`, and the border read through `S.BarBorder` with a real style winning | 2026-12-05, window redo R5 review; the flyout block 2026-12-24 ([the look design](superpowers/specs/2026-12-24-matsbar-look-design.md)) | A LibKa0s re-vendor whose `O.BorderGroup` composes without a style picker and takes host words, or the owner rules the bar should offer a border style |
| skinning-§6 (`S.BarGloss(statusBar, fromSkin)` replaces a host's gloss layer) | The recipe card's skill bar (`modules/TreeCardBar.lua`) draws its own gloss: a light over each band's top half (`tc.barGlossHi` to clear) and a shade over its bottom half (clear to `tc.barGlossLo`), through `Compat.SetGradient`, on every skin | `S.BarGloss` draws only where the skin sets `bar.gloss` (Glass alone), as one top-half white gradient at 0.25; the owner-approved round 3 spec (decision 2) wants ItemTree's light and shade on every skin. The bar is not a `W.Bar` either (its file header's WHY NOT) | 2026-12-05, round 3 R1 review | A LibKa0s re-vendor where `S.BarGloss` can be forced on regardless of the skin or takes host tokens for its light and shade |
| localization-§1 (user-facing strings routed through `NS.L`) | The settings shell's own lines stay English: the gray combat notice (`lib.STRINGS.COMBAT_LOCKED_NOTICE`) printed when an `O.IdList` change on the Mats Bar page's Items tab (Always show, Never show, Move a mat) is refused in combat, and the shell's `BUTTON_FAILED` line. The lists' own words (Add, Remove, the status lines) are routed, through `O.IdList`'s `strings` | LibKa0s-Options' `lib.STRINGS` is one library-wide table with no host override, and `libs/` is never edited; the notice is the same line every settings page of every Ka0s addon prints | 2026-12-05, window redo R6 review | A LibKa0s re-vendor whose Options shell takes host words for its refusal lines, or the first non-English locale file added to `locales/` |
| library-stack-§6 (an addon does not read `EllesmereUIDB` itself; the skin library's provider is the only exception) | `core/Compat.lua` reads two keys of EllesmereUI's saved settings, `EllesmereUIDB.reskinProfessions` and `EllesmereUIDB.professionTabs` (its Profession Tabs option), and writes `professionTabs` alone, from the profile's `profession.owner`: at a pick, a login, an enable and a profile change, never while TradeCraft is disabled, with a reload offered where it changed ([known limitations](known-limitations.md)) | Both addons draw on the same recipe rows, and EllesmereUI publishes no query or setter for the option, so the player's choice of one styler can only be read and kept through its table | 2026-12-16 owner ruling (feedback round 9, R9-TC4) | EllesmereUI publishes an API for its Profession Tabs option, or stops restyling the recipe rows |

The plan lists Skin as a page of its own; skinning-§3 puts the skin on General as the Skin tab (key
`Appearance`) before Keybindings, and the scaffold follows the standard, so no row is needed for it.

**Surface classification (standalone-windows, frame-layering-§1).** Two M7 frames are not
standalone windows, so the standalone-window MUSTs (UISpecialFrames, SetToplevel, window tier,
persisted position) are not owed in full, and no deviation row is needed:

- The **tracker** (`modules/Tracker.lua`) is a T1 HUD element, like the mats bar: no Escape close,
  moved by its title band and locked by the `tracker.locked` row, its drop point persisted per
  character (`char.trackerPoint`). Its strata and toplevel are not the T1 HUD's: they are a
  Documented deviations row (frame-layering-§1, T1), set in `NS.Constants.LAYERS`
  (`core/Constants.lua`, whose header comment lists every frame's tier). Since the window redo's R4
  its title band
  (`NS.TreeChrome.BuildHud`) carries lock · settings · close: it is a display the player keeps on
  screen and moves with Locked, so standalone-windows' primary-window marks apply (the settings mark
  opens the Shopping and Tracker page). The tracker is 310 px wide, not the mockup's 270. Since the
  M6 minimize rollout (MIN-TC, ruling D8: a HUD with a permanent title band takes the mark) the band
  carries lock · minimize · settings · close and folds to itself (`tracker.minimized`), and the title
  is fitted left of the four marks (the chrome's SetTitleFit), which a centered title no longer clears.
- The **shopping window** (`modules/ShoppingWindow.lua`) is a secondary window, opened by an event
  (MERCHANT_SHOW) and by a slash verb (`/tc shop`), with a saved position of its own. It is not a
  companion of MerchantFrame: it fails standalone-windows' Owned and Bound tests (2026-12-07 review
  C06, owner decision), so it carries the settings mark. At a vendor it is placed by an anchor to the
  merchant's right edge; since round 5 its title bar drags it
  (always, no lock) and the drop is kept per character (`char.shopPoint`), used whenever it opens
  away from a vendor (the screen's center before any drop); it takes the window tier, SetToplevel and Escape
  (UISpecialFrames), so the standalone-window placement rules need no register row. Since v0.2.0's
  M6 it is built on the shared chrome (`NS.TreeChrome`; its marks are settings · close through
  `HeaderButtons`, the settings mark opening the Shopping and Tracker page, and no lock; since the M6
  minimize rollout minimize · settings · close, the minimize mark folding it to its title bar,
  `shop.minimized`, with the title fitted left of the three marks), titled `TradeCraft - Shopping List`, with the column header, striped rows, the action bar (Later
  and Buy) and the library Footer (the total, the version); its title bar takes `title.height`
  through the chrome, so the D7 copy (`C.SHOP_WINDOW.TITLE_H`) and its register row are gone. The Recipe tree is not a companion: since v0.2.0's M2 it is one primary window
  in both placements, movable (its docked title bar drags off to float), with a saved `tree.point`
  and the close, settings and lock marks; since the M6 minimize rollout (MIN-TC, ruling D2) the stock
  minimize mark too, shown only while it floats (`tree.minimized`). (v0.2.0's second primary window, the used-in tree, retired
  with round 3 R4; its drop point is dropped by the store's 2 -> 3 step.)

If the owner reads the tracker as a standalone window, that becomes a Documented deviations row.

The **profession window chooser** (`modules/ProfessionChooser.lua`, R9-TC4) is a one-time question,
like the library's skin picker, not a primary window: DIALOG strata (frame-layering-§1, the T6 row in
`NS.Constants.LAYERS`' header), toplevel, clamped, faded in and out by the General page's Window tab
(the stand-down's and a profile change's hides land at once), closed by its × and Escape (UISpecialFrames),
dragged by its title bar and centered on each show, with no saved position and no settings mark (its
footer names the settings row). Its skin picker ordering follows AuraMaster's preset picker: the
chooser first, the picker after it closes.

**Window strata (frame-layering-§1, T4).** The Recipe tree window and the shopping window are windows
opened on demand, so both are `HIGH` (`LAYERS.STRATA.WINDOW`; one window kind, one key), the owner's
ruling of 2026-12-04. The Recipe tree is HIGH while floating; docked, it takes ProfessionsFrame's
strata (`Compat.FrameStrata`, MEDIUM when unreadable), so it does not cover the panels pushed beside
the Professions window (v0.2.0 plan D10, a register row; smoke row TREE-15). Every other frame's
strata and level, the HUD's and the flyout's among them, are in the header comment of
`NS.Constants.LAYERS` (`core/Constants.lua`); the tracker's is a Documented deviations row
(frame-layering-§1, T1).

### Files over the 1500-line cap

Nothing is over the cap. The files in the 1000-1500 band, each with its disposition, are
`docs/automated-tests/RESULTS.md`'s *Files by `layout-§1` band* table, regenerated with every
automated-test record; this hub does not restate their line counts.
