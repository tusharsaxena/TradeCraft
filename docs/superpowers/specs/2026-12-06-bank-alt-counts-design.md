# Bank and alt counts — design (TradeCraft #1, #3)

Date: 2026-12-06. Owner rulings in this session; mockups on the design canvas
"TradeCraft — Bank & alt counts (mockups)", board 5 (the chosen design).

## Intent

The recipe list's pip, the row tooltip and the Recipe tree count only the bags. The owner wants
what the bank and the player's other characters hold counted too, so a recipe that the bags cannot
make but the player owns the mats for says so, and the shopping list stops asking to buy what is
already owned.

## Rulings

1. **No capture of our own.** Bank and alt counts come from one data addon, the first one loaded,
   in this order: **Ka0s Loot History** (`LootHistory.API.v1`), then **Syndicator**
   (`Syndicator.API`). Neither loaded (or neither ready): today's bags-only behaviour, with no bank
   or alt UI at all.
2. **BagSync is dropped** (owner ruling): it publishes no API, and reading `BagSyncDB` is what
   library-stack-§6 forbids (*MUST NOT read a suite's SavedVariables*). No deviation is taken.
3. **The README recommends Loot History.**
4. **Display (board 5):**
   - Recipe list: the pip keeps its bags meaning (craft now). After it, a hint `<icons>×N` where N
     is the crafts possible from everything owned, shown only when N is more than the bags make
     (sub-crafts included); its icons say where the rest is: the bank, alts, or both.
   - Row tooltip: each reagent line keeps held/needed from the bags, prefixed by what the bank and
     alts hold (`<bank icon> 6 · <alts icon> 10 ·`), and a closing line `With <icons>: ×N` when the
     hint shows.
   - Recipe tree: the Have cell of a node the bags fall short on, where the bank or an alt holds
     some, carries a chip `<icon> N` before held/needed.
   - Icons: the bank is Loot History's own default bank icon, `Interface\Icons\INV_Box_02`
     (trimmed); alts a game icon of the same style, `Interface\Icons\INV_Misc_GroupNeedMore`.
5. **Fetch, not buy** (Claude's recommendation, taken with "go ahead"): the tree footer's To
   gather / To buy subtract what the bank and alts can cover, and a `Fetch: N` part counts it; the
   shopping list's left-to-buy subtracts it too.
   - **The bank and alts hide a shopping entry; only the bags remove one** (owner ruling,
     2026-12-07 review C01, option a). Each entry keeps `bagsN` (its need less the bags alone)
     beside the shown `n` (its need less the bags, bank and alts), and leaves the list only when
     `bagsN` falls to 0 from above. An entry the bank and alts cover sits at `n` 0, stored and out
     of sight, and shows again when `list.elsewhere` goes off or that stock is used. A bank
     withdraw, read while the data addon's bank count is still the old one, or turning the setting
     on, so never deletes an entry the bags are still short on. An entry stored before `bagsN`
     reads its stored `n` instead (no migration). The holdings cache keys on the bag generation
     too, so no bank or alt answer outlives a bag change.
6. **Stays bags-only:** the tracker's ready-to-craft, the mats bar, and the recipe card's craft
   counts (all "can I craft now").

## What counts

- The current character's **bank**.
- Every other character's **bags, bank and mail**. Never equipped gear, auction listings, a guild
  bank or the warband/account bank.
- Realm: Syndicator is asked with `sameConnectedRealm = true`. Loot History splits no realm on
  WoW Forever (a holder is a bare name), so every Loot History holder counts there.

## Shape

- `core/Compat.lua`: `LootHistoryAPI()` (its v1 table while `IsAvailable()`), `SyndicatorAPI()`
  (its `API` table while `IsReady()`); presence-guarded, pcall'd, nothing else of either addon read.
- `modules/Holdings.lua`, `NS.Holdings`: `Source()` ("loothistory", "syndicator" or nil),
  `Active()` (a source and the `list.elsewhere` setting on), `Elsewhere(itemID)` → bank, alts
  (0, 0 inactive), `Owned(itemID)` (bags + bank + alts), `Generation()` (bumps on the source's
  change callback, debounced, and on BAGS_CHANGED), `HOLDINGS_CHANGED` on the bus. Its per-item
  cache is keyed on the source, its generation and `NS.Counts:Generation()`.
- `NS.Craft:Owned(recipeID)`: the crafts possible with everything owned (the same simulation,
  its pool seeded from `Holdings:Owned`), memoized with the holdings generation.
- Setting `list.elsewhere` (default on), on the Recipe list page, grayed with no source; its
  tooltip is fixed text: it names both data addons, recommends Loot History, and says the bags count
  alone without either. (As built, 2026-12-07 review C14: the tooltip does not name the active
  source, because LibKa0s v1.127.0's options rows take a string tooltip only, and a string computed
  at load would be stale once Syndicator readies late. Naming it on hover waits on a LibKa0s
  function tooltip, filed upstream as LibKa0s#133.) As built from LibKa0s v1.129.0 (the 2026-12-08
  collection sweep): the tooltip is a function, read on every hover, adding `Counting through Ka0s
  Loot History.` or `Counting through Syndicator.` to the fixed sentence through the pure
  `Holdings:CurrentSource()`, so a hover hooks nothing and arms no bump (smoke ROWS-16).
- TOC `## OptionalDeps` gains `LootHistory, Syndicator`. `/tc probe` reports whether each data
  addon's API (`LootHistory.API.v1`, `Syndicator.API`) is reachable; the active source is named by
  the diagnostics report (`/tc diagnostics`: `holdings: source=... active=...`).

## Left to the builder

Placement and wording of strings, the debounce, the test fixtures.
