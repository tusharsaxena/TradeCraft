# Forever probes — Ka0s TradeCraft

The WoW Forever client behaviors TradeCraft's code assumes or guards against that the owner has not
yet measured in game, in one sheet (documentation-§3, Tier 2; forever-quirks-§1). TradeCraft hangs
off WoW Forever's Professions window, and the facts below were checked against Retail's source
(wow-ui-source@7e99107, Gethe/wow-ui-source, `live`, 2026-12-04) or not at all. The build ships a
**safe default** for each, so nothing waits on the answer. A result that contradicts its default
becomes a finding in `docs/forever-quirks.md`'s own section, with its build, never a silent edit; an
answered entry stays here as its record.

These are the owner's to run. **An agent never fills a `Result:` line.** Record the answer there with
the date and the client build.

## The probe verb

`/tc probe` (modules/Probe.lua) is read-only: it writes every presence fact (each path's type, or
`missing`), the selected recipe's schematic and info fields, the first reagent slot's fields and the
feature events seen so far to the debug console, and prints one pointer line in chat (smoke row
PROBE-1). Most entries are answered by one session: open a profession you know, select a recipe with
a few reagents, talk to a vendor, then type `/tc probe` and copy the lines into the entries below.
The others name the smoke row whose steps answer them.

## Entries

### P1. The Professions window's recipe list

- **Run:** `/tc probe` with the profession open; smoke rows DATA-1, ROWS-1 to ROWS-4.
- **Read:** `EventUtil.ContinueOnAddOnLoaded`, `ScrollUtil.AddInitializedFrameCallback`,
  `OnInitializedFrame` (`ScrollBoxListMixin.Event`), `RecipeList`, `RecipeList.FilterDropdown`,
  `RecipeList.ScrollBox.GetDataProvider`; on screen, whether the pip covers the row's skill-up icon
  and where the Have mats chip sits.
- **The code assumes** Retail's shapes (`modules/RecipeList.lua`):
  `ProfessionsFrame.CraftingPage.RecipeList.ScrollBox` with `ScrollUtil.AddInitializedFrameCallback`
  (rows handed as `frame, elementData`, the node's `GetData().recipeInfo.recipeID`), the row's
  `Label`, and `RecipeList.FilterDropdown` for the chip (`FilterButton`, then `SearchBox`, as
  fallbacks). Retail's sources: `Blizzard_SharedXML/Shared/Scroll/ScrollUtil.lua:21-30`
  (`AddInitializedFrameCallback` registers through `RegisterCallback(…, owner)`, which the
  stand-down undoes by owner; the live wrapper calls back `(owner, frame, elementData)`, an older one
  `(frame, elementData)`, and the initializer reads both), `Blizzard_SharedXML/EventUtil.lua:67`
  (`ContinueOnAddOnLoaded`, at once when loaded),
  `Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeList.lua:23,41`
  (`node:GetData().recipeInfo`), `Blizzard_ProfessionsRecipeList.xml:32` (the `FilterDropdown`,
  TOPRIGHT −8, −9 of the list), `:53-59` (the `SearchBox`, its RIGHT on the dropdown's LEFT), `:140`
  (the row's `SkillUps` difficulty icon at its LEFT), `:178` (`Label`, LEFT on `SkillUps`' RIGHT + 4),
  `:184` (`Count`, right of the label), and `Blizzard_Professions/Blizzard_ProfessionsCrafting.xml:135-148`
  (`RecipeList` 274 wide, the `SchematicForm` 2 px to its right).
- **Safe default:** a missing piece leaves the list bare with no error and a `[List]` debug line. The
  chip sits above the Filter dropdown. Until `ScrollBox.GetDataProvider` is measured the Have mats
  filter dims under both `list.filterMode` values, which needs no hook into the list's data.
- **Result:**

### P2. The SchematicForm's reagent slots and its callback registry

- **Run:** `/tc probe` with a recipe selected; smoke rows BADGES-1 to BADGES-4, PROBE-1.
- **Read:** `SchematicForm`, `SchematicForm.Reagents`, `SchematicForm.reagentSlotPool`,
  `SchematicForm.Init`, `SchematicForm.RegisterCallback`, `SchematicForm.UnregisterCallback`,
  `AllocationsModified`, `hooksecurefunc`, `secureexecuterange`,
  `AuctionatorCraftingInfoProfessionsFrame`, the two `C_Map` reads, and the `Reagent slot fields`
  row; for BADGES-4, change an allocation and craft: no `ADDON_ACTION_BLOCKED`, no taint log.
- **The code assumes** Retail's shapes (`modules/ReagentBadges.lua`):
  `ProfessionsFrame.CraftingPage.SchematicForm` with a `hooksecurefunc` on `Init(recipeInfo)` and its
  `AllocationsModified` callback (`ProfessionsRecipeSchematicFormMixin.Event`, through the form's
  `RegisterCallback`, undone on the stand-down through `UnregisterCallback`), its
  `reagentSlotPool:EnumerateActive()`, and each slot's `GetReagentSlotSchematic()` (`reagentType`,
  `reagents[1].itemID`) and `Name`. Retail's sources:
  `Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeSchematicForm.lua:72-76` (the callback
  events), `:97` (the slot pool), `:361` (`Init`), `:872-882` (each slot acquired and `Init` with its
  schematic), `:1530-1545` (`GetRecipeInfo`, `EnumerateActive`);
  `Blizzard_ProfessionsRecipeSchematicForm.xml:66,75` (`Reagents`, `OptionalReagents` under it);
  `Blizzard_ProfessionsRecipeReagentSlotBase.xml` (a slot 180 x 50, its `Name` 108 x 36 at LEFT + 46,
  its `Button` at LEFT); `Blizzard_ProfessionsRecipeReagentSlot.lua:402` (`GetReagentSlotSchematic`).
  Auctionator treats Forever as mainline and parents `AuctionatorCraftingInfoProfessionsFrame` to the
  form under `Reagents`. Retail's `TriggerEvent` isolates callbacks through `secureexecuterange`;
  whether WoW Forever's does is the open question.
- **Safe default:** a missing piece leaves the details bare with a `[Badges]` debug line; without the
  callback the badges follow `Init` only; a registry that refuses the unregister keeps the callback,
  gated. The buttons move below Auctionator's frame while it shows.
- **Result:**

### P3. The Recipe tree's hooks

- **Run:** `/tc probe`; smoke rows TREE-6 and TREE-10.
- **Read:** `EventRegistry`, `OnRecipeSelected`, `HandleModifiedItemClick`, the two `C_Item` reads;
  on screen, the docked tree beside ForeverCore's and WhatsTraining's side tabs, and Alt+click on a
  merchant's own item buttons.
- **The code assumes** (`modules/RecipeTree.lua`) the selection comes from Retail's EventRegistry
  event `ProfessionsRecipeListMixin.Event.OnRecipeSelected` (read in both callback shapes,
  `(owner, recipeInfo, list)` and `(recipeInfo, list)`); the item link's Alt+click post-hooks the
  global `HandleModifiedItemClick`; uncached names come from `C_Item.GetItemNameByID` with
  `C_Item.RequestLoadItemDataByID` and `ITEM_DATA_LOAD_RESULT`. Other addons' side tabs are found by
  reading ProfessionsFrame's shown children at its right edge (a child that ends past the edge and
  starts within 8 px of it), re-read on every show of the Professions window and once more on the
  next frame. None of these has been checked against a Forever source tree.
- **Safe default:** a missing event leaves the tree on its empty line (the "Recipe tree ›" button
  still opens it on the recipe); a missing hook target leaves Alt+click off; while the merchant
  window is open, a click that carries no item location opens no tree; an `ITEM_DATA_LOAD_RESULT`
  with success false marks the item failed for the session ("Unknown item <id>", never requested
  again).
- **Result:**

### P4. Opening a recipe

- **Run:** `/tc probe`; smoke row NAV-6 (Show in Professions, then craft).
- **Read:** `C_TradeSkillUI.OpenRecipe`; after NAV-6, any taint or blocked action.
- **The code assumes** the tree row menu's "Show in Professions" may call `C_TradeSkillUI.OpenRecipe`
  for a learned recipe, out of combat, not on a linked or guild view (`NS.Compat.TradeSkillForeign`:
  OpenRecipe would switch it away from that view).
- **Safe default:** offered only when the API is present (`NS.Compat.CanOpenRecipe`), behind the kill
  switch `C.NAV.SHOW_IN_PROFESSIONS` (set false if NAV-6 sees taint or a blocked action). Without the
  API the row is absent.
- **Result:**

### P5. The recipe card's reads

- **Run:** `/tc probe` with a recipe selected (its "Recipe info fields" row); smoke rows CARD-1 to
  CARD-6.
- **Read:** the selected recipe's info fields (does `C_TradeSkillUI.GetRecipeInfo` carry skill
  thresholds?), `GetProfessionInfoByRecipeID`'s `skillLevel`, `C_Item.GetItemSpell`,
  `C_Spell.GetSpellDescription`, `Spell:CreateFromSpellID`, `C_Item.GetItemInfo`, and
  `Auctionator.API.v1`.
- **The code assumes** (`core/Compat.lua`) the player's skill is
  `C_TradeSkillUI.GetProfessionInfoByRecipeID(id).skillLevel` where present (Retail's), else
  `GetChildProfessionInfo().skillLevel` (then the base's) only for a recipe of the open profession; a
  `skillLevel` of 0 reads as no skill. The Use text (drawn by no card since round 5c: `Compat.ItemUseText`
has no caller, and its spell-load wait, `Compat.OnSpellLoad`, was deleted by LibKa0s#135's SD-1) is
  `C_Item.GetItemSpell` then `C_Spell.GetSpellDescription`; the probe still reports
  `Spell:CreateFromSpellID(id):ContinueOnSpellLoad` for a future caller. The sell price is `C_Item.GetItemInfo`'s 11th answer,
  nil while the item is uncached. All are Retail's and unverified on WoW Forever.
- **Safe default:** `C.SKILL_THRESHOLD_FIELDS` ships empty, so the thresholds come from
  LibKa0s-Recipes-1.0 (`min`, `yellow`, `gray`; green their midpoint); naming the four fields there
  makes the client's numbers win. In a linked or guild view no skill is read at all. The library's
  few records with yellow = gray = 0 read as no thresholds, and a `min` above yellow clamps orange to
  yellow. Each read is guarded; an absent one hides its line.
- **Result:**

### P6. The tooltip hook

- **Run:** `/tc probe`, then `/tc diagnostics`.
- **Read:** `TooltipDataProcessor.AddTooltipPostCall`, `GameTooltip`, and the mode the diagnostics
  report names (`processor` or the fallback).
- **The code assumes** `TooltipDataProcessor` may be absent on Forever's tooltip stack
  (`modules/Tooltip.lua`).
- **Safe default:** it falls back to a GameTooltip `OnTooltipSetItem` HookScript (only after
  `HasScript` answers true), reading the item from the tooltip's own `GetItem`. Whichever attaches is
  never removed (neither has an undo), so the body gates on the stand-down.
- **Result:**

### P7. The merchant reads and the one buy

- **Run:** `/tc probe` at a vendor; smoke rows SHOP-2, SHOP-3 and SHOP-7.
- **Read:** `C_MerchantFrame.GetItemInfo`, `GetMerchantItemID`, `GetMerchantItemMaxStack`,
  `BuyMerchantItem`; at a vendor selling a mat in bundles, the stock read and the count bought.
- **The code assumes** (`core/CompatMerchant.lua`) Retail's `C_MerchantFrame.GetItemInfo(index)`
  table (price for a stack of `stackCount`, `numAvailable` -1 for unlimited, `isPurchasable`), and
  `BuyMerchantItem(index, qty)` from the Buy click alone. A bundle item (`stackCount` above 1) is
  assumed sold in whole bundles, as on the Classic merchant, with a limited `numAvailable` counting
  bundles, so the stock reads as `numAvailable * stackCount` items and a buy rounds up to whole
  bundles, capped at whole bundles of `GetMerchantItemMaxStack`; `BuyMerchantItem`'s quantity is
  assumed to count items.
- **Safe default:** if Forever kept the older `GetMerchantItemInfo` instead, no slot reads and
  nothing matches (the window lists every entry "not sold here"). A purchase is never assumed: the
  list lowers only on what the bags show arrived, so a refused buy leaves it listed.
- **Result:**

### P8. World positions

- **Run:** `/tc probe`; smoke row WAY-1.
- **Read:** `C_Map.GetWorldPosFromMapPos`, `C_Map.GetBestMapForUnit`, `C_Map.GetPlayerMapPosition`,
  `CreateVector2D`; WAY-1's arrow on the nearest spot.
- **The code assumes** the waypoint's nearest spot is chosen by
  `C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(x, y))` (the instance id and a world vector)
  against the player's `C_Map.GetBestMapForUnit("player")` and `GetPlayerMapPosition`.
- **Safe default:** without it every spot reads as far (the first spot, no distance).
- **Result:**

### P9. Reagent slots in the live schematic

- **Run:** `/tc probe` with a recipe selected.
- **Read:** `Enum.CraftingReagentType.Basic` and the `Schematic fields` row
  (`C_TradeSkillUI.GetRecipeSchematic`'s field names).
- **The code assumes** (`modules/RecipeFacts.lua`) Retail's schematic shape: `reagentSlotSchematics`,
  each with `reagentType` and `reagents[1].itemID`, Basic slots only.
- **Safe default:** `NS.Compat.BasicReagentType()` answers 1 without the enum; a schematic that does
  not read falls back to LibKa0s-Recipes-1.0's record.
- **Result:**

### P10. Recipe yields

- **Run:** smoke row PROBE-YIELD (craft Heavy Dynamite, spell 3946, several times).
- **Read:** the counts made, or the recipe's in-game yield text.
- **The code assumes** the library's `madeMin` and `madeMax`, from DB2 data (LibKa0s-Recipes says 1
  and 5 for Heavy Dynamite).
- **Safe default:** the tree and the card plan on `madeMin`, so a craft never yields less than
  planned. A disagreement is reported to LibKa0s.
- **Result:**

### P11. The open profession's identity and learned list

- **Run:** `/tc probe` with a profession open, then a linked profession; smoke rows DATA-1 and DATA-2.
- **Read:** `C_TradeSkillUI.GetChildProfessionInfo`, `GetBaseProfessionInfo`, `GetAllRecipeIDs`,
  `GetRecipeInfo`, `IsTradeSkillReady`, `IsTradeSkillLinked`, `IsTradeSkillGuild`,
  `C_Item.GetItemInfoInstant`, `GetProfessions`, and the two events' counts
  (`TRADE_SKILL_LIST_UPDATE`, `TRADE_SKILL_DATA_SOURCE_CHANGED`).
- **The code assumes** (`core/Compat.lua`) Retail's shapes: the learned-recipe cache keys by
  `GetChildProfessionInfo().parentProfessionID`, falling back to `GetBaseProfessionInfo().professionID`,
  expected to match LibKa0s-Recipes-1.0's `skillLine` (164, 186, ...); it reads `GetAllRecipeIDs` and
  `GetRecipeInfo(id).learned`, and refreshes (debounced 0.2 s) on the two events.
- **Safe default:** a linked or guild view is skipped; nothing is read until `IsTradeSkillReady`
  answers true (a missing one would leave the cache empty and every "+N" at 0 with no error, which is
  why it is a probe fact). `GetProfessions` is read by nothing yet: pruning a dropped profession waits
  on knowing which lines it lists here (the skill list carries each profession twice, and First Aid
  exists).
- **Result:**

### P12. Bag counts

- **Run:** `/tc probe`; carry a mat in the bags and another in the bank, then read a recipe's pip.
- **Read:** `C_Item.GetItemCount`; whether `GetItemCount(item, false)` counts the bags alone.
- **The code assumes** `C_Item.GetItemCount(item, false)` is bags only, read after a 0.2 s debounce
  on `BAG_UPDATE_DELAYED`.
- **Safe default:** the read is secret-guarded; a secret or missing answer counts 0.
- **Result:**

### P13. The mats bar's bag scan and chat link

- **Run:** `/tc probe`; smoke rows BAR-5 and BAR-8.
- **Read:** `C_Container.GetContainerNumSlots`, `C_Container.GetContainerItemInfo`,
  `Enum.BagIndex.ReagentBag`, `ChatEdit_InsertLink`, `ChatFrameUtil.InsertLink`.
- **The code assumes** (`core/Compat.lua`) Retail's `GetContainerItemInfo` table (`itemID`,
  `stackCount`) over bags 0..4, plus the reagent bag only when the client defines it (whether one
  exists on WoW Forever is not known). Shift+click links through `C_Item.GetItemInfo`'s link and
  `ChatEdit_InsertLink`, or `ChatFrameUtil.InsertLink` where the client moved it.
- **Safe default:** neither link name is in the kit's client-globals lists, so both are
  existence-checked; with neither, Shift+click links nothing.
- **Result:**

### P14. The mats bar's quality reads

- **Run:** `/tc probe`; smoke row BAR-21.
- **Read:** `C_Item.GetItemQualityByID`, `C_Item.GetItemQualityColor`.
- **The code assumes** (`core/Compat.lua`) slot border Item quality and the flyout's By quality sort
  read `C_Item.GetItemQualityByID` and draw the color from `C_Item.GetItemQualityColor`.
- **Safe default:** each read is existence-checked and secret-guarded, falling back to
  `C_Item.GetItemInfo`'s third answer (cached items only) and the client's `ITEM_QUALITY_COLORS`.
- **Result:**

### P15. The recipe row's right-click menu

- **Run:** right-click a recipe you know in the Professions window's list, then `/tc probe`; smoke
  rows ROWS-20 and ROWS-21.
- **Read:** the `Recipe row menu` line (`hooked, N menus seen`).
- **The code assumes** (`modules/RecipeList.lua`, R9-TC1) the row's menu is built by
  `MenuUtil.CreateContextMenu` with the tag `MENU_PROFESSIONS_RECIPE_LIST_FAVORITE`, as Gethe/wow-ui-source's
  `forever` branch (28a0b34, 1.60.1 build 71427) shows at
  `Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeList.lua:62-65`, opened only for a learned
  recipe in local crafting mode (:63), and that `Menu.ModifyMenu` (`Blizzard_Menu/Menu.lua:2767`)
  runs our callback after the game's entries with the row as the owner.
- **Safe default:** without `Menu.ModifyMenu` nothing is registered (`not hooked`) and the menu is
  the game's alone. `hooked, 0 menus seen` after a right-click means the client's tag differs: the
  menu stays the game's alone, with no error.
- **Result:** owner, 2026-12-16, Forever: `Recipe row menu: hooked, 2 menus seen` after two right-clicks; both entries showed under Set Favorite and both worked. The tag `MENU_PROFESSIONS_RECIPE_LIST_FAVORITE` holds on Forever.

### P16. EllesmereUI's profession restyle

- **Run:** with EllesmereUI installed, open a profession, then `/tc probe`; smoke rows ROWS-22 and
  ROWS-23, CHOOSE-1..8.
- **Read:** the `EllesmereUI profession restyle` line (`on` or `off`), against what the window shows
  (EllesmereUI's recipe icons and its chance column on the rows), and (R9-TC4) the `Profession window
  choice` line: the profile's choice, the row mode (`tradecraft`, `aside`, `bare`), whether EllesmereUI
  is available and its Profession Tabs option as stored now (after a pick, before the reload, it
  differs from the restyle line).
- **The code assumes** (`core/Compat.lua` `EllesmereProfessions`, R9-TC3) the restyle runs exactly
  when EllesmereUIBlizzardSkin is loaded and the gates its
  `Frames/EUI_BlizzardSkin_ProfessionTabs.lua` reads at file scope (:1-35) are open, and that its row
  layout is the vendored file's `DecorateRow` (:564-620): a 14 px icon 2 px right of `SkillUps`, the
  name 4 px past it, a 34 px chance at the row's `RIGHT -4` and a 6 px dot 4 px left of it.
- **Safe default:** anything missing or erroring reads `off`, and the rows keep TradeCraft's own
  layout (the profit at the right, the pip left of the name).
- **Answer (owner, 2026-12-16, Forever, `/tc probe` after a reload):** `EllesmereUI profession restyle: on`
  with the owner's EllesmereUI install. The row layout itself is ROWS-22's to confirm.
- **Result:**
