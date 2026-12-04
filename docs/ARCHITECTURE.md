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
v0.2.0's changes (the Ka0s window chrome on every window, one Recipe tree in two placements, the
Mats tree and the moves between the trees, the recipe card, the mats bar's new look) are
[docs/superpowers/specs/2026-12-04-tradecraft-v0.2.0-design.md](superpowers/specs/2026-12-04-tradecraft-v0.2.0-design.md)
and [docs/superpowers/plans/2026-12-04-tradecraft-v0.2.0.md](superpowers/plans/2026-12-04-tradecraft-v0.2.0.md).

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
  simulation (`NS.Craft`), source classification (`NS.Classify`) and the generated mat-category seed.
- **The Professions window** (M3, M4): a mats pip on each recipe row and the Have mats filter
  (`NS.RecipeList`); a source badge on each reagent of the selected recipe, its best source on hover,
  and the "Recipe tree ›" and "+ Shopping list" buttons under them (`NS.ReagentBadges`).
- **The Recipe tree and the mats bar** (M5, M6): a recipe or an item expanded into its reagents and
  their sub-recipes with the roll-up of what is left to gather and buy (`NS.TreeModel`), drawn by one
  view (`NS.TreeView`) in one window, the Recipe tree (`NS.RecipeTree`, v0.2.0's M2), a child of
  UIParent with two placements: docked beside the Professions window's right edge (past other
  addons' side tabs, following the window through a follower frame of ours) or floating. Its
  `Recipe tree ›` button opens and closes it and the choice is remembered (`tree.open`); dragging the
  docked title bar floats it, the dock mark returns it, and the lock mark (`tree.locked`) holds it.
  It wears the shared Ka0s window chrome (`NS.TreeChrome`, v0.2.0's M3): the title
  `TradeCraft - Recipe Tree`, the column header, striped rows with tooltips (`NS.TreeRows`), an
  action bar and the library Footer. Its right pane follows the selected row (v0.2.0's M5,
  `NS.TreeCard` over the pure `NS.RecipeCard`): the recipe row shows the recipe card (craft counts,
  the skill bar and thresholds, the skill-up chance, the Use text, the gathered reagents' sources,
  the cost table priced vendor first then by Auctionator (`NS.Prices`, read only) and the sell and
  auction lines with profit per skill-up); a reagent row shows the reagent card (held and needed,
  its sources with waypoints, its price, the recipes using it and a link to the Mats tree).
  `/tc show|hide|toggle`, the binding, `/tc tree <item>` and an item link's Alt+click open it too. The mats bar scans the bags by mat category once
  per bag generation (`NS.MatsBar`) and draws one button per category with a flyout
  (`NS.MatsBarBar`) or one row per category (`NS.MatsBarGrid`), every slot in ConsumableMaster's
  macro-bar look from the skin's HUD tokens (`NS.MatsBarSlot`, v0.2.0's M7) and its tooltip the
  game's own item tooltip with the slot's extras after TradeCraft's block (owner ruling 8; a reagent
  or mat row of either tree shows the same); a slot's click opens the Mats tree
  (`NS.MatsTree`, v0.2.0's M4), a floating window on the chrome listing the recipes that use the
  mat (Used in / Uses / Status / Can), with back and forward through what it opened. The two trees
  link (`NS.TreeNav`): the row under the pointer names the other tree, Ctrl-click opens it there,
  Shift-click links the item, a right-click opens the row menu (open in the other tree, Show in
  Professions, link, + Shopping list, Track) and each title bar's swap mark opens the selected row
  in the other tree. Test mode's sample acts on nothing through any of them (`NS.TreeNav.Live`).
- **The extras** (M7, M8): the item tooltip's block (`NS.Tooltip`), the shopping list and its
  window beside the merchant (`NS.Shopping`, `NS.ShoppingWindow`, `TradeCraft - Shopping List` on the
  shared chrome since v0.2.0's M6), the tracker
  with its ready toast (`NS.Tracker`), waypoints to a source (`NS.Waypoint`), test mode's samples on
  every surface (`NS.TestMode`), the probe (`NS.Probe`), the diagnostics sections and the perf
  buckets over every hot path.

## Module Map

Every file, its responsibility and why the TOC orders it as it does: [module-map.md](module-map.md).
In short: `core/` holds the identity, the constants, one setup file per LibKa0s major (Media, Env,
Core, Skin, Bus, Widgets, Lifecycle, Perf, DebugLog, Launcher, ForeverDB, Recipes, WaypointArrow), the compat
layer, the AceAddon entry with the event dispatcher and test mode (`core/TradeCraft.lua`) and the
store (`core/Database.lua`); `defaults/` holds the defaults tree and the generated mat-category
seed; `modules/` holds the data core (counts, known recipes, recipe facts, craftability,
classification), the recipe list's pips and Have mats filter, the reagent source badges, test mode's samples, the Recipe tree (model, view and its one window), the Mats tree and the moves between the trees, the mats bar, the item tooltip's block, the
shopping list and its window, the tracker, the probe and the diagnostics sections; `settings/` the schema, the slash table and the panel's pages.

## Settings Schema

The SavedVariables shape, every default and the migration path: [schema.md](schema.md). One write
seam, `NS.SetByPath` (architecture-§5), over LibKa0s-Schema-1.0; the panel, the CLI and the resets
read the same rows. Pages: General, Recipe list, Recipe tree, Mats bar, Tooltips, Shopping and tracker,
Profiles ([settings-panel.md](settings-panel.md)).

## Message Bus

| Message | Sender | Payload |
|---|---|---|
| `TEST_MODE_CHANGED` (`Ka0s_TradeCraft_TestModeChanged`) | `core/TradeCraft.lua`, every test-mode edge | `on` (boolean) |
| `BAGS_CHANGED` (`Ka0s_TradeCraft_BagsChanged`) | `modules/Counts.lua`, once per debounced `BAG_UPDATE_DELAYED`; the open trees rebuild and the mats bar scans the bags again on it | the new generation (integer) |
| `KNOWN_CHANGED` (`Ka0s_TradeCraft_KnownChanged`) | `modules/Known.lua`, a refresh that changed a learned set | `parentSkillLineID` |
| `RECIPE_SELECTED` (`Ka0s_TradeCraft_RecipeSelected`) | `modules/RecipeTree.lua`, from EventRegistry's `ProfessionsRecipeListMixin.Event.OnRecipeSelected` (M5); the Recipe tree follows it in both placements while it is not pinned | `recipeID` |
| `TRACK_CHANGED` (`Ka0s_TradeCraft_TrackChanged`) | `modules/Tracker.lua` (M7), on add, remove or a count change | none |
| `SHOP_CHANGED` (`Ka0s_TradeCraft_ShopChanged`) | `modules/Shopping.lua` (M7), on add, buy, remove or clear; the shopping window repaints | none |
| `FDB_LOADED` (`Ka0s_TradeCraft_ForeverDBLoaded`) | `modules/TreeView.lua` after the first open's `LoadFull()` (M5); `modules/ReagentBadges.lua` repaints the recipe on screen on it and every open tree rebuilds | `ok` (boolean), `reason` |
| `TREE_TOGGLE` (`Ka0s_TradeCraft_TreeToggle`) | `modules/ReagentBadges.lua`, the schematic's "Recipe tree ›" button (M4; renamed from `TREE_OPEN` in v0.2.0's M2); `modules/RecipeTree.lua` `RT.ToggleFromButton` hides the tree when it is shown, following and on that recipe, else shows that recipe | `recipeID` |
| `SHOP_ADD` (`Ka0s_TradeCraft_ShopAdd`) | `modules/ReagentBadges.lua`, the schematic's "+ Shopping list" button (M4), and the Recipe tree's action bar (M5; the footer until v0.2.0's M3); `modules/Shopping.lua` subscribes (M7) | `recipeID`, `qty` |
| `TRACK_ADD` (`Ka0s_TradeCraft_TrackAdd`) | `modules/TreeView.lua`, the Recipe tree action bar's "Track xN" (M5; the footer until v0.2.0's M3); `modules/Tracker.lua` subscribes (M7) | `recipeID`, `qty` |

The catalog is strict (LibKa0s-Bus-1.0's `Catalog`), so a misspelled name raises. `NS.Bus` is the
same table as `NS.MSG`, the spelling the plan's interfaces use. `modules/RecipeFacts.lua` subscribes
to `KNOWN_CHANGED` (its cache); `modules/Known.lua` also invalidates it directly when a profession
becomes readable.

## Slash Commands

`/tc` and `/tradecraft`, 25 verbs over one dispatcher: [slash-dispatch.md](slash-dispatch.md).

## Event Subscriptions

One dispatcher (`NS.FEATURE_EVENTS`, `core/TradeCraft.lua`): `PLAYER_REGEN_DISABLED` (test mode ends;
the bar's visibility ladder), `PLAYER_REGEN_ENABLED` (the ladder; the reagent badges' first-use
ForeverDB load deferred from combat; the Recipe tree's deferred first-open loads; the shopping-list
adds refused in combat),
`ITEM_DATA_LOAD_RESULT` (an open tree, the mats bar, the shopping window or the tracker, waiting on an uncached item, repaints once),
`GET_ITEM_INFO_RECEIVED` (the hovered mats-bar slot's item tooltip refills when its item arrives),
`MERCHANT_SHOW` / `MERCHANT_UPDATE` / `MERCHANT_CLOSED` (the shopping window's auto-open, its stock repaint and close), `ZONE_CHANGED_NEW_AREA` (the tooltip memo drops), `BAG_UPDATE_DELAYED` (the bag
generation's debounce) and `TRADE_SKILL_LIST_UPDATE` / `TRADE_SKILL_DATA_SOURCE_CHANGED` (the
learned-recipe cache; the data-source change also shows or hides the Have mats chip for the new
view, retries a recipe-list or reagent-badge hook that failed, and restarts the Have mats pass). The
recipe list, the reagent badges and the Recipe tree's follower hang on Blizzard_Professions through
`EventUtil.ContinueOnAddOnLoaded`, not an event row; the Recipe tree's selection comes from one
EventRegistry callback (`ProfessionsRecipeListMixin.Event.OnRecipeSelected`), registered on every
stand-up and unregistered by the stand-down. Registered on enable and on every stand-up, all taken down by the stand-down
([data-flow.md](data-flow.md)).

## Taint Notes

- Every frame is a plain insecure frame; the binding button is a plain `Button`, not a secure
  template, so no protected call is reachable from it.
- Nothing writes a field onto a Blizzard frame. The recipe-list pips (the plan's M3) keep each row's
  decoration in a weak-keyed side table, parent only our own frames to the row, dim with our own
  texture rather than the row's alpha, and hang on through `ScrollUtil.AddInitializedFrameCallback`
  (kept registered by choice and latch-gated while stood down; it is keyed to `NS.RecipeList` as
  its owner, so it could be removed) and a `HookScript("OnShow")` on the list. The Recipe tree
  (v0.2.0's M2) is one window of ours, always parented to UIParent; docked, it is only anchored to
  ProfessionsFrame's right edge (past other addons' side tabs, read on every host show through
  pcall-guarded geometry reads). A 1x1 follower frame of ours, parented to ProfessionsFrame, drives
  the docked window through its own OnShow / OnHide; nothing is hooked on ProfessionsFrame and
  nothing is written to it. The window's library Footer runs LibKa0s-Core's pixel watch, which
  post-hooks `SetScale` on the window and each ancestor; the window is UIParent's in both
  placements, so the walk is window → UIParent and never reaches ProfessionsFrame (v0.2.0's M3,
  pinned by `tree chrome: the Footer's pixel watch never reaches ProfessionsFrame (TC-07 retired)`;
  the one Blizzard frame it touches is UIParent, whose `SetScale` it post-hooks with
  `hooksecurefunc` and whose `OnSizeChanged` it `HookScript`s, once for every Ka0s window, the
  library-made secure post-hook the standard allows and the only exception to "no field on a
  Blizzard frame";
  [LibKa0s#132](https://github.com/tusharsaxena/LibKa0s/issues/132) stays open as a library issue
  and gates nothing here). The selection comes from an EventRegistry callback owned by
  `NS.RecipeTree`, unregistered on stand-down. The item link's Alt+click (M5) is a `hooksecurefunc`
  post-hook on the global `HandleModifiedItemClick` (never a replacement), made once; its body runs
  under pcall, returns at once while stood down, and opens the window only for Alt alone, so a
  Shift-click's chat insert is never touched. The reagent badges (M4) post-hook the
  SchematicForm's `Init` with `hooksecurefunc` and register for its `AllocationsModified` callback
  under `NS.ReagentBadges` as owner (the form's own CallbackRegistry, Auctionator's path), keep each
  slot's badge in a weak-keyed side table, parent it to the slot, and walk the slot pool through a
  pcall-guarded `EnumerateActive` (every field read off the form or a slot is pcall-guarded too,
  and a forbidden form or slot is skipped); their two buttons are our own, parented to the form.
  Both hook bodies run under pcall, so an error reaches the debug console, never Blizzard's `Init`
  path. The callback sits in the form's CallbackRegistry, so its isolation rests on that registry:
  Retail's `TriggerEvent` runs callbacks through `secureexecuterange`; WoW Forever's is confirmed by
  `/tc probe`'s `secureexecuterange` fact and smoke row BADGES-4 (craft after changing an
  allocation, no taint). The lead ratified the route at the start of M5 (the plan's M4 decisions).
- Never `C_TradeSkillUI.CraftRecipe`, never `CraftingPage:Init`, never `ShowUIPanel` on a Blizzard
  panel.
- Numeric API reads go through `NS.Compat` with `IsSecret`. The item tooltip's hook (the plan's M7)
  is LibKa0s-TooltipBlock-1.0's TooltipDataProcessor post call (or a GameTooltip
  `OnTooltipSetItem` HookScript): it skips a forbidden or comparison tooltip and a secret item id,
  only appends lines (never SetOwner, never Show), runs under the block's guard, and never loads
  ForeverDB.
- The item tooltip our own surfaces show (a mats-bar slot, a reagent or mat row; v0.2.0's M7, owner
  ruling 8) owns GameTooltip for our own element only (LibKa0s-Tooltip-1.0 `Own`), fills it through
  `SetItemByID` and `AddLine` under pcall, skips a forbidden tooltip and hides it only while our
  element still owns it (`HideFor`). TradeCraft writes no field onto GameTooltip (what a surface adds
  is kept in a weak-keyed table keyed by our own element); LibKa0s-Tooltip-1.0's placer keeps its
  own private `__ka0sTip` record on the tooltip it places (library-owned, read by its `Replace`), as
  v0.1.0's `ShowLines` path already did: a register row below. GameTooltip is not protected, so it
  opens in combat; the block keeps its own combat rule. The mats bar's flyout opens on a hover out
  of combat only, and its slots, like the bar's, are plain buttons.
- `BuyMerchantItem` (the shopping window, M7) runs only inside its Buy button's OnClick, never in
  combat, once per ticked row of a snapshot (never more calls than ticked rows), each after the
  merchant slot is read again, for min(n, stock, the most one purchase takes). Nothing else buys.
- `/tc probe` reads presence by type and calls nothing it reports on; its recipe rows read the
  selected recipe's `GetRecipeInfo` fields and skill through `NS.Compat`.
- The recipe card (v0.2.0's M5) only reads: `GetRecipeInfo`'s fields, the profession's `skillLevel`,
  `C_Item.GetItemSpell` / `C_Spell.GetSpellDescription`, `C_Item.GetItemInfo`'s sell price and
  Auctionator's `GetAuctionPriceByItemID`, each through `NS.Compat`, secret-guarded and (the API and
  spell reads) under pcall; its skill bar and lines are our own frames. Nothing is stored.
- "Show in Professions" (the tree row menu, v0.2.0's M4) calls `C_TradeSkillUI.OpenRecipe` alone,
  through `NS.Compat.OpenRecipe` under pcall: a documented C call whose answer Blizzard's own event
  handler acts on, so nothing of ours touches the Professions window. It is offered only for a
  learned recipe, with the API present, out of combat and with no linked or guild profession open,
  refused in combat and while stood down, and `C.NAV.SHOW_IN_PROFESSIONS` turns it off if smoke row
  NAV-6 sees taint. The row menu itself is LibKa0s-Widgets' shared `ContextMenu` (our own frames),
  closed through its `CloseMenu` when the window that opened it hides or the addon stands down, and
  the Mats tree is a plain window of ours.

## Known Limitations

- The mats bar scans bags 0..4, and the reagent bag only where the client defines one (unconfirmed
  on WoW Forever, [forever-quirks.md](forever-quirks.md)); the bank is not scanned. A locked bar with
  nothing to show hides. Its flyout opens up or down by the screen half the button sits in (sideways
  on a vertical bar), not by measured room; that rule is v0.1.0's, unchanged. Its shape is v0.2.0's:
  one column up to six mats, rows of four past that, the biggest stack next to the button, clamped
  to the screen (a long category near a screen edge is pushed back on screen rather than reopened
  the other way).
- Bag counts are bags only: the bank and alts are not counted (TradeCraft#1).
- A profession the character drops stays in the learned-recipe cache, so its recipes still count as
  known sub-recipes until the saved data is cleared. Pruning it waits on reading which lines
  `GetProfessions` lists on WoW Forever (a `/tc probe` fact; [forever-quirks.md](forever-quirks.md)).
- The trade-skill reads (`C_TradeSkillUI`'s parent line, learned list, schematic and linked/guild
  flags) are Retail's shapes, assumed on WoW Forever until `/tc probe` reads them
  ([forever-quirks.md](forever-quirks.md)).
- The kit's AceDB fake has no `char` table, so the data core suites seed `NS.db.char` themselves
  (`tests/datacore_env.lua`); the real AceDB provides it.
- The docked Recipe tree moves past other addons' side tabs only when they are children of
  ProfessionsFrame starting at its right edge, read when the Professions window shows (and once more
  on the next frame); a tab parented elsewhere, or one that appears while the window is already
  shown, is not seen until the next show (smoke row TREE-6). The v0.1.0 collapse tab is gone: the
  `Recipe tree ›` button opens and closes the tree.
- Three title-bar marks draw a glyph, not their catalog icon, until the owner restores the icon
  files from the vendored tag (v0.2.0 plan D6; the run may not write under `libs/`): the dock mark
  draws `D` for `external-link`, the swap mark `‹›` for `transfer` and the Mats tree's back mark `‹`
  for `chevron-left`. `C.ICONS_PENDING` lists the three, so no mark asks for art LibKa0s-Media
  would resolve to a blank texture; the restore commit declares them on CLAUDE.md's
  `LibKa0s icons:` line and takes them out of that table (`icons: every art name the code asks for
  ...` holds the three together).
- Escape with both windows open relies on the same-frame rule (`GetTime()`): whichever of
  ProfessionsFrame and the tree hides first, the tree stays remembered open. Blizzard's
  `CloseWindows` order is unverified on WoW Forever (smoke row TREE-21).
- The design's "≈" on a rate read from the base ForeverDB is drawn as "~" (U+2248 fails the kit's
  glyph guard, which a skin face cannot draw), and it marks every rate while ForeverDB_Full is not
  loaded: ForeverDB carries no per-row "predicted" flag to tell an Era-sourced rate apart.
- A source line's waypoint needs ForeverDB loaded (its
  spots) and points at the nearest spot on the player's continent; a container has no spot, and a
  source only on another continent gets the first spot with no distance.
- The pip colors are skin owner tokens, not rows.
- The Have mats filter dims the recipes you hold no mats for; it does not hide them, even with
  `list.filterMode = "hide"`, until a safe path into the recipe list's data provider is measured on
  WoW Forever ([forever-quirks.md](forever-quirks.md)). Its on/off is for the session.
- The recipe-list pip and the Have mats chip are anchored by the Retail layout, checked against
  wow-ui-source@7e99107 ([forever-quirks.md](forever-quirks.md)): the pip left of the row's label,
  the chip above the Filter dropdown. On Retail's layout the space left of the label is the row's
  skill-up difficulty icon (`SkillUps`), so the pip may cover it; the plan anchors the pip there to
  keep the right edge free for SkillUpForever, and the owner rules on moving it once smoke row
  ROWS-1 records what WoW Forever draws there. Their fit, beside SkillUpForever, is smoke rows
  ROWS-1 and ROWS-4.
- The reagent badges and their buttons are placed by Retail's layout (wow-ui-source@7e99107): each
  badge across its slot's bottom 1..13 px, overlapping the bottom 6 px of the reagent name's box (a
  three-line name can touch it), the buttons under Auctionator's frame
  when it shows, else under the optional reagents or the Reagents block. Their fit on WoW Forever,
  beside Auctionator and ItemTree, is smoke rows BADGES-1 and BADGES-3.
- The first recipe selected in a session loads the base ForeverDB addon (some 12 MB, a short hitch),
  out of combat; in combat it waits for the fight to end. A badge's best source is its tooltip, not
  a line of text, because the slot has no room for one.
- The Have mats filter's work runs only while the recipe list is shown: a bag change with the window
  closed repaints nothing and starts no pass; reopening it repaints and passes again.
- The logo is a placeholder derived from Ka0s Item Search's shield, pending the owner's art.
- The `LibKa0s icons:` line in `CLAUDE.md` keeps `volume-high` although TradeCraft has no sound row:
  it is one of the kit's library-drawn marks (`VendorSync.LIBRARY_MARKS`, the skinned sound picker's
  play button in `OptionsMedia.lua`) every host with a settings list declares, and the vendor gate
  goes red without it. Do not prune it at a re-vendor.
- The recipe card's skill thresholds come from LibKa0s-Recipes-1.0 (`min`, `yellow`, `gray`; green
  their midpoint) until `/tc probe` names WoW Forever's recipe-info fields for them and
  `C.SKILL_THRESHOLD_FIELDS` is filled (smoke row CARD-1); the bar and the chance hide only for a
  recipe neither knows. The player's skill is read for the recipe's own profession: without
  `C_TradeSkillUI.GetProfessionInfoByRecipeID` (unverified on WoW Forever) a recipe of a profession
  that is not open shows no bar or chance, and its profit reads per craft. The bands are drawn on a
  threshold line under a one-fill bar (plan D8).
- Auction prices need Auctionator (optional, read through `Auctionator.API.v1` only, nothing stored);
  without it, or with no scan of the item, the card says "No auction data". A reagent with no vendor
  or auction price marks the total partial and withholds the profit.
- The card's lines never wrap (one line of text per pane line). The Use text is word-wrapped onto
  as many lines as it needs at `C.CARD.WRAP` characters, about what the docked pane holds; any other
  long line (a cost row with a long item name, a profit line) is cut at the pane's width.
- The auction line nets out the auction house's 5% cut (`C.PRICES.AUCTION_CUT`) but not the deposit.
- In a linked or guild view the card shows no skill, bar or chance: whether
  `GetProfessionInfoByRecipeID` follows the viewed player there is unverified, so neither skill read
  is trusted.
- Nothing has been run in the client: every smoke check is pending ([smoke-tests.md](smoke-tests.md)).

## Documentation map

### Required (documentation-§3, Tier 1)

| Doc | Covers |
|---|---|
| `ARCHITECTURE.md` | This file — the hub: overview, module map summary, schema, bus, slash, events, taint, limitations, this map, deviations |
| `scope.md` | What TradeCraft answers, and what it deliberately leaves alone |
| `module-map.md` | Every non-vendored file, its responsibility and the TOC's load order |
| `schema.md` | The SavedVariables shape, every default and the migration path |
| `settings-panel.md` | The `Page \| Covers` table and the page → tab → row tree |
| `data-flow.md` | Lifecycle, events, the stand-down, test mode, what the surfaces draw |
| `common-tasks.md` | Recipes: add a setting, a slash verb, a message, an event, a locale string, a perf bucket, a probe fact |

### Conditional (documentation-§3, Tier 2)

| Doc | Status | Trigger |
|---|---|---|
| `slash-dispatch.md` | Present | Eight verbs or more in `NS.COMMANDS` (25 as measured on 2026-12-04) |
| `forever-quirks.md` | Present | Clients is `Forever` (forever-quirks-§1); holds the vendored Forever catalog |
| `debug.md` | Present | The diagnostics dump and the probe are debug surfaces beyond the default console (debug-logging-§14) |
| `profiles.md` | Present | The Profiles page ships in the options UI |
| `perf-analysis/README.md` | Present | The performance harness is wired (`core/PerfSetup.lua`) |
| `compat-layer.md` | Present | `core/Compat.lua` publishes three or more addon-specific shims (59 counted by the standard's grep, 2026-12-04, v0.2.0's M5) |
| `midnight-quirks.md` | Not applicable | Clients is `Forever`: the Retail catalog is carried only where Clients includes Retail |
| `message-bus.md` | Not applicable | Ten messages, not more than ten |
| `known-limitations.md` | Not applicable | Known Limitations is under 60 lines |
| `taint.md` | Not applicable | Taint Notes is under 60 lines |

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
| `validate-seeds.md` | The seed-validation contract `/dev-copilot:validate-seeds` runs: the generated mat-category seed (`defaults/MatCategories_Forever.lua`, flavor `forever-matcats`), its tools, rulings, bundles and gate |

Frozen and generated material is out of the map and named once per directory (documentation-§3):
`docs/audits/`, `docs/reviews/`, `docs/automated-tests/<run>/`, `docs/perf-analysis/<run>/`,
`docs/revendor/<date>-v<tag>/`, `docs/superpowers/`, `docs/investigations/` and
`docs/seed-research/<date>-<flavor>/`. `docs/automated-tests/<run>/`, `docs/superpowers/` and
`docs/seed-research/2026-12-04-forever-matcats/` exist today.

## Documented deviations

| Rule | What differs | Why | Decided | Re-check trigger |
|---|---|---|---|---|
| frame-layering-§1 (T4, the window tier) | The docked Recipe tree takes ProfessionsFrame's strata (`Compat.FrameStrata`, MEDIUM when unreadable); only the floating placement is `HIGH` (`LAYERS.STRATA.WINDOW`) (v0.2.0 plan D10) | Docked, the tree is part of the Professions window's layout: at HIGH it would cover the panels the client pushes beside ProfessionsFrame (the character pane) and other addons' side tabs. This keeps v0.1.0's docked layering | 2026-12-04, v0.2.0 plan | Smoke TREE-15 fails, or the standard adds a docked-companion tier |
| Taint (the plan's Global Constraints: no field is ever written onto a Blizzard frame) | Placing GameTooltip through LibKa0s-Tooltip-1.0 (`PlaceOr` / `PlaceBeside`, the item tooltip of the mats-bar slots and the tree rows; v0.1.0's `ShowLines` too) lets the library store its private `__ka0sTip` placement record on GameTooltip (`libs/LibKa0s/Tooltip.lua`, Tooltip API version 2) | The write is the vendored library's, not TradeCraft's, and its `Replace` reads it back; the library publishes no placer that keeps the record in a side table, and TradeCraft never edits `libs/`. GameTooltip is not protected, and the field is a plain table the client never reads | 2026-12-04, v0.2.0 M7 review | Every re-vendor of LibKa0s: a placer that keeps its record in a weak-keyed table retires the row (to be raised with LibKa0s by the owner) |
| library-stack-§7 (a documented-internal `__` member is not contract) | The Recipe tree's dock mark sets `btn.__tip`, `LibKa0s-Widgets-1.0`'s private field that `WidgetsHeader` reads on each hover, so its tooltip follows the placement (Undock / Dock beside the Professions window / Docks beside the Professions window when it opens) | v1.127.0 publishes no tooltip setter on a header mark (only `spec.tip` at build); rebuilding the mark on each state change would drop its art and crop | 2026-12-04, v0.2.0 M2 review | Every re-vendor of LibKa0s: a public `btn:SetTip` (or a tip function) replaces the write; a renamed field turns `recipe tree: the dock mark docks and undocks` red |

The plan lists Skin as a page of its own; skinning-§3 puts the skin on General as the Skin tab (key
`Appearance`) before Keybindings, and the scaffold follows the standard, so no row is needed for it.

**Surface classification (standalone-windows, frame-layering-§1).** Two M7 frames are not
standalone windows, so the standalone-window MUSTs (UISpecialFrames, SetToplevel, window tier,
persisted position) are not owed in full, and no deviation row is needed:

- The **tracker** (`modules/Tracker.lua`) is a T1 HUD element, like the mats bar: HUD strata, no
  Escape close, not toplevel, moved by its header and locked by the `tracker.locked` row, its drop
  point persisted per character (`char.trackerPoint`).
- The **shopping window** (`modules/ShoppingWindow.lua`) is a companion docked to MerchantFrame:
  placed by an anchor to the merchant's right edge (the screen's center with no merchant), so it is
  not movable and persists no position; it still takes the window tier, SetToplevel and Escape
  (UISpecialFrames). Since v0.2.0's M6 it is built on the shared chrome (`NS.TreeChrome`, as a
  companion: `HeaderButtons` with `companion = true`, so the close mark alone and no settings mark),
  titled `TradeCraft - Shopping List`, with the column header, striped rows, the action bar (Later
  and Buy) and the library Footer (the total, the version); its title bar takes `title.height`
  through the chrome, so the D7 copy (`C.SHOP_WINDOW.TITLE_H`) and its register row are gone. The Recipe tree is not a companion: since v0.2.0's M2 it is one primary window
  in both placements, movable (its docked title bar drags off to float), with a saved `tree.point`
  and the close, settings and lock marks. The Mats tree (`modules/MatsTree.lua`, v0.2.0's M4) is a
  primary window too: floating, movable, with a saved `tree.matsPoint` and the close, settings and
  lock marks (the lock shared with the Recipe tree through `tree.locked`).

If the owner reads either as a standalone window, these become Documented deviations rows.

**Window strata (frame-layering-§1, T4).** The Recipe tree window, the Mats tree and the shopping window are windows
opened on demand, so both are `HIGH` (`LAYERS.STRATA.WINDOW`; one window kind, one key), the owner's
ruling of 2026-12-04. The Recipe tree is HIGH while floating; docked, it takes ProfessionsFrame's
strata (`Compat.FrameStrata`, MEDIUM when unreadable), so it does not cover the panels pushed beside
the Professions window (v0.2.0 plan D10, a register row; smoke row TREE-15). The HUD pair (mats bar, tracker) stays `MEDIUM`, and the flyout `HIGH` (`HUD_POPUP`).

### Files over the 1500-line cap

Nothing is over the cap. The files in the 1000-1500 band, each with its disposition, are
`docs/automated-tests/RESULTS.md`'s *Files by `layout-§1` band* table, regenerated with every
automated-test record; this hub does not restate their line counts.
