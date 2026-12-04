# Ka0s TradeCraft: design

Date: 2026-12-04 · Status: draft for owner approval · Mockup: https://claude.ai/artifact/7mfFNqBde7CF9E3W7fUKBd

## 1. Intent

Ka0s TradeCraft is a new Ka0s addon for **WoW Forever only**. It sits on top of the Professions window and answers three questions the stock window doesn't:

1. Which of my recipes am I close to making?
2. What kind of mat is each reagent (gathered in the world, crafted by another recipe, or bought from a vendor), and where do I get it?
3. What do I hold right now, grouped by kind of mat?

The owner plays Forever professions and wants this at a glance, without opening each recipe and alt-tabbing to a database site. It ships with the full Ka0s feature set (settings panel, launcher, skins, perf, diagnostics, tests, docs) and follows the Ka0s WoW Addon Standard (v2.125.0 at the time of writing).

## 2. Goals, non-goals, anti-goals

**Goals**
- A mats pip on every recipe row: craft now (×N), some mats (satisfied/total slots), craftable through sub-recipes (+N), or nothing.
- A "Have mats" filter on the recipe list.
- A source-type badge on every reagent: Gathered, Vendor or Crafted.
- A drill-down mats tree, any depth, showing each mat's sources from ForeverDB / ForeverDB_Full. It docks to the right of the Professions window and also opens standalone.
- A profession mats bar with two layouts the player switches between: category bar + flyout, and grid.
- Extras: item tooltip lines, vendor shopping list, recipe tracker ×N, waypoints to sources.

**Non-goals (v0.1.0)**
- Bank and alt counts. Filed as a GitHub issue once the repo exists.
- Levelling guides, auction pricing, crafting queues (Mastercraft Forever, SkillUpForever and Auctionator already do these).
- Retail support of any kind.

**Anti-goals (failure even if it works)**
- Breaking or tainting the Professions window: the Create button stops working, or a recipe can't be selected. SkillUpForever #350 shows how easily this happens.
- Clashing visually with SkillUpForever (row right edge) or Auctionator (frame under the reagents).
- Loading ForeverDB at login, or ForeverDB_Full in combat.
- Copying GPL or All-Rights-Reserved data (ForeverDB rows, SkillUpForever, ItemTree, FarmingBar) into an MIT repo.
- Buying anything without the player pressing a button.

## 3. Constraints

- **Client.** Forever only. The TOC has `## Interface: 16001`, `## AllowLoadGameType: camelot` and `## ExcludeLoadGameType: standard` (clients-§9). It never reads `IsRetail()`. Tests run with `KA0S_KIT_CLIENT=forever`. The repo ships `docs/forever-quirks.md` and no `midnight-quirks.md`.
- **Forever's profession UI.** It is Retail's `ProfessionsFrame` (`Blizzard_Professions`, load-on-demand) driven by `C_TradeSkillUI`; the classic `GetTradeSkill*` API is not used. Enchanting runs through the same frame. Each profession has a parent and a child skill line, so data is keyed by the parent (`parentSkillLineID`).
- **ForeverDB access.** Only through `LibKa0s-ForeverDB-1.0` (clients-§11, library-first). There is no direct `ForeverDB` / `ForeverDBFull` read and no `LoadAddOn`. The first lookup loads base ForeverDB (about 12 MB). Full (about 20 MB) loads only through `LoadFull()`, out of combat.
- **Licensing.** The repo is MIT. Recipe and category seeds are generated from wago.tools `wowf` DB2 (Blizzard game data, the same precedent as ItemSearch). Test fixtures use invented ids, as `mock_foreverdb` does.
- **Taint rules** (from SkillUpForever, Auctionator, EllesmereUI and CharacterLedger quirks):
  - never write fields onto Blizzard frames, and keep per-row state in weak-keyed tables;
  - never call `CraftRecipe` or rebuild the list through `CraftingPage:Init`;
  - never `ShowUIPanel` a Blizzard panel;
  - guard numeric API reads with `issecretvalue`, and check `tooltip:IsForbidden()`.
- **Sibling repo state.** LibKa0s has another session's unmerged branch checked out (`feat/2026-12-04-lh-feedback-45`). LibKa0s work for this project happens in a separate worktree branched from `master`. Its release tag is whatever version is next free when it merges (v1.126.0 or later).

## 4. Approaches considered

**Tree placement** (shown in the mockup, boards 2A and 2B)
- **A. Docked side panel (picked by the owner).** Attached to the window's right edge and collapsible to a tab. The same component also serves as the standalone window. It has room for sources, roll-up and actions, and never touches Blizzard's reagent frames.
- B. Inside the detail pane. Rejected: about 300px wide, sources only on hover, and it hooks the reagent slot pool next to Auctionator's frame.
- C. Standalone window only. Rejected as the main form because it loses the link to the selected recipe. It survives as the standalone mode of A.

**Recipe → reagent data**
- ItemTree's tables: All Rights Reserved. Rejected.
- SkillUpForever's tables: GPL. Rejected.
- Live `C_TradeSkillUI.GetRecipeSchematic` only: sees only the open profession's learned recipes, so cross-profession chains break. Kept as the live override.
- **Generated from wago DB2 and upstreamed to LibKa0s (picked by the owner).** ItemSearch already generates this table (MIT, 2493 recipes). Moving the generator and table into a shared LibKa0s module gives both addons one copy.

**ForeverDB_Full**
- Base-only for v0.1.0: sources capped at about 30 vendors and 43 drops per item. Rejected by the owner.
- **LibKa0s ForeverDB minor 5 first (picked by the owner).** The adapter prefers Full's rows when Full is loaded and exposes vendor stock limits.

## 5. Owner decisions (as given)

- Name **Ka0s TradeCraft**, folder `TradeCraft` (GIT/TradeCraft/), slash `/tc`, alias `/tradecraft`. The empty `Craftmaster/` folder is removed.
- Public GitHub repo `tusharsaxena/TradeCraft`.
- "Have" = bags, plus mats craftable from what's held (recursive). Bank and alts go to an issue.
- Tree: docked panel (2A).
- Mats bar: both layouts, switchable. Shows only mats held.
- LibKa0s ForeverDB minor 5 first. Recipe and gather data upstreamed to LibKa0s.

## 6. The build

### 6.1 Milestones (each one a commit series; push after each major one)

| # | Repo | What |
|---|---|---|
| M0a | LibKa0s | `LibKa0s-ForeverDB-1.0` minor 5. When Full is loaded, `ItemSources` / `VendorPrice` / `SkinnedFrom` read Full's uncapped `drop` / `idrop` / `odrop` / `vend` / `skin` rows. Vendor rows carry `limited=true` when `vendx` has a stock `s`. `Status()` reports which source answered. Docs, mock and tests updated. |
| M0b | LibKa0s | New `LibKa0s-Recipes-1.0`. ItemSearch's generator (`tools/seeds/recipes.py`) and table move here, regenerated on the current `wowf` build, plus the gather-node list. API: `Get(spell)`, `ByReagent(item)`, `ByMade(item)` (the reverse index: which spells make an item), `GatherNode(objectName)`, `Build()`. Lazy-built on first ask. LibKa0s gets a `validate-seeds.md` entry, a gate test, docs/api and a testkit fake. |
| M0c | LibKa0s + WowAddonStandards | Tag LibKa0s, after merging to `master` with the owner's go-ahead. Update clients-§11 / library-stack to say the adapter reads Full. Add the roster row for TradeCraft. |
| M1 | TradeCraft | Scaffold with `/dev-copilot:wow-new-addon` (Forever) on the new tag. Create the GitHub repo and push. File the issues (§9). |
| M2 | TradeCraft | Data core: have-counts, craftability, classification, category seed, ForeverDB setup and its degradation stub. |
| M3 | TradeCraft | Recipe-list pips and the Have mats filter. |
| M4 | TradeCraft | Reagent source badges in the detail pane. |
| M5 | TradeCraft | Mats tree: docked panel and standalone window. |
| M6 | TradeCraft | Mats bar, both layouts. |
| M7 | TradeCraft | Tooltips, shopping list, tracker, waypoints. |
| M8 | TradeCraft | Settings pages, launcher, keybinding, skins, test mode, diagnostics, perf wiring. |
| M9 | TradeCraft | Docs set, smoke tests, first automated-test bundle, review, then tag v0.1.0 after merging with the owner's go-ahead. |

### 6.2 Data core

- **Have count:** `C_Item.GetItemCount(item, false)` (bags only), guarded with `issecretvalue`. Cached per *bag generation*; the generation bumps on a debounced `BAG_UPDATE_DELAYED` (about 0.2 s).
- **Recipe facts:** the live `GetRecipeSchematic(recipeID, false)` Basic slots win for the open profession. Everything else comes from `LibKa0s-Recipes-1.0`. The reverse index `ByMade` decides "crafted".
- **Craftable now:** `min(floor(have_i / need_i))` over Basic slots.
- **Craftable via sub-recipes:** a recursive expansion. A missing reagent that some recipe makes is expanded into that recipe's reagents, scaled by output quantity. Depth cap 4, a cycle guard (a recipe that needs what it makes is skipped), and memoized per bag generation. Only recipes the character knows count for the "+N" pip (known = present in this character's cached learned-recipe list, refreshed whenever any profession window opens). The tree shows unknown sub-recipes too, marked "not learned".
- **Pip states:** full ×N; partial `satisfied/total` slots, when at least one slot has have > 0 but not every slot is satisfied; sub "+N", when bags alone can't but sub-crafting can; none.
- **What "+N" counts (builder's call, recorded here).** N is the number of *extra* crafts sub-crafting makes possible beyond ×N. It is computed by simulating consumption: held mats go into a working pool, the recipe is "crafted" repeatedly, and missing reagents are made from the pool through known sub-recipes. So two sub-recipes drawing on the same mat never overcount. The simulation is capped at 99 crafts and depth 4, and memoized per bag generation.
- **Yield.** `LibKa0s-Recipes-1.0` adds `madeMin` / `madeMax` (from SpellEffect base points / dice) to each recipe. Crafting maths always uses `madeMin`, so counts are never optimistic. This is a schema addition in M0b.
- **Have mats filter** keeps every recipe with a pip (full, +N and partial) and hides the ones with none.
- **Classification** (primary badge), first match wins (crafted > gathered > vendor; revised after the v0.1.0 in-game report of Earthroot, Peacebloom and Silverleaf badged Vendor):
  1. Crafted, when `ByMade` is non-empty.
  2. Gathered by a profession: herb / mining node (`odrop` object matched by the gather-node list), skinning (`skin`), or, with no such row, the item's category (Herb / Ore / Stone / Leather / Fish).
  3. Vendor, when an unlimited vendor sells it (no `vendx` stock). A limited-supply listing never makes a mat a vendor mat: nearly every gathered mat is sold somewhere in limited supply.
  4. Gathered, subtype mob drop (`drop`) or container (`idrop`). Below an unlimited vendor, so a vendor good with a stray drop row (Empty Vial, Weak Flux) stays Vendor.
  5. Vendor, when a limited vendor is its only source (buying is still the way to get it; the shopping list caps it at the stock).
  6. Unknown.

  Every source is listed in the tree whatever the primary badge says. Without ForeverDB, Crafted still works from the recipe table, and the rest reads "Source needs ForeverDB". The badge falls back to item class: Herb / Metal & Stone / Leather count as Gathered.
- **Category seed** (`defaults/MatCategories_Forever.lua`): generated from ItemSparse class 7 subclasses, plus a small hand-ruled list for Fish / Egg / Spice / Parts, because Forever puts fish, eggs and meat in one subclass. Rulings are recorded in a seed bundle and `docs/validate-seeds.md`. Category order: Herb, Ore, Bar, Stone, Cloth, Leather, Meat, Fish, Egg, Spice, Elemental, Enchant, Parts, Other. The player can reorder them.

### 6.3 Hooks into the Professions window

- Attach with `EventUtil.ContinueOnAddOnLoaded("Blizzard_Professions", …)`.
- **Rows:** `ScrollUtil.AddInitializedFrameCallback(CraftingPage.RecipeList.ScrollBox, …)` draws the pip as a child texture or FontString left of the label. Repaint with `ScrollBox:ForEachFrame` when the bag generation changes. The callback cannot be unregistered, so it is gated by the Lifecycle latch while disabled.
- **Have mats filter:** a toggle chip beside Filter. It filters through Blizzard's own search/filter path where possible. If none exists, the builder probes the data provider (§8).
- **Reagent badges:** hook `SchematicForm:Init` plus `AllocationsModified`. Badges are our own frames, anchored to the reagent slots read through `pcall`-guarded `EnumerateActive`.
- **Docked panel:** our own frame anchored to `ProfessionsFrame`'s right edge. It follows `"ProfessionsRecipeListMixin.Event.OnRecipeSelected"` / the `Init` hook. It coexists with ForeverCore / WhatsTraining side tabs and ItemTree's header button.
- **Sub-recipe actions:** "Open recipe" uses `C_TradeSkillUI.OpenRecipe` only out of combat, and only if the in-game probe shows it doesn't taint. Otherwise the action is hidden. Crafting is never driven from addon code.

### 6.4 Mats tree (panel and standalone)

- One component in two hosts:
  - docked (follows the selected recipe);
  - standalone window, the launcher's Show window. It is opened by key binding, `/tc tree [item]`, a modifier-click on an item link (default Alt+click, configurable), or a click on a mats-bar slot (which shows "used in").
- **Node rows:** expand chevron, icon, name, have/need (coloured), badge, one-line note.
- **Selected node:** source list (nodes, mobs, vendors with price and stock, containers, quests), a Waypoint button through `LibKa0s-WaypointArrow-1.0` (library-first; it already handles TomTom being present), and "≈" on Era-predicted rates.
- **Make ×N stepper:** scales the whole tree.
- **Roll-up footer:** to gather, to buy (cost), then Track ×N and Add to shopping list.
- Loading ForeverDB_Full: setting `fullDB` = `tree` (default: load on first tree open, out of combat, retry on `PLAYER_REGEN_ENABLED`) or `never`.

### 6.5 Mats bar

- Non-secure buttons. Clicks only open the tree, shift-click links and alt-click hides an item, so combat lockdown doesn't apply.
- Bar layout: one slot per non-empty category, showing that category's most-held mat and the total. A flyout grid opens upward or downward depending on where the bar sits.
- Grid layout: one row per category.
- Settings: layout, orientation, icon size, spacing, labels, counts, flyout on hover or click, grid sort, category order, hidden items. (Amended at M6: a per-category show toggle is deferred; empty categories already collapse away and Alt-click hides single mats. See the plan's M6 decisions.)
- Uses the standard Master controls (lock, scale, opacity, general visibility). Test mode fills it with sample mats.

### 6.6 Extras

- **Tooltips:** source line, best source, "used in N of your recipes", held count. Shift shows full detail. **A hover never triggers the ForeverDB load** (builder's call). Source lines appear only once ForeverDB has been loaded by the tree or the reagent badges, and only out of combat. Before that, the tooltip shows the recipe-table lines (Crafted, used in N recipes) and "Sources: open the mats tree". Uses `TooltipDataProcessor.AddTooltipPostCall` if present (the builder verifies this on Forever). Checks `IsForbidden()`.
- **Shopping list:** fed by "+ Shopping list" in the window, the tree roll-up, and tracked recipes. On `MERCHANT_SHOW` it matches merchant items. If any match, it opens beside the merchant with checkboxes and a total. `BuyMerchantItem` runs only on the Buy click. Limited-stock items cap at what's available.
- **Tracker:** recipe ×N, leaf progress bars, toast (LibKa0s-Toast) when craftable. Per character, movable, lockable.

### 6.7 Standard surfaces

- **Roster row:** `| Ka0s TradeCraft | ../../TradeCraft/ | https://github.com/tusharsaxena/TradeCraft | Forever | Enabled · Locked (the mats bar) · Test mode · Show window (the Mats tree) · Mats bar | test | none |`
- **Settings pages:** General (Master controls, Keybindings), Recipe list, Mats tree, Mats bar, Tooltips, Shopping and tracker, Skin, Profiles.
- **SavedVariables:** `TradeCraftDB` with profile (settings), char (learned-recipe cache, shopping list, tracked recipes) and global (minimap); the bar's hidden items and category order live in the profile with the rest of its look (amended at M6, docs/schema.md); plus `TradeCraftPerfDB`.
- **Perf:** buckets for bag recompute, row repaint, tree build and bar render.
- **Diagnostics sections:** ForeverDB status, recipe table build, cache sizes, hooks attached, coexisting addons detected.
- **Probe:** `/tc probe` dumps the Forever API facts this design assumes (event names, schematic fields, `Enum.CraftingReagentType.Basic`, `OpenRecipe`), so the owner can check them in game.

### 6.8 Run rules (builder's calls)

- **In-game probes do not block the build.** Every path that depends on an unverified Forever fact ships its conservative fallback as the default:
  - "Open recipe" stays hidden until the probe confirms it doesn't taint;
  - the Have mats filter dims recipes until a safe hiding path is confirmed;
  - tooltips use the `GameTooltip` `OnTooltipSetItem` hook if `TooltipDataProcessor` is missing.

  `/tc probe` lists what it found, and the owner's smoke run at the end decides which fallbacks to lift. They are lifted in a follow-up.
- **TradeCraft does not wait for the LibKa0s tag.** During development it vendors LibKa0s from the M0 worktree branch's head commit, and CLAUDE.md's provenance line names that commit. Once the owner approves merging LibKa0s, it is tagged and TradeCraft is re-vendored from the tag before its own v0.1.0 merge. If the other session's LibKa0s branch merges first, M0 rebases onto `master` before its own merge.

## 7. Testing

- Test-first with the vendored headless kit: data core, classification, craftability with cycles and depth cap, pip states, category seed gate, and degraded states (`mock_foreverdb` presets present / missing / loadfails / reshaped).
- The standard's required suites: surface parity, vendor sync, disabled, prose, eol, toc paths and diagnostics contract.
- Perf scenarios and lizard (no function above CCN 15).
- In-game smoke checklist for the owner. Nothing in game is claimed as verified by an agent.

## 8. Left to the builder

- Exact anchoring and pixel offsets around SkillUpForever, Auctionator and ItemTree, and behaviour when each is absent.
- How the Have mats filter hooks Blizzard's recipe list. Its data-provider path has to be probed. If there is no safe path, the chip dims recipes instead of hiding them.
- Waypoint coordinates: ForeverDB `Spots` gives positions. The builder picks the nearest spot on the current continent.
- Debounce intervals, cache invalidation details, icon choices, wording of settings rows.
- Whether ItemSearch is migrated onto `LibKa0s-Recipes-1.0` now. Default: no, a GitHub issue on ItemSearch.

## 9. Issues to file after the repo exists

- TradeCraft: bank and alt counts (bank via BankLedger or `GetItemCount(id, true)`; alts via snapshots or BagSync).
- ItemSearch: adopt `LibKa0s-Recipes-1.0` and drop its own copy.
- Any probe item from §8 that turns out to need follow-up.
