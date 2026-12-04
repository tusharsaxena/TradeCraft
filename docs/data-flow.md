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

| Event | Handler | Module |
|---|---|---|
| `PLAYER_REGEN_DISABLED` | `OnEnterCombat` (ends test mode), then `OnMatsBarCombat` | `core/TradeCraft.lua`, `modules/MatsBar.lua` |
| `PLAYER_REGEN_ENABLED` | `OnMatsBarCombat` (the visibility ladder), then `OnBadgesRegen` (the deferred first-use ForeverDB load, if the recipe details still show) | `modules/MatsBar.lua`, `modules/ReagentBadges.lua` |
| `BAG_UPDATE_DELAYED` | `OnCountsBagUpdate` (arms the 0.2 s debounce) | `modules/Counts.lua` |
| `TRADE_SKILL_LIST_UPDATE` | `OnKnownRefresh` | `modules/Known.lua` |
| `TRADE_SKILL_DATA_SOURCE_CHANGED` | `OnKnownRefresh`, then `OnRecipeListSource` (retries a failed hook, shows or hides the chip, restarts the Have mats pass), then `OnBadgesSource` (retries a failed badge hook) | `modules/Known.lua`, `modules/RecipeList.lua`, `modules/ReagentBadges.lua` |

The item-data event (`ITEM_DATA_LOAD_RESULT`) arrives with the first surface that draws a name or an
icon (the plan's M5 and M6).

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
  `KNOWN_CHANGED`.
- **Classification.** `NS.Classify` reads ForeverDB only while the base addon is loaded, and loads it
  only from `LoadSources()` (out of combat), which the Mats tree and the reagent badges call where the
  player asked for sources (the badges: the first recipe selected in a session). Otherwise the badge falls back to the recipe table and the item's mat
  category, and `Sources` answers nil. A tooltip hover never loads it.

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
  While stood down it returns at once (the callback stays registered by choice). A header (no
  `recipeInfo`), a linked or guild view, and every row while `list.pips` is off and the filter is
  off are left bare and unevaluated. A recipe the profession lists as not learned
  (`GetRecipeInfo().learned`) paints as "none": no pip, and dimmed under the filter, the same rule
  the chip's count uses. Otherwise `NS.Craft:Evaluate(recipeID)` (memoized) sets the pip: `×N`,
  `satisfied/total`, `+N`, or none; the row's decoration (our holder frame, pip and dim texture) is
  kept in a weak-keyed side table, never on the row.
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
  bodies run under pcall (an error goes to the `[Badges]` debug line). While stood down both return
  at once. The refresh hides every badge, walks the
  slot pool (`EnumerateActive`, pcall-guarded, as is each slot's `GetReagentSlotSchematic`), and on
  each Basic slot sets the badge from `NS.Classify:Primary(item)`: `Gathered · <sub>`,
  `Vendor · <price>` (the best vendor's price) or `Crafted`; an unknown item gets none. The badges
  sit in a weak-keyed side table, never on the slot. The buttons are re-anchored under Auctionator's
  frame (while it shows), the optional reagents (while they show) or the Reagents block, and once
  more on the next frame, since Auctionator builds its frame in its own `Init` hook.
- **ForeverDB.** The first refresh with a recipe (the player selected it, with the window open)
  calls `NS.Classify:LoadSources()` once a session. In combat it is refused and marked pending;
  `PLAYER_REGEN_ENABLED` runs it and repaints if the recipe details still show. Until then the badges
  fall back to the recipe table and the category. `NS.MSG.FDB_LOADED` (ForeverDB_Full loaded by the
  Mats tree) repaints the recipe on screen, so prices and kinds follow the wider data, and a skin
  switch recolors every badge (`NS.SkinPaint`).
- **Detail line.** Hovering a badge shows its best source through LibKa0s-Tooltip-1.0: the vendor on
  the player's map nearest the player (`C_Map.GetPlayerMapPosition` against the vendor's spots), else the cheapest (name and zone, from `Spots` and `C_Map`); the top drop with
  its chance; the gathering node; the skinned creature; the container; or the recipe that makes it.
  It reads `Classify:Sources`, which never loads anything, so a hover never loads ForeverDB; with
  no sources it says "Source needs ForeverDB".
- **Buttons.** "Mats tree" sends `TREE_OPEN(recipeID)` and "+ Shopping list" `SHOP_ADD(recipeID, 1)`;
  the Mats tree (M5) and the shopping list (M7) receive them.

## The stand-down

`disabled` (the Enabled setting) and `perf` (a capture) are holds on one latch
(`core/LifecycleSetup.lua`). Down: test mode off, every `NS.STAND_DOWN` step (the Have mats filter
off, its pass dropped, every recipe-row decoration and the chip hidden, every reagent badge and the
two schematic buttons hidden), the Mats tree window and the
mats bar hidden, the skin picker closed, every event unregistered, every timer canceled and
every bus target stood down. Up: the bus targets back, the events re-registered from current state,
every `NS.STAND_UP` step, then the window and the bar re-applied from current settings.

## Test mode

Session-only (`NS.State.testMode`). On: the Mats tree window opens (if it was closed) on its sample
recipe under its test strip, and the mats bar shows `NS.TestMode.BarModel()` under its own strip.
Off, or combat: the window test mode opened closes, the bar goes back to its real model.
`TEST_MODE_CHANGED` is sent on every edge.

## What the surfaces draw

- **The Mats tree window** (`modules/TreeWindow.lua`): a placeholder body, the sample recipe in test
  mode. The plan's M5 draws `NS.TreeView` over `NS.TreeModel`.
- **The mats bar** (`modules/MatsBar.lua`): one icon per category in `MB.Model()`, empty outside test
  mode until the plan's M6 fills it from `NS.Counts` and `NS.Classify:Category`. A locked bar with
  nothing to show hides.
