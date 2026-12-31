# Scope — Ka0s TradeCraft

## What it does

TradeCraft answers three questions at WoW Forever's Professions window: what does this recipe need,
where do I get it, and what mats am I holding?

- the recipe list's mats pips and a Have mats filter, with Add to shopping list and Add to tracker on
  a recipe row's right-click menu, and, beside EllesmereUI's profession restyle, a per-profile choice
  of which addon styles the recipe rows;
- a source badge on each reagent in the schematic, with its best source on hover;
- the Recipe tree: a recipe's reagents, sub-recipes down to four levels, and each item's sources
  (vendor, crafted, gathered, dropped) from LibKa0s-Recipes-1.0 and, when installed, ForeverDB,
  docked beside the Professions window or in its own window, with a waypoint arrow to a source;
  its right pane is the recipe card (v0.2.0): the skill bar and thresholds, the skill-up chance, the
  gathered reagents' sources, and a cost table priced from vendors and, when Auctionator is loaded,
  its auction prices, with the profit per craft; a reagent row shows the
  reagent card; a recipe not learned yet also says who teaches it and where (TradeCraft#8);
- where a mat is used (round 3): the reagent card's Used in tab, and the mat view (a mats-bar slot's
  click, a row's Ctrl-click and the row menu, which also offers Show in Professions); v0.2.0's
  separate used-in tree window retired in round 3 R4;
- the mats bar: one icon per category of trade goods in your bags, with a flyout of each category's
  items, or a grid of them, in ConsumableMaster's macro-bar look, each slot showing the game's item
  tooltip; with Ka0s Loot History or Syndicator, the mats the account holds elsewhere too (the bank,
  mail, auctions and alts, picked and ordered by a Locations list), each slot showing its bags count
  and the account total (the account-wide design, 2026-12-24), with a header on the bar to switch
  between this character's bags and the account (TradeCraft#7);
- item tooltip lines, a vendor shopping list that buys only on a click, and a craft tracker;
- test mode, skins, the probe, diagnostics and the perf harness.

v0.1.0 shipped the first set and v0.2.0 the Ka0s window chrome, a used-in tree window (retired in
round 3), the recipe card and the bar's new look. What was built in which milestone is each plan's ledger
([v0.1.0](superpowers/plans/2026-12-04-tradecraft.md), [v0.2.0](superpowers/plans/2026-12-04-tradecraft-v0.2.0.md)).

## What it deliberately does not do

- **Retail.** Forever-only (clients-§9): the recipe and source data exist only on WoW Forever, and
  Retail does not list the addon.
- **Craft for you.** It never calls `C_TradeSkillUI.CraftRecipe`, never queues a craft and never
  presses a button in the Professions window.
- **Change the Professions window.** It never writes a field onto a Blizzard frame, never calls
  `CraftingPage:Init` and never `ShowUIPanel`s a Blizzard panel; the docked tree sits beside the
  window as its own frame.
- **Ship ForeverDB.** Sources beyond the recipe data come from the separate ForeverDB addon, an
  optional dependency read through LibKa0s-ForeverDB-1.0. The library's
  scheduler loads it once a session, idle a few seconds after the loading screen or sooner when a
  recipe, a tree or a shopping-list add asks, never in combat or from a tooltip; ForeverDB_Full is
  asked for only by the Recipe tree's first open.
- **Carry GPL or ARR data.** No ForeverDB row, SkillUpForever, ItemTree or FarmingBar data is copied
  into this repository; test fixtures use invented ids (990000 and up), and the mat categories are
  generated from wago.tools' `wowf` DB2 extract (`tools/seeds/matcats.py`, [validate-seeds.md](validate-seeds.md)).
- **A simulator.** Test mode is the preview; there is no Sim mode.
- **Record the bank or alts itself.** Bank and alt counts come only from Ka0s Loot History's or
  Syndicator's public API; TradeCraft captures nothing. The guild bank, the warband bank, equipped
  gear and auction listings never count for the recipe list, and the pip, ready-to-craft and the
  recipe card stay bags-only; the mats bar's account mode counts mail and auctions as the data addon
  last recorded them ([known-limitations.md](known-limitations.md)).
- **Buy without a click, or in combat.** The shopping window calls `BuyMerchantItem` only inside its
  Buy button's click, out of combat; nothing buys on its own.
- **Hide recipe rows.** The Have mats filter dims; hiding needs a write into Blizzard's recipe list
  that is not yet measured safe on WoW Forever ([forever-quirks.md](forever-quirks.md)).
- **Read other addons' data.** It reads another addon's SavedVariables in one case only: two keys of
  EllesmereUI's, one of them also written, for the choice of who styles the recipe rows (R9-TC4, a
  register row in [ARCHITECTURE.md](ARCHITECTURE.md)). ForeverDB is read only through
  LibKa0s-ForeverDB-1.0. Of the other addons it sits beside, it reads only whether they are
  loaded (the diagnostics report), Auctionator's crafting frame, to place its buttons under it, and
  (v0.2.0, the owner's approval lifting v0.1's auction non-goal) Auctionator's auction prices through
  its public API, `Auctionator.API.v1.GetAuctionPriceByItemID`, read when the card paints. With
  "Count the bank and alts" on, it also reads the bank and alt counts through Ka0s Loot History's
  public API (`LootHistory.API.v1`) or Syndicator's (`Syndicator.API`), both reached through Compat
  and only while that setting is on. A source's waypoint goes to TomTom's `AddWaypoint` while TomTom
  is loaded (owner feedback round 8, R8-TC3; the Show waypoints with setting), a write of the
  waypoint alone: nothing of TomTom is read.
- **Keep prices.** Prices are read when shown and never stored: no price history, no scan of its own,
  nothing in the SavedVariables.
