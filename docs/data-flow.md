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

The plan's M2 adds the bag, trade-skill and item-data events with the data core.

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
  mode until the plan's M2 and M6 fill it from the bags. A locked bar with nothing to show hides.
