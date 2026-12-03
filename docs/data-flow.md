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
| `PLAYER_REGEN_ENABLED` | `OnMatsBarCombat` (the visibility ladder) | `modules/MatsBar.lua` |
| `BAG_UPDATE_DELAYED` | `OnCountsBagUpdate` (arms the 0.2 s debounce) | `modules/Counts.lua` |
| `TRADE_SKILL_LIST_UPDATE` | `OnKnownRefresh` | `modules/Known.lua` |
| `TRADE_SKILL_DATA_SOURCE_CHANGED` | `OnKnownRefresh` | `modules/Known.lua` |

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
  player asked for sources. Otherwise the badge falls back to the recipe table and the item's mat
  category, and `Sources` answers nil. A tooltip hover never loads it.

## The stand-down

`disabled` (the Enabled setting) and `perf` (a capture) are holds on one latch
(`core/LifecycleSetup.lua`). Down: test mode off, every `NS.STAND_DOWN` step, the Mats tree window
and the mats bar hidden, the skin picker closed, every event unregistered, every timer canceled and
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
