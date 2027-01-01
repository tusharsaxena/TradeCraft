# Data flow — Ka0s TradeCraft

## Lifecycle

- **File load.** Every file runs in TOC order. The skin owner registers, the bus catalog and the
  latch exist, the binding button is made and `NS.BINDINGS` published, the schema rows are added and
  the settings pages registered. Nothing reads ForeverDB and nothing loads it.
- **OnInitialize** (`core/TradeCraft.lua`). The AceDB store, the migrations, the profile callbacks,
  the stored skin, the slash commands and the settings category.
- **OnEnable.** The launcher registers, the `disabled` hold follows the stored `enabled`, and while
  standing up the declared events register (`NS.RegisterRuntime`) and every `NS.STAND_UP` step runs.
  The mats bar applies its settings and the first-run skin picker opens if this profile has not
  closed it.

## Events

One dispatcher (`NS.FEATURE_EVENTS`): each module appends `{ event, method }` rows at file load.
Every event is registered onto `addon:OnFeatureEvent`, which counts it for `/tc probe`
(`NS.Probe.Seen`) and hands it to its one handler, or through `OnSharedFeatureEvent` (each handler
under pcall) to every handler of a shared event.

| Event | Handler | Module |
|---|---|---|
| `PLAYER_REGEN_DISABLED` | `OnEnterCombat` (ends test mode), then `OnMatsBarCombat` (records the combat-start edge, since `InCombatLockdown()` is still false here: events-frames-taint-§2, and re-reads the visibility ladder, `bar.show` "out of combat only" and the combat alpha), and `OnTrackerCombat` (the tracker goes down while `tracker.hideInCombat` is on) | `core/TradeCraft.lua`, `modules/MatsBar.lua`, `modules/Tracker.lua` |
| `PLAYER_REGEN_ENABLED` | `OnMatsBarCombat` (the visibility ladder), `OnTrackerCombat` (the tracker comes back), then `OnChoiceRegen` (the profession window chooser a combat start held back asks again, R9-TC4). No ForeverDB load runs here: LibKa0s-ForeverDB-1.0's scheduler hears combat's end itself and loads on a later frame (PL-R-TradeCraft SCHED) | `modules/MatsBar.lua`, `modules/Tracker.lua`, `modules/ProfessionChoice.lua` |
| `ITEM_DATA_LOAD_RESULT` | `OnTreeItemData` (on success a tree waiting on that item rebuilds once, on the next frame; a failed load marks the item, rebuilding nothing), then `OnMatsBarItemData` (on success the bar repaints once, on the next frame, when its painted slots wait on that item), then `OnShoppingItemData` and `OnTrackerItemData` (the same, for the shopping window's rows and the tracker's lines) | `modules/TreeView.lua`, `modules/MatsBar.lua`, `modules/ShoppingWindow.lua`, `modules/Tracker.lua` |
| `MERCHANT_SHOW` | `OnShoppingMerchantShow` (with `shop.autoOpen` on, matches the list against the merchant and opens the shopping window when anything matches, once a visit) | `modules/Shopping.lua` |
| `MERCHANT_UPDATE` | `OnShoppingMerchantUpdate` (one pass on the next frame: repaints the open shopping window with the merchant's new stock, else makes the visit's auto-open a late-cached slot allows) | `modules/Shopping.lua` |
| `MERCHANT_CLOSED` | `OnShoppingMerchantClosed` (the shopping window closes; the visit's auto-open mark clears) | `modules/Shopping.lua` |
| `ZONE_CHANGED_NEW_AREA` | `OnCardZoneChanged` (the recipe card's kept gathered zones drop, `NS.RecipeCard.ForgetZones`, and so does the profit memo, `NS.RecipeCard.ForgetProfits`: the nearest vendor moved), `OnTaughtZoneChanged` (who teaches a recipe is ranked by distance again, `NS.RecipeTaught.Forget`, and an open card that shows it is built again), then `OnTooltipZoneChanged` (the tooltip memo drops, so "Nearest" is read again) | `modules/RecipeCard.lua`, `modules/RecipeTaught.lua`, `modules/Tooltip.lua` |
| `GET_ITEM_INFO_RECEIVED` | `OnMatsBarSlotItemInfo` (the hovered mats-bar slot's item tooltip, showing "Loading item N", refills when that item arrives; nothing once the pointer left) | `modules/MatsBarSlot.lua` |
| `BAG_UPDATE_DELAYED` | `OnCountsBagUpdate` (arms the 0.2 s debounce) | `modules/Counts.lua` |
| `TRADE_SKILL_LIST_UPDATE` | `OnKnownRefresh` | `modules/Known.lua` |
| `TRADE_SKILL_DATA_SOURCE_CHANGED` | `OnKnownRefresh`, then `OnRecipeListSource` (retries a failed hook, shows or hides the chip, restarts the Have mats pass), then `OnBadgesSource` (retries a failed badge hook), then `OnCardSourceChanged` (the profit memo drops, so a newer Auctionator scan is read from the next paint) | `modules/Known.lua`, `modules/RecipeList.lua`, `modules/ReagentBadges.lua`, `modules/RecipeCard.lua` |

Not an event row: the Recipe tree's selection comes from one EventRegistry callback,
`ProfessionsRecipeListMixin.Event.OnRecipeSelected`, registered by `NS.RecipeTree` on every stand-up
and unregistered by the stand-down.

## The data core

- **Bags.** `BAG_UPDATE_DELAYED` arms one 0.2 s timer; later events in the window are absorbed. The
  timer bumps `NS.Counts:Generation()`, clears the count cache and sends `BAGS_CHANGED(generation)`,
  inside one `bags` perf bracket. `NS.Counts:Have(item)` reads `C_Item.GetItemCount(item, false)`
  once per item per generation (0 for a secret). The stand-down forgets the pending timer (every
  timer is canceled with it); the stand-up starts a new generation.
- **Known recipes.** `TRADE_SKILL_LIST_UPDATE` / `TRADE_SKILL_DATA_SOURCE_CHANGED` arm one 0.2 s
  timer; later events in the window are absorbed. The timer runs one pass inside a `known` perf
  bracket: if the list turned ready since the last pass, or the data source changed, it calls
  `NS.RecipeFacts:Invalidate()` first; then `NS.Known:Refresh()`: when the open profession's list is
  ready and it is this character's own (not linked, not guild), its learned set replaces
  `db.char.known[parentSkillLineID]`. A changed set bumps `Known:Version()` and sends
  `KNOWN_CHANGED(parent)`. The stand-down forgets the pending timer.
- **Recipe facts.** `NS.RecipeFacts:Get(recipe)` reads the live schematic's Basic slots while a
  profession is open (a yield below 1 clamped to 1), else LibKa0s-Recipes-1.0, and caches the answer
  until `KNOWN_CHANGED` or the Known pass above invalidates it; each invalidation bumps
  `RecipeFacts:Version()`.
- **Craftability.** `NS.Craft:Evaluate(recipe)` is memoized per (recipe, bag generation, known
  version, recipe-facts version): `now` from the bags, then the "+N" simulation through known makers,
  batched (N crafts as one multiplied pass, N found by bisection) and bounded (depth 4, 99 crafts, a
  recipe and an item guard against cycles, a step budget per simulation). The pips (M3), the tree (M5) and the tracker (M7) read it after `BAGS_CHANGED` or
  `KNOWN_CHANGED`. `Evaluate` skips the simulation once the bags make one craft (the pip needs no
  more), so the tracker and the tree's action bar ask `NS.Craft:Possible(recipe)` instead: every craft
  possible with sub-crafts, memoized under the same key.
- **Classification.** `NS.Classify` reads ForeverDB only while the base addon is loaded and never
  loads it itself. `Classify.Schedule` asks LibKa0s-ForeverDB-1.0's scheduler for the idle load at every
  stand-up (base idle, Full on use; `never` at the stand-down), and `Classify:RequestSources(full)`
  asks for the next safe frame where the player asked for sources: the Recipe tree, the reagent badges,
  the shopping list's add. A frame after each load it asked for, it sends `FDB_LOADED(ok, reason,
  which)`. `SourcesLoading()` is true between an ask and the load, and `NoSourcesNote()` reads
  "Loading sources…" then, "Source needs ForeverDB" otherwise. Until the base is loaded the badge falls back to the recipe table and the item's mat
  category, and `Sources` answers nil. A tooltip hover never loads it. `Primary` ranks crafted first,
  then gathered by a profession (a herb or mining node, skinning, or a Herb/Ore/Stone/Leather/Fish
  category), then an unlimited vendor, then a mob drop or container, then a limited-stock vendor only
  when it is the only source (spec decision 1, aa633ce).
- **Holdings** (`modules/Holdings.lua`, issues #1 and #3). What the bank and the other characters
  hold comes from one data addon, read through its public API under pcall: Ka0s Loot History
  (`NS.Compat.LootHistoryAPI`, while `IsAvailable()`), else Syndicator (`NS.Compat.SyndicatorAPI`,
  while `IsReady()`, asked for the connected realms), else none. `Elsewhere(itemID)` is this
  character's bank and every other character's bags, bank and mail (never equipped, auctions, a guild
  or the warband bank), 0, 0 while there is no source or `list.elsewhere` is off; cached per holdings
  generation. A Loot History holder whose `HolderInfo` raises or answers no table is skipped, and
  with Syndicator's current character unknown nothing counts elsewhere (either could be the current
  character's bags counted twice). The generation bumps once per 0.2 s window on the source's change
  callback (Loot History's `HoldingsChanged`, Syndicator's `BagCacheUpdate` and `MailCacheUpdate`,
  registered at the stand-up, or by the first read that finds a source ready only later), on a
  change of source, on `BAGS_CHANGED` and on the switch, and sends `HOLDINGS_CHANGED`. The
  stand-down forgets the pending timer and unregisters those callbacks (`Holdings:Unhook`); a change
  arriving while stood down arms nothing, and the next stand-up registers them again. `NS.Craft:Owned`
  runs the same simulation as `Possible` with its pool seeded from `Holdings:Owned` (bags + bank +
  alts). Readers: the recipe list's `×N` hint (one space past the name's text, capped at the label's width) and tooltip lines (`RL.Owned`), the Recipe tree's Have
  chip and the roll-up's `fetch` (taken off gather and buy first; the footer's `Fetch: N`), and the
  shopping list's left to buy (which the bank and alts only lower and hide: the bags alone remove an
  entry, below). The per-item cache keys on the source, the holdings generation and the bag
  generation, so no answer outlives a bag change. The pip, the tracker and the recipe card stay bags-only.
  The account read, `AccountItems()` (the account-wide mats bar, 2026-12-24), is the mats bar's alone:
  `itemID -> { bags, bank, mail, auctions, altBags, altBank, altMail, altAuctions }` (core/Constants.lua
  `C.LOCATIONS`), every item any character holds, auctions included and `list.elsewhere` ignored. Loot
  History's holders are walked whole (`Holders`, `HolderInfo`, `Holdings(h).items`; the warband and an
  unreadable holder skipped, the current holder giving only its bank, mail and auctions); Syndicator's
  characters only while it offers `GetAllCharacters` and `GetByCharacterFullName` and names the
  current character (a character hidden in Syndicator skipped). Either way the bags are this
  character's live bags (`NS.Compat.BagItems`), never a source's stored copy, so no bag mat counts
  twice. nil with no source, or one that cannot enumerate. Cached per source, holdings generation and
  bag generation, and shared (read, never written); the walk of the source itself is cached per source
  and holdings generation alone, so a bag change merges the new bags into it and only the holdings
  bump that follows walks the account again. Mail and auctions are as of each character's last
  mailbox or auction house visit.

## The recipe list (the plan's M3)

- **Attaching.** Every stand-up runs `NS.RecipeList:Attach()`, which hands its hook to
  `EventUtil.ContinueOnAddOnLoaded("Blizzard_Professions")` once (run at once if the window's addon
  has loaded). The hook registers one `ScrollUtil.AddInitializedFrameCallback` on
  `ProfessionsFrame.CraftingPage.RecipeList.ScrollBox`, builds the Have mats chip beside the list's
  Filter dropdown and hooks the list's `OnShow` (`HookScript`, non-writing). It never hooks
  `CraftRecipe`, `CraftingPage:Init` or `ShowUIPanel`. A hook that fails (the list not built yet)
  is tried again on the next stand-up and the next `TRADE_SKILL_DATA_SOURCE_CHANGED`.
- **Rows.** The ScrollBox calls the initializer for each row it lays out, as `(owner, frame,
  elementData)` on Retail's live ScrollUtil or `(frame, elementData)` on an older one; both are read.
  The stand-down unregisters it (`Compat.RemoveRowInitializer`, by owner) and the stand-up
  registers it again (slash-commands-§7); a registry that refuses keeps it, and it returns at once
  while stood down. When the window first loads after a disable, the hook attaches the frames and
  leaves the initializer to the stand-up (TC-40). The list's `OnShow` hook has no undo and stays, gated. A header (no
  `recipeInfo`), a linked or guild view, and every row while `list.pips` is off and the filter is
  off are left bare and unevaluated. A recipe the profession lists as not learned
  (`GetRecipeInfo().learned`) paints as "none": no pip, and dimmed under the filter, the same rule
  the chip's count uses. Otherwise `NS.Craft:Evaluate(recipeID)` (memoized) sets the pip: `×N`,
  `satisfied/total`, `+N`, or none; the row's decoration (our holder frame, pip and dim texture) is
  kept in a weak-keyed side table, never on the row.
- **The row's parts.** The profit (`list.profit`) and the name's difficulty color (`list.diffColors`)
  each need the pips too; the three are read once per repaint (`readParts`), never per row, and a name
  gets the client's own color back when its switch goes off.
- **Repaints.** `BAGS_CHANGED`, `KNOWN_CHANGED`, a `list.*` setting, a profile switch, the stand-up
  and the list's `OnShow` repaint the rows on screen (`ScrollBox:ForEachFrame`), one `rows`
  bracket. While the list is hidden only the chip is repainted; the rows wait for the `OnShow`.
- **The Have mats filter.** The chip toggles `NS.State.listFilter` (session only, off while stood
  down; turning it on is refused on a linked or guild view, where the chip is hidden). On, a row
  with no pip is dimmed (both `filterMode`s for now). The chip's count is a full pass over the open
  profession's learned recipes (`GetAllRecipeIDs` + `GetRecipeInfo().learned`), started 0.25 s after
  the filter turns on, the list shows, the data source changes, or the bags or learned recipes
  change, and only while the list is shown. It waits for `IsTradeSkillReady` (0.25 s at a time, at
  most 8 times, the chip reading plain "Have mats" meanwhile), then runs as AceTimer slices of at
  most 2 ms (`filter` brackets). A new trigger cancels the running pass rather than stacking a
  second, and each pass carries a generation, so a timer from an older pass returns at once.
- **The row's right-click menu (R9-TC1).** The row's clicks stay the game's (TC-37). Its right-click
  menu is the game's own, built by `MenuUtil.CreateContextMenu` and tagged
  `MENU_PROFESSIONS_RECIPE_LIST_FAVORITE` (`RL.MENU_TAG`; WoW Forever 1.60.1's
  `Blizzard_ProfessionsRecipeList.lua:65`). `Attach` registers `RL.OnRowMenu` on that tag once
  (`RL.HookMenu`, through `Compat.ModifyMenu`; no undo, so gated). After the game's Set Favorite it
  adds a divider, **Add to shopping list** (`SHOP_ADD(recipeID, 1)`) and **Add to tracker**
  (`TRACK_ADD(recipeID, 1)`), the recipe read from the row (`recipeOf`). A recipe not learned gets
  both disabled (the game opens this menu only on a learned recipe in local crafting mode, so that
  is a guard); a header, a linked or guild view and a stood-down addon get nothing, and a pick after
  the stand-down sends nothing. `/tc probe`'s `Recipe row menu` line counts the menus seen
  (forever-probes P15).
- **Beside EllesmereUI's profession restyle (R9-TC3, R9-TC4).** Two Compat reads:
  `EllesmereProfessionsAvailable()` (live: EllesmereUIBlizzardSkin loaded, not `EUI_CLIENT_BLOCKED`,
  `EllesmereUIDB.reskinProfessions` not false, neither `EllesmereUI.PadGamepadUI()` nor
  `BlizzWindowSkinsKilled()`) and `EllesmereProfessions()` (available and `professionTabs` not false,
  read once at login by `CaptureEllesmere`, before the choice is written back, so a write waits for
  the reload as EllesmereUI's own read does). `RL:Repaint` takes `NS.ProfessionChoice.RowMode()`:
  `tradecraft` (the restyle not drawing: TradeCraft's rows), `aside` (drawing and the profile
  unanswered or TradeCraft's: no profit, the pip `RIGHT` on our holder at
  `-C.RECIPE_LIST.EUI_PIP_RIGHT` (51), re-anchored only on a change) or `bare` (the profile chose
  EllesmereUI: no pip, profit, hint or name color; `d.pip.eval` kept for the tooltip's title, the
  holder kept for the dim and the tooltip).
- **The choice (R9-TC4).** `profession.owner`: the list's `OnShow` (and a hook while it shows) calls
  `ProfessionChoice.MaybeAsk()`, which shows `NS.ProfessionChooser` when standing up, available, the
  profile at `ask` and not closed this session; in combat it sets a pending flag that
  `OnChoiceRegen` (`PLAYER_REGEN_ENABLED`) clears by asking again. The chooser takes the skin picker
  down unanswered (`NS.HideSkinPicker`) and `MaybeShowSkinPicker` refuses while it is up
  (`ProfessionChoice.Holding`); its close offers the picker again. A card's button writes the pick
  through `NS.SetByPath`, whose row `onChange` is `ProfessionChoice.Apply(v)`: `tradecraft` writes
  `EllesmereUIDB.professionTabs = false`, `ellesmere` clears it, each only when it changes and only
  while available, then `StaticPopup_Show("TRADECRAFT_PROFESSION_RELOAD")` (Reload calls
  `ReloadUI`; Later keeps the session), then `RL:Repaint()`. `OnEnable` runs
  `ProfessionChoice.Login()` (capture, then `WriteBack()`), the profile reload runs `ProfileChanged()`
  (chooser down quietly, the session's × forgotten, `WriteBack()`), and turning TradeCraft on runs
  `WriteBack()`: the apply, and nothing while stood down, so a disabled TradeCraft never touches
  EllesmereUI's option. `/tc probe` reads the profile's choice,
  the row mode, availability and Profession Tabs (forever-probes P16).

## The reagent badges (the plan's M4)

- **Attaching.** Every stand-up runs `NS.ReagentBadges:Attach()`, which hands its hook to
  `EventUtil.ContinueOnAddOnLoaded("Blizzard_Professions")` once. The hook post-hooks
  `ProfessionsFrame.CraftingPage.SchematicForm`'s `Init` (`hooksecurefunc`), registers for its
  `AllocationsModified` callback under `NS.ReagentBadges` as owner, and builds the two buttons. A
  hook that fails is tried again on the next stand-up and the next `TRADE_SKILL_DATA_SOURCE_CHANGED`.
- **Refresh.** `Init` (called `(form, recipeInfo)`) runs `Refresh(recipeID)`, one `badges`
  bracket. `AllocationsModified` (called `(owner, ...)` or `(...)`; either is read, and the recipe
  comes from the form) only re-anchors the buttons while the form's recipe is the one painted; a
  changed recipe is repainted once on the next frame, however many callbacks arrived. Both hook
  bodies run under pcall (an error goes to the `[Badges]` debug line). The stand-down unregisters the
  `AllocationsModified` callback (`Compat.OffAllocationsModified`, by owner) and the stand-up
  registers it again (slash-commands-§7), and a form found while stood down waits for that stand-up
  too (TC-40); the `Init` post-hook has no undo, so it stays and returns
  at once while stood down. The refresh hides every badge, walks the
  slot pool (`EnumerateActive`, pcall-guarded, as is each slot's `GetReagentSlotSchematic`), and on
  each Basic slot sets the badge from `NS.Classify:Primary(item)`: `Gathered · <sub>` (then
  `· <coins>`, the auction value, when `NS.Prices.Auction` has one; nothing in its place when not),
  `Vendor · <coins>` (the best vendor's price) or `Crafted`; an unknown item gets none. Money is
  drawn by `NS.Format.Coins` (TC-5), and the badge is sized after `SetText`, so the coin icons count. The badges
  sit in a weak-keyed side table, never on the slot. The buttons are re-anchored under Auctionator's
  frame (while it shows), the optional reagents (while they show) or the Reagents block, and once
  more on the next frame, since Auctionator builds its frame in its own `Init` hook.
- **ForeverDB.** The first refresh with a recipe (the player selected it, with the window open)
  calls `NS.Classify:RequestSources()`; the scheduler loads the base on a later safe frame (after
  combat, in combat). Until then the badges fall back to the recipe table and the category, and the
  detail line reads "Loading sources…". `NS.MSG.FDB_LOADED` (the base, or ForeverDB_Full asked by the
  Recipe tree) repaints the recipe on screen, so prices and kinds follow the wider data, and a skin
  switch recolors every badge (`NS.SkinPaint`).
- **Off.** `list.badges` off (the 2026-12-30 settings review, D-5) draws no badge and asks for no ForeverDB
  load; the two buttons still follow the recipe. A write repaints at once (`RB.ApplySettings`).
- **Detail line.** Hovering a badge shows its best source through LibKa0s-Tooltip-1.0: the vendor on
  the player's map nearest the player (`C_Map.GetPlayerMapPosition` against the vendor's spots), else the cheapest (name and zone, from `Spots` and `C_Map`); the top drop with
  its chance; the gathering node; the skinned creature; the container; or the recipe that makes it.
  It reads `Classify:Sources`, which never loads anything (`NS.ForeverDB.Readable`), so a hover never
  loads ForeverDB. Its drop, node and container rows are the library's `DescribeSources` (LibKa0s#144):
  test-named sources left out, objects that share a name one row with every id in `ids`; a chance is
  worded by `ChanceText` (`NS.Format.Percent`). With
  no sources it says "Source needs ForeverDB".
- **Buttons.** "Recipe tree ›" sends `TREE_TOGGLE(recipeID)` and "Add to shopping list" `SHOP_ADD(recipeID, 1)`;
  the Recipe tree (M5) and the shopping list (M7) receive them.

## The Recipe tree (the plan's M5)

- **Model.** `NS.TreeModel:Build({ recipeID = } | { itemID = }, qty)`: a recipe root asks for `qty`
  crafts and lists its reagents times `qty`; a crafted reagent expands through its first known maker
  (else its first maker, noted "not learned") in ceil(short / madeMin) batches (a held one in
  ceil(need / madeMin), collapsed by default). Reagents sit at depth 0 and expand below
  `tree.depth` (at most 4; `TM:Build`'s `opts.maxDepth` overrides it, as the shopping list does); an item or recipe already on the path is listed but not expanded
  (`cycle`). Bag stock is handed out once per build from one pool (as `NS.Craft` does): each node's
  `have` is min(need, what is left), depth first, so a reagent under two parents is not counted
  twice, and a held node's display-only children read a scratch copy. An uncached item reads
  "Loading item <id>" with a question-mark icon, its data is requested once a session and the
  root's `pending` set names it; a failed load reads "Unknown item <id>" and is not asked again. A node that is not crafted, with ForeverDB not
  loaded, reads "Source needs ForeverDB". `Rollup(node)` walks what is still short: an expanded node
  whose maker is learned passes to its children (an unlearned maker's node is a leaf, as on the
  shopping list), a vendor leaf adds to `buy` (cost at the best vendor's price), every other
  leaf to `gather`; `craftNow` is `NS.Craft:Evaluate`'s now and `afterSub` is what sub-crafts add on
  top, `NS.Craft:Possible` minus now.
- **View.** One `NS.TreeView` per host, framed by the host's chrome (`NS.TreeChrome`, v0.2.0's M3).
  The rows (`NS.TreeRows`) are a pooled frame list reused by index (as many as fit, at least 14; the
  mouse wheel scrolls); each holds a toggle button and a select button as siblings, and one cell per
  fixed column under the chrome's header band (Reagent / Source / Have: the kind word in its badge
  token, then have/need; round 4 took the go column away), with no sub-text under the name.
  In the Recipe tree the root and every crafted reagent with children draw as header bands
  (`NS.TreeRows.IsBand`, `PaintBand`: a `tc.headerBg` fill following `list.header.bg`, inset by the
  depth, the name in `heading` on its own GameFontNormal string, the count at the right, no Source
  cell, no stripe or hover, the selection's wash and edge when selected); a plain click on a
  nested band folds or unfolds it (`View:Toggle(key, true)`) and selects it, and on the root band
  only selects it (`View:Select`: the way back to the recipe card; its chevron folds it, and so does a
  double-click, round 4; on a nested band the double-click adds nothing, its first click folded it).
  The plain
  rows' stripe is the skin's list row (`S.ListRow`); round 4 draws the hover (`tc.rowHover`, a neutral
  light) and the selection (`tc.rowSel`, gold, with a `C.TREE.SEL_EDGE` px `tc.rowSelEdge` edge at its
  left, inset with a band) itself, so the two read apart (`NS.TreeRows.WashState`), and each row's
  tooltip opens beside the window (docked, beside the window and
  ProfessionsFrame together). A recipe row's (`Tip.ShowLines` with the skin owner `TradeCraft`) names
  the node with its note, source (in its badge color) and count; a reagent or mat row's is the game's
  item tooltip (owner ruling 8, `NS.Tooltip.ShowItem`, see *Item tooltip*) with no TradeCraft block,
  then one need line (`Need N · Have N`; the mat view's root: `Held: N`) and one hint line kept to one
  line (none in a view that is not live: test mode, a static view); the row's note is on its card and
  its Source in its column. A repaint under a
  still pointer (wheel, rebuild) re-shows it for the node now under the pointer. A row's name is cut to what the tree pane leaves before
  the cells (`NS.TreeRows.FitName`, the pane width from `View:Layout`: the Recipe
  tree's pane is `C.RECIPE_TREE.TREE_W`, 330 px, in both placements). Selecting lists the node's sources on the right: makers, vendors
  (`Classify:RankVendors`), drops, nodes, skinning and containers by chance, a rate prefixed "~"
  while ForeverDB_Full is not loaded; same-named nodes are one row (LibKa0s#144). In the Recipe tree the right pane is the card instead (see *The
  recipe card* below), whose reagent card lists the sources in its Sources tab (round 3 R3). The roll-up goes to the chrome's Footer (`onStatus`: its left line, the version on its
  right). The chrome's action bar holds "Add to tracker ×N" (`TRACK_ADD(recipeID, crafts)`) and "Add to
  shopping list" (`SHOP_ADD(recipeID, crafts)`); round 4 took the qty stepper off it, and `View:SetQty`
  (1..99, 1 at every open) still scales the tree: a recipe root sends that count; an item root
  (whose count is in items) sends its maker at
  ceil(qty / madeMin) crafts, and neither button acts while that maker is not learned. A source
  line's click calls `NS.Waypoint:To(source)` (the plan's M7, see *The extras*); the source pane
  scrolls by the mouse wheel. A rebuild is one `tree` bracket and works out the roll-up once; a
  paint (scroll, toggle, select) reuses it and the selected node's source lines.
  `BAGS_CHANGED`, `KNOWN_CHANGED` and `FDB_LOADED` rebuild every open view; a successful
  `ITEM_DATA_LOAD_RESULT` for an item a view waits on rebuilds it on the next frame, and one the
  card waits on (`TV.WaitForItems`) repaints only its pane on the next frame.
- **The recipe card** (v0.2.0's M5, laid out as ItemTree's tooltip by the window redo's R2). The
  Recipe tree hands its view `detail = NS.TreeCard.Paint`, which follows the selected row (the root
  when none). The recipe row (the root) draws `NS.RecipeCard.Recipe(recipeID)` as a title (the name,
  gold, a size up) and the craft counts muted (after "Not learned" for a recipe not learned), then
  sections, each a gold head (`heading`)
  `C.CARD.SECTION_GAP` px under the line above. **Taught by** (TradeCraft#8), only while
  `NS.RecipeTaught.Get(recipeID)` answers, so never for a recipe in `NS.Known`: one row over
  `NS.ForeverDB.RecipeTaught`'s trainers (the other faction's left out, `Compat.PlayerFaction`) or, with
  none the player can use and an item that teaches it, that item's sources (`Classify:Sources`, vendors
  before the rest, the other faction's left out, a vendor's own drop row dropped), nearest first through
  `NS.Waypoint:Rank`; with none, the quests that reward it (`NS.ForeverDB.RewardFrom`). A trainer row reads the name, then its zone and
  "+N more"; a pattern row the item's name, then the source, its zone and "+N more"; with no row "none
  recorded", or `Classify:NoSourcesNote()` before ForeverDB is readable (nothing here loads it). Its
  tooltip lists the profession and skill, `C.TAUGHT.TIP_ROWS` (8) names, "and N more" and any item that teaches it
  beside a trainer; a click sets a waypoint (`NS.Waypoint:To`) to the source named, when it has a position. The
  answer is kept per recipe until `KNOWN_CHANGED`, `FDB_LOADED`, `ZONE_CHANGED_NEW_AREA` or the
  stand-down, so a repaint ranks nothing; a zone change also builds an open card with the section again
  (`NS.TreeView.QueueTaught`); a teaching item whose name is uncached is waited on as the
  made item is. **Skill**, with the thresholds
  (`Compat.RecipeSkillThresholds`: the client's recipe-info fields named in
  `C.SKILL_THRESHOLD_FIELDS`, else LibKa0s-Recipes-1.0's `min` / `yellow` / `gray`, green the
  midpoint) and the player's skill in the recipe's own profession (`Compat.ProfessionSkill`): "Skill
  range starts at N" and the bar (`NS.RecipeCard.SkillBar` drawn by `NS.TreeCardBar`: four segments in
  the `tc.diff*` tokens sized by orange..yellow..green..gray and a gray tail, a marker at the skill,
  the four thresholds and "You: N" under it). LibKa0s-Recipes' `min` is the recipe's
  MinSkillLineRank, 1 for nearly every recipe, so the orange band is drawn no wider than
  yellow..gray: the scale starts at max(orange, yellow - (gray - yellow)), and when that cuts orange
  short the band is open (the first number reads `<N` and the range line is left out). Thresholds out
  of order draw no Skill section. A threshold number that would overlap one already placed hides
  (the gray one and the first are placed first). **Skill-up chance** (`SkillUpChance`: 1 at or below
  yellow, 0 at gray, else (gray - skill) / (gray - yellow), hidden while the skill is below orange),
  its value at the right in the token of the band the skill sits in (`BandOf`). (Round 5c took the
  Use section off.) **Gathered**: each gathered reagent's name, and at the right
  `NS.RecipeCard.Gathered`: its best ForeverDB node, skin or drop (only while ForeverDB is loaded),
  as the node's kind and skill (`NS.Recipes.GatherNode`, asked with the object's id: ForeverDB's figure,
  else the curated list's, else none) or the creature, and the zone of its nearest
  spot on the player's continent (`NS.Waypoint:Pick`; none for its `far` answer), small and muted,
  never the item's own name. The zone is kept per gathering row until `ZONE_CHANGED_NEW_AREA` or
  `FDB_LOADED` (`RecipeCard.ForgetZones`), so a rebuild scans no spots. **Cost**: each reagent as "name ×n" (the name alone for
  one) with its price source (vendor, or `AH`: Auctionator's scan, R8-TC1) as a small muted note and its price at the right in coins (`NS.TreeCard.Coins`, which is
  `NS.Format.Coins`: `Compat.CoinText`, else `NS.Format.Money`), priced by `NS.Prices.Unit` (the best vendor's price from
  ForeverDB through `Classify:BestVendor`, else Auctionator's `GetAuctionPriceByItemID` under the
  caller id `TradeCraft`); then Total (marked partial while a reagent is unpriced). **Profit / Loss**:
  Vendor sell price (`Compat.ItemSellPrice` x madeMin) and Auction price (net of the house's
  `C.PRICES.AUCTION_CUT`), each sale's profit per craft on a row of its own under it (Vendor profit,
  Auction profit; a loss in `sem.danger`, no row while the total is partial); "No auction data"
  without Auctionator or a scan. Any other row draws
  the reagent card: the icon header (`NS.RecipeCard.Reagent(node)`: the name, then (R8-TC2) the
  source with its price from `NS.Prices.SourceText`, whole in its kind's badge token (a crafted or
  unknown reagent's row note), then `held N · needed N` with the numbers in the Have column's
  colors; the header rises by the view's `paneRise`, `NS.TreeCard.HeadInset`), then (round 3 R3) two tabs over one list,
  `NS.TreeCardList` painting `NS.ReagentCard`'s models, built with the header once per rebuild
  and selection (Used in's counts alone, `NS.ReagentCard.UsedInCount`, until its tab paints):
  **Sources** (`NS.ReagentCard.Sources(node)`: `Classify:Sources` folded into Drops by
  chance, Vendors in `RankVendors` order with their price and zone, Gathering nodes (one row a name,
  its zone the nearest of all its ids' spots, kept under `kind:id,id`), Crafted (the
  makers) and Other, only the kinds present; "Source needs ForeverDB" before it loads, "No source
  recorded" with none) and **Used in** (`NS.ReagentCard.UsedIn(itemID)`: `NS.TreeModel:Build({ itemID,
  usedIn = true })`'s children in their order, with `NS.Craft:Possible` for a known one, built
  when the Used in tab first paints for that build). Only the
  rows painted look up a zone (`NS.RecipeCard.ZoneOf`, the kept-zone cache). The tab
  (`view.cardTab`), the band folds (`view.cardFolds`) and the list scroll (`view.cardScroll`) are
  the view's: `View:Select` of another row clears them (Sources is the default), a rebuild and a fold
  keep them, and `NS.TreeCard.SetTab` moves the tab. A source row's click sets a waypoint
  (`NS.Waypoint:To`) where `Pick` answers a spot; a Used in row's click pins that recipe
  (`NS.RecipeTree.PinRecipe`); Shift-click links (`NS.TreeNav.LinkItem`). The recipe card's lines paint through the
  view's pooled line list (`TV.PaintLines`: per line a text role, a size, a gap and a height, a
  right-aligned value and a note) and are built once per rebuild and selection, and again on a skin
  switch (the pane is under `NS.SkinPaint`; a loss carries its color as an escape, the bar repaints
  under its own `NS.SkinPaint`). A made
  item whose sell price is uncached is requested once a session (`NS.TreeModel:Request`) and waited
  on (a Select of another row or a rebuild drops the wait), and its `ITEM_DATA_LOAD_RESULT` queues one
  repaint for the next frame (`TV.QueueDetail`), so a callback the client runs at once cannot re-enter
  the painter. The card has had no Use section since round 5c, so no spell data is waited on. The player's skill is nil in a linked or
  guild view and for a skill of 0, and a LibKa0s-Recipes record with yellow or gray at 0 has no
  thresholds.
  Nothing is stored and nothing loads ForeverDB; the paint runs inside the `tree` bracket. Test mode's
  card is `NS.TestMode.CardSample()`.
- **First open.** A view with a root asks `NS.Classify:RequestSources()` (`TV.EnsureSources`) and,
  once the base is in while `tree.fullDB` is "tree", `RequestSources(true)` for ForeverDB_Full. The
  scheduler loads each on a later frame of its own, never the open's and never in combat, and each
  `FDB_LOADED` redraws the open views. Until then a reagent with no source reads "Loading sources…".
  Every rebuild of a view on screen asks again (a no-op once loaded or asked). A view with no root
  asks nothing.
- **One window, two placements** (v0.2.0's M2). `NS.RecipeTree` is one window, always a child of
  UIParent. Once Blizzard_Professions loads it builds a 1x1 follower frame parented to
  ProfessionsFrame. `Placement()` is "docked" while `tree.dock` is on and the follower is visible,
  else "floating". Docked, the window is anchored to ProfessionsFrame's right edge past the widest of
  its shown children there (other addons' side tabs, read on every host show, now and on the next
  frame), `W` (820 px since round 3 R2) wide, at the host's strata and not clamped to the screen (so
  it never slides over the host); floating, it sits at `tree.point`, `W` x `FLOAT_H`, HIGH, clamped.
  One width in both placements (the window redo's decision 1, `RT.Width()`).
- **The fold** (round 3 R2). The fold mark calls `RT.Fold()`, which writes `char.treeFolded` through
  `NS.SetByPath` (the schema's `char` branch: AceDB's per-character store); the row's onChange
  (`RT.ApplyFold`, so the page's Defaults and `/tc set` alike) re-places the window:
  `FOLD_W` (342 px) in both placements, the view's right pane off (`View:SetDetailShown(false)`: the
  rows take the width, a selection still moves but paints no card) and the title fitted between the
  left edge and the leftmost mark (`Chrome:SetTitleFit`). A floating window is re-anchored TOPLEFT
  where it stands first (its `tree.point`), so its left edge stays; docked, the left edge is anchored
  to the host either way. The panes are laid out in the body's width (`Chrome:BodyWidth`: the folded
  pane is 328 px with PAD each side); unfolded, the column header spans the tree pane alone
  (`Chrome:SetHeaderSpan`) and the right pane and its hairline rise beside it to the top
  of the body. Test mode's sample window is laid out unfolded and its fold mark writes nothing.
  Every `place()` reads the fold, so a `/reload` keeps it, and a profile
  switch, copy or reset (which re-place through `ApplySettings`) never touches the char store.
- **Following the host.** The follower's OnShow brings the docked window up while `tree.open` holds
  and the player has not left it closed (`char.treeOpen`, round 5d: a close is remembered across
  visits and reloads; Escape closing both windows in one frame is the host's close) (or re-places a tree the binding opened floating with
  `tree.dock` on) and repaints it; its OnHide hides a docked window quietly and ends the visit. A
  floating window ignores the host, but both edges repaint the dock mark's tooltip. `ApplySettings`
  (a setting, a profile switch, the stand-up) shows a docked tree the host wants and never takes an
  open one down.
- **Opening with the host** (round 5). `tree.open` is a preference only the settings page and `/tc
  set` write. The window's own OnHide while the Professions window shows (the close mark, Escape,
  `/tc hide`, the button, the side button) marks the visit closed (`closedVisit`) and writes
  `char.treeOpen` false (round 5d), so the tree stays closed on later visits too, until a show the
  player asks for undoes both. The follower's OnHide ends the visit and takes back a close made in
  the same frame, so Escape, in either order, leaves the tree coming back. A hide an ancestor caused (UIParent hidden by Alt+Z or a cinematic,
  the window's own shown flag still set) marks nothing, nor do the follower's and the stand-down's
  hides and test mode's own show and hide. A refused open (stood down) moves neither the root nor
  the pin.
- **The selection.** The EventRegistry callback sends `RECIPE_SELECTED(recipeID)` (either callback
  shape), which the tree follows in both placements unless pinned by `ShowItem` or `PinRecipe` (a mat view's pin gives way; the same recipe
  again rebuilds in place, keeping its folds). `TREE_TOGGLE(recipeID)` (the `Recipe tree ›` button)
  hides the tree when it is shown, following and on that recipe; otherwise it shows that recipe and
  follows again.
- **The side button** (`NS.TreeReopen`, a slim reopen tab until round 4). The tree window's OnShow /
  OnHide, the follower's OnShow / OnHide (again on the next frame, the edge re-read),
  `RT.ApplySettings` and the stand-down call `NS.TreeReopen.Update` (or `Hide`): the button shows
  exactly while the addon stands up and the follower is visible, checked while the tree shows
  (round 5). It is a ProfessionsFrame child made from `LargeSideTabButtonTemplate`
  (`Ability_Repair` through `SetFillToInterior`; round 4's Ka0s look without the template). Each Update
  reads its slot (`TR.Slot`): `Compat.EdgeColumn` lists the shown frames, the window's children or
  UIParent's, at most `SIDE_MAX` px each way, that start on the window's right edge and hang within
  its height (the side-tab column: ForeverCore's, SkillUp's, ...; 2026-12-13, so a frame high on the
  screen in line with the edge is not read as a tab), and the button takes the column's size and spacing in the
  first gap that holds it, else under the last tab while the window's height allows; with no column
  or no room it stands at `RT.DockX(button)` (past the other tabs; the docked tree then stands past
  it), level with the docked title bar. One AceTimer rechecks the
  slot `SIDE_RECHECK` s after a show (another addon's tab may come up later); nothing else polls. Its click toggles the tree: shown, `RT.Hide()`; else `RT.ShowRecipe(NS.ReagentBadges.Current())`
  (else `RT.Show()`), a show the player asked for, docked while `tree.dock`.
- **The title bar.** Dragging the docked title bar floats the window where it was (`RT.Float`:
  `tree.point` takes its screen spot, `tree.dock = false` through the seam) and moves it; the drag
  stop saves `tree.point` and clears the client's user-placed flag (`SetUserPlaced(false)`), so
  `tree.point` is the only saved position. The dock mark undocks the same way, or docks (`tree.dock = true`; with
  the Professions window closed the window stays where it floats and docks on the host's next show).
  The lock mark writes `tree.locked`; while locked neither drag happens and the frame is not movable.
- **Window.** `NS.RecipeTree.ShowRecipe(id)` and `ShowItem(id or link)` (`/tc tree [item id or
  link]`, a word naming no item prints the usage line, no argument shows the window as it was;
  Alt+click); with
  no root it shows its one line, and test mode shows `NS.TestMode.TreeRoot()` with
  `NS.TestMode.TreeStatus()` on its Footer. The Alt+click is a
  `hooksecurefunc` post-hook on `HandleModifiedItemClick`, made once on the first stand-up: Alt alone
  with `tree.altClick` on opens the window; any Shift or Ctrl never does, nor a click with no item
  location while the merchant window is open (the merchant's Alt+click buys a stack). A Used in row's
  click (`PinRecipe(id)`) pins the window like `ShowItem`.
- **The mat view** (round 3 R3): `RT.ShowUsedIn(item)` (ShowItem's argument and refusal rules) sets
  the root `{ itemID, mat = true }`, pinned; `NS.TreeModel:Build` answers one root band keyed `m<id>`
  with no children (its users counted for the Footer's "Used in N recipes · K known"), and the view
  selects it with the card on Used in. A row's Ctrl-click (`NS.TreeNav.ShowUsedIn`) selects a reagent
  on its Used in tab, and the recipe root's opens the mat view of its made item; a recipe clicked in the
  Used in list opens its full tree (`PinRecipe`). Since round 3 R4 a mats-bar slot's click opens the
  mat view too (`NS.MatsBar.ClickItem`: floating, or docked while the Professions window is open;
  refused with one line while stood down), the job of v0.2.0's retired used-in window. Both ask for the card, so a folded window unfolds
  first (`RT.Fold(false)`, writing `char.treeFolded` through the seam); a plain row selection never
  unfolds. The mat view's pin holds only until the next recipe picked in the Professions list:
  `RECIPE_SELECTED` takes the tree back from a mat view and it follows again (R4 review), so a slot
  click never keeps the docked tree off the list. In test mode `RT.ShowUsedIn` only shows the
  sample and moves no root, pin or item.

## A row's moves (v0.2.0's M4; round 3 R4 retired the used-in window)

- **Where it's used.** `NS.TreeNav.UsedInTarget(node)` is the node's item (a reagent, the recipe
  root's made item, the mat view's root), nil for an enchant root. `NS.TreeNav.ShowUsedIn(view, node)`
  selects a reagent with its card on Used in (the already-selected one switches to it), or opens the
  mat view of the recipe root's made item (`RT.ShowUsedIn`, pinned); a folded window unfolds first.
  Ctrl-click and the menu's first row both call it (the row's ↗ did too, until round 4). v0.2.0's separate used-in window, its
  `tree.matsPoint` drop point (dropped by the store's 2 -> 3 step), its history (back and forward) and
  its swap mark are gone; the Recipe tree has no back and forward marks (pending the owner).
- **The row.** Round 4 took round 3's ↗ mark and its 22 px go column away (the owner: "remove these
  icons from the tree view"). A Ctrl-click on the row shows where the item is used
  (`NS.TreeNav.ShowUsedIn`). Shift-click links the item (`NS.TreeNav.LinkItem`, the
  mats bar's too). A right-click opens LibKa0s-Widgets' shared `ContextMenu` at the pointer: Show
  where it's used (disabled with "This row has no item" on an enchant root), Show in Professions (a
  learned recipe, the API present, out of combat, no linked or guild profession open,
  `C.NAV.SHOW_IN_PROFESSIONS`; `C_TradeSkillUI.OpenRecipe` only, refused in combat with one line),
  link to chat, then on a recipe row (the root, a recipe or an item with a maker) Add to shopping list
  and Add to tracker, live where the action bar acts. The shared menu outlives the window, so the window's hide and
  the stand-down close it (`NS.TreeNav.CloseMenu`), and a pick after the stand-down does nothing.
  Without the library the menu stub answers nil and a right-click does nothing.
- **Test mode** (any static sample) acts on nothing through these moves (`NS.TreeNav.Live`): no
  menu, no Ctrl-click or Shift-click.

## The extras (the plan's M7)

- **Waypoints.** `NS.Waypoint:Pick(source)` reads `NS.ForeverDB.Spots` for each of the source's `ids`, or its one `id` (a creature, a vendor or a
  skinnable creature as `"npc"`, a node as `"object"`; a container stands nowhere) only while
  ForeverDB is already loaded, places every spot in the world (LibKa0s-WaypointArrow-1.0's
  `MapWorldPos`, `NS.Compat.MapWorldPos` in the stub; one probe per map, a map on another instance
  skipped whole) and takes the nearest on the player's instance (`PlayerWorldPos`); with none there, the first spot
  of the lowest map, flagged `far`. `To(source)` hands it to the provider `W.Provider()` resolves
  (LibKa0s#141, the library's shared list, WaypointArrowProvider 1: `P.Resolve` over the
  `waypoint.provider` row (Automatic, TomTom, TradeCraft's arrow or Chat only), whether TomTom is loaded
  (`P.TomTomLoaded`), and whether the arrow is): TomTom's `AddWaypoint` through
  `P.AddTomTomWaypoint` (x and y 0..1, our arrow cleared; a refusal falls back to the arrow),
  LibKa0s-WaypointArrow-1.0's arrow (built on the first target; the far notice on another
  continent), or, Chat only, one chat line. Every waypoint set writes one line through `P.SetLine`,
  "Waypoint set: <title> (<zone>, x, y), shown by <provider>." (the library's wording, shared with
  Search Master); no spot says why in one line. Without the provider surface (a library older than
  v1.138.0) every waypoint is a chat line. `ApplySettings`, from the row's
  onChange and every profile reload, clears an arrow already up when the provider is not the arrow. The stand-down suspends the
  arrow, the stand-up resumes it.
- **Item tooltip.** One Item post call (LibKa0s-TooltipBlock-1.0's `HookType` through
  TooltipDataProcessor, else a GameTooltip `OnTooltipSetItem` HookScript), attached on the first
  stand-up and never again. Per fill, gated by the stand-down and `tooltip.enabled`, skipping a
  forbidden tooltip, a comparison tooltip and a secret item id, once per fill (the block's mark):
  `NS.Tooltip.Lines(itemID)` for a mat or a reagent of any recipe, at most two lines since the window
  redo's R3 (no brand line, no "Hold Shift" line, no recipe names, no held line): line 1 the source
  badge and the best spot in the kind's color ("Vendor · 60c · 2 sellers · Nearest: X, Zone", a
  gathered item as the recipe card's `NS.RecipeCard.Gathered` places it, "Crafted · Made by X"), read
  through `NS.Classify` only while ForeverDB is loaded, else "Sources: open the Recipe tree"; line 2
  "Used in N of your recipes" (the known ones; no line for none). Each line has its own switch
  (`tooltip.source`, `tooltip.usedIn`, both on by default; with both off there is no block). With Shift
  (`tooltip.shiftDetail`, which needs the source line) the badge, then every source under it. In combat only Crafted (the recipe table) and used-in, and
  those only once the recipe index is built (warmed out of combat on the stand-up's next frame); an
  item with nothing to say gets no block. The lines are memoized per item, Shift, combat,
  ForeverDB-loaded, test mode and the Shift-detail and two line settings (the client refills a hovered tooltip about five times a
  second); the memo drops on `KNOWN_CHANGED`, `FDB_LOADED`, `ZONE_CHANGED_NEW_AREA` and the
  stand-down. One build ranks the vendors once. Each fill is one `tooltip` perf bracket (the block's
  Guard).
  Our own surfaces show the game's item tooltip WITHOUT the block (v0.2.0's M7, owner ruling 8; the
  window redo's spec 6): a mats-bar slot and a reagent or mat row call
  `NS.Tooltip.ShowItem(el, itemID, extras, group)`, which owns GameTooltip for the element
  (LibKa0s-Tooltip-1.0 `Own`), fills it with `SetItemByID` (other addons add their lines; the post
  call above writes nothing inside that fill nor on a tooltip one of our elements owns), appends the
  surface's two extra lines (the need, then one hint line), shows it and places it beside the
  surface's window group (`PlaceOr`, body). A single extra line wraps unless it opts out (the slot's
  hint line). The extras are kept per owning element until `HideItem`, so a refill the client runs
  on its own (a `TOOLTIP_DATA_UPDATE` refresh re-runs the item fill and the post calls) appends them
  again from the same post call, still with no block. An uncached item reads "Loading item N" and is
  asked for once a session (`NS.TreeModel:Request`).
- **Shopping list.** `SHOP_ADD(recipeID, qty)` → `NS.Shopping:Add`: with ForeverDB not yet loaded it
  asks `NS.Classify:RequestSources()` (the click is where the player asked), says so in chat ("Loading
  ForeverDB: the shopping list adds it next.", or the combat line) and queues the add, replayed once
  on `FDB_LOADED` and dropped by the stand-down; without ForeverDB it says the list needs it; then the recipe's tree at qty crafts, built to every sub-recipe level
  (`NS.Craft.MAX_DEPTH`, never the Recipe tree's display `tree.depth`, which would drop the vendor
  mats under a capped crafted reagent), and the GROSS need of its vendor leaves (a held or
  unlearned crafted reagent not looked through), summed into `char.shopping` by item (`need`, each
  recipe named once), one chat line, `SHOP_CHANGED`. What is left to buy (`n`, what the list shows)
  is `need` less the bags and, while `NS.Holdings` counts, the bank and alts; `bagsN` is `need` less
  the bags alone. Both are read again on every read, on `BAGS_CHANGED` and on `HOLDINGS_CHANGED`,
  so one held stack counts once across adds. Only the bags remove an entry: one whose `bagsN` falls
  to 0 from above leaves (`SHOP_CHANGED`). One the bank and alts cover sits at `n` 0, stored and out
  of sight, and shows again when `list.elsewhere` goes off or that stock is used (a stale bank count
  after a withdraw, or the switch, never deletes it). An entry stored before `bagsN` reads its
  stored `n` (no migration); one the bags covered from its first add stays at 0, out of sight. `MERCHANT_SHOW` matches what is left against the merchant
  (`NS.Compat.MerchantItem`: price per item, bundle size, stock in items, the most one purchase
  takes), n capped at a limited slot's stock; with any match and `shop.autoOpen`, the window opens
  beside MerchantFrame once a visit (`MERCHANT_UPDATE` retries it while the visit has not opened it;
  `/tc shop` opens it any time). The window lists every entry, the sold ones first: a sold one ticked
  with its recipes, its need and its price (the Need column is the list's own need, never capped at a
  limited slot's stock; the Price column and the total are what Buy takes, n capped at that stock; the
  row's tooltip adds "N in stock" when the stock is less, the price each and the recipes it is for,
  eight at most then "+N more", opened beside the window and MerchantFrame), an unsold one grayed
  "not sold here"; a row's hover is read from the pointer whenever it is painted, and a row leaving
  the screen (a relayout, the window closing) drops its hover and its tooltip. The window's height is
  the chrome's (`chrome:HeightFor`), sized again after a skin switch; the total (the
  Footer's left line) and "Buy N items" (the action bar) follow the ticks. Buy (its OnClick alone): refused in combat and with no merchant; per ticked row
  (a snapshot), the merchant slot read again (the item found again by id if the list moved, skipped
  if gone), `BuyMerchantItem(index, qty)` with qty n in whole bundles, capped at one purchase, the
  stock and the money left (`GetMoney`; one chat line when it falls short). The list is lowered only
  by what the bags show arrived; Buy stays off until `SHOP_CHANGED` or 1.5 s. `MERCHANT_UPDATE`
  repaints the stock; `MERCHANT_CLOSED` closes it.
- **Tracker.** `TRACK_ADD(recipeID, qty)` → `NS.Tracker:Add` (`char.tracked`; tracking again sets the
  count), `TRACK_CHANGED`, a re-check and a repaint. `Progress(recipeID)` is
  `NS.TreeModel:Leaves(Build({ recipeID }, qty))`: one entry per leaf item (a satisfied node, an unlearned
  maker's node or one that does not expand), have and need summed. The list (the window redo's R4):
  under the title band `TradeCraft - Tracker` (lock · minimize · settings · close), one header band per recipe
  (the chevron, "name", joined with "ready" once craftable, and "×N"; a plain left click folds that
  band alone, a modified click does nothing; session state, cleared when the recipe is untracked or
  tracked anew) and, while it is open, one row per leaf (the item's name, then a bar: the
  trough, a fill in `tc.barFill` while short and `tc.barDone` once covered, "have / need" centered).
  Every color is a `NS.SkinPaint` target, so a skin switch repaints the bands and bars with no
  relayout. Craftable is `NS.Craft:Possible` (every craft possible, sub-crafts included) reaching N; the re-check (on Add,
  `BAGS_CHANGED`, `KNOWN_CHANGED`) shows one LibKa0s-Toast-1.0 toast (`tracker.toast`) on the edge
  into craftable (`done`) and re-arms below it; on `BAGS_CHANGED` and `KNOWN_CHANGED` (skipped with
  nothing tracked) the re-check and repaint are one `tracker` perf bracket. Each tracked recipe's
  tree is built from the whole bags, so two tracked recipes sharing a mat each count the same stock
  (progress per recipe). The title band drags the list unless locked (the `tracker.locked` row, written
  through `NS.SetByPath` by its lock mark); its close mark and `/tc track` put it
  away, remembered for this character (`char.trackerOpen`).

## The stand-down

`disabled` (the Enabled setting) and `perf` (a capture) are holds on one latch
(`core/LifecycleSetup.lua`). Down: test mode off, every `NS.STAND_DOWN` step (the Have mats filter
off, its pass dropped, every recipe-row decoration and the chip hidden and the row initializer
unregistered, every reagent badge and the two schematic buttons hidden and the `AllocationsModified`
callback unregistered, the docked tree and its side button hidden and its EventRegistry callback
unregistered, a pending tree load and the card's item waits dropped, the waypoint arrow suspended, the tooltip block's
regions released, the shopping window closed, the tracker hidden and its toast cleared), the
Recipe tree and the mats bar hidden, the skin picker closed, every event unregistered, every timer canceled and
every bus target stood down. Up: the bus targets back, the events re-registered from current state,
every `NS.STAND_UP` step, then the window and the bar re-applied from current settings.

## Test mode

Session-only (`NS.State.testMode`). On: the Recipe tree window opens (if it was closed) on its sample
recipe (`NS.TestMode.TreeRoot()`, the mockup's Bronze Tube x3, its Footer reading
`NS.TestMode.TreeStatus()`) under its test strip, the mats bar
shows `NS.TestMode.BarModel()` (the mockup's thirteen categories, in `NS.MatsBar.Order()`) under its
own strip (with Count the whole account on, whatever the data source, the account mode's shape too:
account totals stacked under the bags counts as `/N` (Total position at its default), Linen Cloth's 1350 a four-digit one, and Herb's two away mats, Wild
Steelbloom in the bank and Kingsblood on an alt, dimmed and ranked after the bag mats; each sample mat's
holdings are split by location and weighed through the player's *Locations* list with the live rule,
`NS.MatsBar.Weigh`, so unticking a location or dragging the order changes the sample as it changes the
live bar: the 2026-12-26 re-look's TS-1; with it off the bags-only sample, the away mats gone), each reagent row's card reads `NS.TestMode.ReagentLists(itemID)` (that reagent's own
sample lists), the tracker shows `NS.TestMode.Tracked()` (Bronze Tube x3: Tin Ore, Weak Flux, Copper
Ore) under a strip on its top edge whether or not anything is tracked, and the *Ready to craft* toast
previews once (`Toast:Preview`, its line led by the test marker; a left drag places it, `tracker.toastPoint`; the payload carries the sample's skill,
120, read in place of the player's, so the card draws Yellow and a 70% skill-up on a character without
Engineering: the 2026-12-26 re-look's TS-2); the recipe card's sample carries a Taught by row of three
of the game's own engineering trainers, read from no live source and with no waypoint (TradeCraft#8), its
Used in rows under Bronze Bar and Weak Flux say Not learned too (the 2026-12-30 re-look's TS-1), and the
sample bar's header switch flips the sample with no data addon (TradeCraft#7); the shopping window opens (if it was
closed) on `NS.TestMode.ShopRows()` under its strip (Weak Flux at 6c, Rune Thread at 12g 34s 56c, the
widest price the Price column is sized for, and Coarse Thread *not sold here*: the 2026-12-31 re-look's
TS-1), Buy, Later and its row controls inert; the
waypoint arrow shows the library's sample (`NS.Waypoint:ShowSample`) under the arrow's own strip (`sampleStrip`),
only while the resolved provider is TradeCraft's arrow (Chat only, and TomTom while TomTom is loaded,
draw no sample, even on an arrow already built: the 2026-12-16 re-look's TS-4);
and the item tooltip block on Mild Spices, Copper Ore and Copper Bar reads `NS.TestMode.TooltipLines`
(the test marker, then the vendor, gathered or crafted line, then used-in; Copper Ore's gathered line
ends ` · AH <coins>` at `BadgePrice("gathered")`, as the live line does since R8-TC1: TS-3). The
Professions window's reagent badges keep each slot's real kind and subtype but lead with `TEST · ` and
draw `NS.TestMode.BadgePrice`'s invented coins (a gathered mat `AH` 1g 23s 45c, a vendor mat 2s 50c) in
place of Auctionator's and ForeverDB's prices (the 2026-12-14 test-sim re-look's TS-2). A sample reagent
card's header prices its node through `NS.Prices.SourceText` with `sample`: a gathered node at
`BadgePrice`, a vendor node that carries its own `price` (the tree sample's Weak Flux, 2c) at that
price through `opts.price`, as its row and the Footer read it (TS-2). Test mode's shows and hides go
through the fader (FF-2) like any other: the shopping list, the tracker and the mats bar fade in and
out, and the Recipe tree it opened fades in and goes at once (its quiet `NS.HideNow`) (TS-5). Off, combat or *Reset all
settings*: the windows test mode opened close (a shopping window the player had open goes back to
their list), the bar goes back to its real model, the tracker to the tracked recipes (or hides), the
toast preview and the arrow's sample go, and the tooltip memo is dropped. `TEST_MODE_CHANGED` is sent
on every edge; the tracker, the tooltip and the reagent badges subscribe to it. A window folded to
its title bar (the shopping list, a floating Recipe tree) has no room for its strip, so in test mode
its fold shows its own mode word `TEST` on the title bar instead (LibKa0s WidgetsHeader 6's marker, FF-3),
and takes it away expanded or when test mode ends; the folded tracker keeps its own strip (the 2026-12-14 re-look's TS-1, TS-3). Each sample goes through its surface's
own render path.

## What the surfaces draw

- **The Recipe tree** (`modules/TreeView.lua` with `modules/TreeRows.lua`, framed by
  `modules/TreeChrome.lua` in `modules/RecipeTree.lua`): `NS.TreeView` over `NS.TreeModel`, the
  sample recipe in test mode under the chrome's test strip (see *The Recipe tree* above).
- **The mats bar** (`modules/MatsBar.lua`, the plan's M6): `MB.Model()` scans the bags
  (`NS.Compat.BagItems`, stacks summed) once per bag generation and after any setting change, adds
  every Always show item none of is held at count 0, keeps what `NS.MatsBarItems.Visible` shows (the
  window redo's R6: Never show hides; under `bar.mode` "always" only Always show), files each under
  `NS.MatsBarItems.CategoryOf` (an override in `bar.catOf`, else the natural category) and groups
  them in `MB.Order()` (the stored keys that name a category, then any missing built-in key in the
  default order, then any missing custom category), each category's items most held first; empty
  categories are dropped. An item at count 0 is drawn desaturated (grayed). Under "only my Always
  show list" with that list empty the bar draws one hint line (`NS.MatsBarItems.Hint()`) instead of
  hiding, sized to it. Test mode's sample replaces it.
  The header (TradeCraft#7, `NS.MatsBarHeader`) is laid with every refresh while `bar.header` is on:
  `C.MATS_BAR.HEADER_H` px on top of the frame, whichever way the bar grows, `MB.Place` putting both layouts and
  the hint line under it, the bar never narrower than `MinWidth()`. Its Character | Account switch
  writes `bar.account` through `NS.SetByPath`, whose `onChange` rebuilds the bar and an open flyout. The
  lit side is what the bar counts now (`State()`): Account only while the account mode is active, and
  disabled, the setting left as it is, with no data addon that can list the account
  (`NS.Holdings:CanEnumerate()`, never a walk of the account). While Character is lit and Account can be picked, an empty bar stays up for the switch (`Holds()`).
  The account mode (the 2026-12-24 design) is on while `MB.AccountActive()`: Count the whole account
  (`bar.account`) is on and `NS.Holdings:AccountItems()` answers. The model is then every item with
  some in the bags or in a ticked location (`MB.Locations()`: `bar.whereOrder` repaired on read, each
  location's tick from `bar.where.<key>`), plus the Always show items held nowhere, each through
  `NS.MatsBarItems.Visible` with the larger of its bags count and its total, so "held" means held
  anywhere. An item carries `n` (the live bags count, the slot's number as before), `total` (the sum
  over the ticked locations; none for a grayed mat), `rank` (the place in the Locations order of the
  first ticked location holding any; a bag mat whose Bags row is unticked, or a grayed mat, ranks after
  them all) and `away` (none in the bags, some elsewhere); a category adds `account`, the sum of its
  items' totals. Items sort by rank first, then as before (`MB.SortItems`: "count" is the bags count,
  then the total, then the id; "name" and "quality" after the rank too). Inactive, none of those fields
  exist and the model is the bags-only one, field for field. The memo keys on the bag generation and,
  only while active, on the holdings generation (Holdings bumps after every bag change, and an inactive
  bar must not scan twice for one). A slot draws the total small and in the count's color (its own Font block, ML-01)
  while Show counts is on. Under Total position's default, Under the count (`bar.totalPoint` "stack",
  MS-01), it reads `/N` and hangs under the count in Count position's corner: at a bottom corner the
  total takes the corner and the count sits on it, at a top corner or the center the count takes its
  place and the total hangs under it; the count's nudge moves the pair, the total's the second line,
  and with no total drawn the count sits in its corner alone (a recount that brings a total or takes it
  away places the pair again). Opposite the count (`"auto"`) draws the bare number in the corner
  mirrored vertically from Count position (along the top edge under a centered count), and a fixed
  point places it there, each with its own nudge. An away mat's icon is darkened by a vertex shade
  (`C.MATS_BAR.AWAY_SHADE`), never desaturated, which still means none held anywhere; its 0 is in the
  count's own color unless Gray a 0 held only elsewhere (`bar.awayGray`, off) is on, which draws it
  gray (`tc.matsAway`). A category button
  shows the category's account total the same way, and the away look when none of it is in the bags.
  `HOLDINGS_CHANGED` (`MB.OnHoldingsChanged`) is followed as a bag change while the account mode is on
  or the model on screen was built in it (a source gone takes the bar back to the bags); otherwise it
  only lights the header's switch again (`Relight()`), refreshing an empty bar when that moved. The diagnostics report reads `MB.CategoryCount()`, the last scan's size, so it never
  scans (a scan may hook a data addon).
  `BAGS_CHANGED` scans the bags again (`MB.OnBagsChanged`, one `bar` bracket). A model of the shape
  last laid (the same layout and categories, each button's top item the same, the grid's items in the
  same order) keeps its layout: new counts, account totals and away flags among them, are written into the slots on screen
  (`NS.MatsBarSlot.Recount`, the open flyout laid again), the same counts change nothing (the
  2026-12-10 perf capture, PF-TC-01). Any other model, a bar not on screen, and every other trigger
  (a setting, a combat edge, an item's data) refresh it whole. A refresh is one `bar` bracket: every pool (category buttons,
  grid slots, grid labels) is released and `bar.layout` lays the model, `NS.MatsBarBar` (one button
  per category, its top item's icon, its total and its name, in cells `NS.MatsBarBar.Cell` places
  from `bar.grow`, `bar.wrapAfter` and `bar.wrapGrow`, inside `bar.padding`) or `NS.MatsBarGrid` (one
  row per category, sorted by `bar.gridSort`; columns while the bar grows up or down), every slot
  drawn by `NS.MatsBarSlot` in the macro-bar look (v0.2.0's M7: the icon's HUD edge, the count and the
  label in the HUD face on an overlay over that edge), as the Look and Counts and names tabs set it (the window redo's R5:
  the zoom, the count's corner, the label's side, text, size and accent, and a quality or category
  edge of ours over the library's), and the backdrop from the backdrop and border rows (the skin's
  `bar.bg` and `bar.border` while each color's `<color>FromSkin` companion is on; the edge as
  `S.BarBorder` answers it, the skin's real style winning while `bar.borderSize` is 0), all repainted
  on a skin switch; a plain repaint sets a slot's fonts, its edge's backdrop and the bar's backdrop
  only when what they would set changed. The bar's alpha is
  `NS.MatsBar.Alpha()`: the Master controls' opacity, times `bar.combatAlpha` in combat and
  `bar.fadeAlpha` while the pointer is not over the bar and no flyout is open (re-read on the bar's, a
  slot's and the flyout's enter and leave, and when the flyout closes), or 0 under When the bar shows "on hover"; never faded unlocked or in
  test mode. "Out of combat only" hides the bar at the combat-start edge, as the visibility ladder
  does. The bar's flyout (bar layout) opens on a hover
  out of combat or on a click (`bar.flyout`) over its button, in `bar.flyGrow`'s direction or, under
  "auto", up or down by screen half (to the side on a bar growing up or down, the shape turned so the
  first column is the nearest), with no header and no hint: the category's items in `bar.flySort`'s
  order (`NS.MatsBar.SortItems`), the first next to the button, one column up to `bar.flyColumnMax`
  and rows of `bar.flyCols` past that (`NS.MatsBarBar.FlyoutLayout`), at `bar.flyScale` and
  `bar.flyGap`, clamped to the screen; opening up from the top row it clears the header, and its hover close
  then waits at least `C.MATS_BAR.FLY_GRACE`; a hover flyout closes `bar.flyCloseDelay` after the pointer
  leaves; a rebuild re-opens it on the same category. It sits one strata above the bar
  (`LAYERS.STRATA.HUD_POPUP`, HIGH) and listens for `GLOBAL_MOUSE_DOWN` only while open (registered through `NS.SafeRegisterEvent`, a
  refusal landing in `NS.rejectedEvents`): a press
  outside it, its category button and the header's switch closes it. A slot whose item is uncached shows the question
  mark, asks for the item once a session and repaints on its `ITEM_DATA_LOAD_RESULT`. A slot's tooltip
  is the game's item tooltip beside the bar (beside the bar and its flyout for a flyout slot) with
  `NS.MatsBarSlot.TooltipExtras` after it (no TradeCraft block): "Shopping list: need N more" while
  the list needs it, else "Held: N", then one hint line; a repaint and the
  item's `GET_ITEM_INFO_RECEIVED` refill the hovered slot's while it is on screen. In combat a hover
  on another category than the open one does not hold the open flyout, which closes after its grace.
  A slot's click
  opens the Recipe tree's mat view on it (`NS.RecipeTree.ShowUsedIn(item)`, round 3 R4), Shift+click inserts its chat link, Alt+click adds it
  to `bar.hidden` (through the seam, taking it off Always show; the Mats Bar page's Never show list
  removes it). A right-click opens a LibKa0s-Widgets ContextMenu at the pointer
  (`NS.MatsBarSlot.MenuRows`): on an item slot Move to category (`NS.MatsBarItems.SetCategory`),
  Always show, Never show and Open the shopping list (`NS.ShoppingWindow.Toggle`); on a category
  button Open the shopping list and Mats bar settings (`NS.OpenOptionsPanel("bar")`, disabled while
  in combat, read each time the menu asks, so an open menu follows combat's edge). Every other pick writes profile data or opens a window of ours, so the menu works in
  combat. A setting change through these writes rebuilds the bar (the rows' `onChange`). A locked bar
  with nothing to show (no hint, and no switch to hold it up) hides; the stand-down hides the bar and closes its flyout.
