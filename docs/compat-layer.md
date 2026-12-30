# Compat layer — Ka0s TradeCraft

Every client call this addon makes outside LibKa0s's majors goes through `NS.Compat`, the compat
family (compat): `core/Compat.lua`, its root, and `core/CompatMerchant.lua`, the merchant file
(`MerchantOpen`, `MerchantNumItems`, `MerchantItemID`, `MerchantItem`, `Money` and
`BuyMerchantItem`), split out on 2026-12-07 when the family passed layout-§1's 1000-line on-notice
line. Every other member below is the root's. ForeverDB's reads are LibKa0s-ForeverDB-1.0's and the recipe data
LibKa0s-Recipes-1.0's; neither is repeated here.

## The rules

- Globals are read bare at call time, never cached at file load.
- A value that may be a 12.0 secret meets nothing but `Compat.IsSecret` first (the library's
  answer, else one `issecretvalue` rung: "the library is absent" is not "the client has no secrets").
- A missing API answers its documented absent value and never raises.
- WoW Forever only (clients-§9): nothing branches on the client. A read the kit's Forever API set
  does not list keeps a second rung where one exists, and `docs/forever-quirks.md` marks it assumed
  until probed.

## Members

| Member | Reads | Absent answer |
|---|---|---|
| `IsSecret(v)` | LibKa0s-Compat-1.0's `IsSecret`, else `issecretvalue` | `false` |
| `InCombatLockdown()` | `InCombatLockdown` | `false` |
| `AddOnLoaded(name)` | `C_AddOns.IsAddOnLoaded`, pcall- and secret-guarded (the diagnostics report's coexisting addons) | `false` |
| `ItemIcon(itemID)` | `C_Item.GetItemIconByID` (no item cache needed), secret-guarded | `nil` |
| `PathType(path)` | a dotted global path, by type, for `/tc probe` and the diagnostics; calls nothing | `"missing"` |
| `PlainNumber(v)` | `v` itself when it is a plain number (not secret) | `nil` |
| `PlainBool(v)` | `v` itself when it is a plain `true`; a secret is never compared | `false` |
| `TextWidth(fs, bounded)` | `fs:GetUnboundedStringWidth()` (`GetStringWidth` with `bounded`) under pcall, a plain number only: a string drawn in a tooltip measures secret while execution is tainted (the recipe tip's skill bar, 2026-12-11); every text measurement goes through it | `nil` |
| `TextHeight(fs)` | `fs:GetStringHeight()` under pcall, a plain number only | `nil` |
| `ItemCount(itemID)` | `C_Item.GetItemCount(item, false)`: the bags, not the bank; secret-guarded | `0` |
| `ItemClass(itemID)` | `C_Item.GetItemInfoInstant`'s classID and subclassID (no item cache needed); secret-guarded | `nil, nil` |
| `ItemQuality(itemID)` | `C_Item.GetItemQualityByID`, else `C_Item.GetItemInfo`'s third answer, secret-guarded (the mats bar's flyout sort and slot border) | `nil` (uncached too) |
| `QualityColor(q)` | `C_Item.GetItemQualityColor(q)`, else the client's `ITEM_QUALITY_COLORS[q]`, as r, g, b | `nil` |
| `TradeSkillReady()` | `C_TradeSkillUI.IsTradeSkillReady` | `false` |
| `TradeSkillForeign()` | `C_TradeSkillUI.IsTradeSkillLinked` or `IsTradeSkillGuild` | `false` |
| `OpenProfessionParent()` | `C_TradeSkillUI.GetChildProfessionInfo().parentProfessionID`, else `GetBaseProfessionInfo().professionID`; secret-guarded | `nil` |
| `AllRecipeIDs()` | `C_TradeSkillUI.GetAllRecipeIDs` | `{}` |
| `RecipeLearned(recipeID)` | `C_TradeSkillUI.GetRecipeInfo(id).learned` | `false` |
| `RecipeSchematic(recipeID)` | `C_TradeSkillUI.GetRecipeSchematic(id, false)` | `nil` |
| `BasicReagentType()` | `Enum.CraftingReagentType.Basic` | `1` |
| `RecipeListFrame()` | `ProfessionsFrame.CraftingPage.RecipeList`, field by field | `nil` |
| `AddRowInitializer(box, fn, owner)` | `ScrollUtil.AddInitializedFrameCallback` | `false` |
| `RemoveRowInitializer(box, owner)` | `box:UnregisterCallback(ScrollBoxListMixin.Event.OnInitializedFrame, owner)`, pcall-guarded (the stand-down's undo of `AddRowInitializer`) | `false` |
| `ContinueOnAddOnLoaded(addon, fn)` | `EventUtil.ContinueOnAddOnLoaded` | `false` |
| `Field(frame, key)` | `frame[key]`, pcall-guarded (a raising read is treated as forbidden) | `nil` |
| `Call(frame, method)` | `frame:method()`, the method read through `Field`, pcall-guarded; its first answer | `nil` |
| `Shown(frame)` | `Call(frame, "IsShown") == true` | `false` |
| `Forbidden(frame)` | `frame:IsForbidden()`, pcall-guarded; a raise counts as forbidden | `false` |
| `SchematicForm()` | `ProfessionsFrame.CraftingPage.SchematicForm`, field by field; nil while forbidden | `nil` |
| `PostHook(obj, method, fn)` | `hooksecurefunc(obj, method, fn)` | `false` |
| `OnAllocationsModified(form, fn, owner)` | `form:RegisterCallback(ProfessionsRecipeSchematicFormMixin.Event.AllocationsModified, fn, owner)`, pcall-guarded | `false` |
| `OffAllocationsModified(form, owner)` | `form:UnregisterCallback(ProfessionsRecipeSchematicFormMixin.Event.AllocationsModified, owner)`, pcall-guarded (the stand-down's undo of `OnAllocationsModified`) | `false` |
| `AuctionatorCraftFrame()` | `AuctionatorCraftingInfoProfessionsFrame` (read, never written) | `nil` |
| `ItemName(itemID)` | `C_Item.GetItemNameByID` (never waits), secret-guarded; nil for an uncached item | `nil` |
| `RequestItem(itemID)` | `C_Item.RequestLoadItemDataByID`; `ITEM_DATA_LOAD_RESULT` answers | no-op |
| `ItemFromLink(link)` | the item id an item link names (`\|Hitem:<id>:`), secret-guarded | `nil` |
| `Modifiers()` | `IsAltKeyDown`, `IsShiftKeyDown`, `IsControlKeyDown` as plain booleans | `false, false, false` |
| `PostHookGlobal(name, fn)` | `hooksecurefunc(name, fn)`, pcall-guarded (the Alt+click post-hook on `HandleModifiedItemClick`) | `false` |
| `RegisterCallback(event, fn, owner)` / `UnregisterCallback(event, owner)` | `EventRegistry:RegisterCallback` / `UnregisterCallback`, pcall-guarded (the docked tree's `OnRecipeSelected`) | `false` / no-op |
| `ProfessionsFrame()` | `ProfessionsFrame`; nil while forbidden | `nil` |
| `RightEdgeTabs(pf, skip)` | how far past ProfessionsFrame's right edge other addons' shown side tabs reach (children starting within 8 px of the edge), every read pcall- and secret-guarded | `0` |
| `EdgeColumn(pf, skip, maxSize)` | the side tabs on ProfessionsFrame's right edge (round 4, the side button's slot): every shown child of the window or of UIParent at most `maxSize` px each way that starts on the edge and hangs within the window's height (`EDGE_SLACK` px either way, 2026-12-13), as `{ x, y, w, h }`, top first; pcall- and secret-guarded | `{}` |
| `MerchantOpen()` | `MerchantFrame` shown and not forbidden | `false` |
| `PlayerFaction()` | `UnitFactionGroup("player")` as ForeverDB writes a faction: `"A"` or `"H"`; secret-guarded, nil for a neutral character (TradeCraft#8: the other faction's trainers) | `nil` |
| `PlayerMap()` | `C_Map.GetBestMapForUnit("player")`, secret-guarded | `nil` |
| `PlayerMapPosition(uiMapID)` | `C_Map.GetPlayerMapPosition(id, "player"):GetXY()`, pcall- and secret-guarded | `nil` |
| `MapName(uiMapID)` | `C_Map.GetMapInfo(id).name`, secret-guarded | `nil` |
| `BagItems()` | `C_Container.GetContainerNumSlots` / `GetContainerItemInfo` over bags 0..4 and `Enum.BagIndex.ReagentBag` when defined: item id -> count, stacks summed; secret-guarded per slot | `{}` |
| `ItemLink(itemID)` | `C_Item.GetItemInfo(id)`'s link (needs the item cached), secret-guarded | `nil` |
| `InsertLink(link)` | `ChatFrameUtil.InsertLink`, else `ChatEdit_InsertLink` | `false` |
| `AuctionHouseOpen()` | `AuctionHouseFrame`, else the legacy `AuctionFrame`, visible (a Shift-click searches the auction house in place of a chat link, `NS.TreeNav.LinkItem`) | `false` |
| `AuctionSearch(name)` | writes `name` into the open auction house's search box and starts its search: `AuctionHouseFrame.SearchBar` with `StartSearch`, else the legacy `BrowseName` with `AuctionFrameBrowse_Search`, each start under pcall | `false` (no search box on screen, or no name) |
| `MapWorldPos(uiMapID, x, y)` | `C_Map.GetWorldPosFromMapPos(id, CreateVector2D(x, y))`: instance, world x, world y; pcall- and secret-guarded | `nil` |
| `PlayerWorldPos()` | `PlayerMap`, `PlayerMapPosition`, then `MapWorldPos` | `nil` |
| `MerchantNumItems()` | `GetMerchantNumItems` | `0` |
| `MerchantItemID(index)` | `GetMerchantItemID` | `nil` |
| `MerchantItem(index)` | `C_MerchantFrame.GetItemInfo` with `GetMerchantItemMaxStack`: `{ itemID, price (per item), stack (bundle size), available (items; -1 unlimited), maxStack, purchasable }` | `nil` |
| `Money()` | `GetMoney`, secret-guarded | `nil` |
| `CoinText(copper)` | `C_CurrencyInfo.GetCoinTextureString`, else the global `GetCoinTextureString`, under pcall: a non-empty plain string with the coin icons (`NS.Format.Coins`: the recipe card's prices, the window redo's R2, and the reagent badges' prices, TC-5) | `nil` (`NS.Format.Coins` writes `NS.Format.Money`) |
| `BuyMerchantItem(index, qty)` | `BuyMerchantItem`; the shopping window's Buy click is its one caller | `false` |
| `FrameTime()` | `GetTime`, pcall- and secret-guarded (the Recipe tree's Escape rule, v0.2.0's M2) | `nil` |
| `MouseFocusWithin(frame)` | `GetMouseFoci` (both clients), pcall-guarded, its topmost frame walked up its parents: is the focus `frame` or its child (the recipe row's hover poll, the TC-37 review) | `nil` (the caller falls back on its rect read) |
| `FrameStrata(frame)` | `frame:GetFrameStrata()` through `Call`, secret-guarded, one of the eight names (the docked Recipe tree takes ProfessionsFrame's, v0.2.0's M2) | `"MEDIUM"` |
| `CanOpenRecipe()` | whether `C_TradeSkillUI.OpenRecipe` is a function (the row menu's Show in Professions, v0.2.0's M4) | `false` |
| `OpenRecipe(recipeID)` | `C_TradeSkillUI.OpenRecipe(id)` under pcall, never in combat; the row menu's Show in Professions is its one caller | `false` |
| `RecipeSkillThresholds(recipeID)` | `C_TradeSkillUI.GetRecipeInfo`'s four fields named in `C.SKILL_THRESHOLD_FIELDS` (all plain numbers, source `"client"`; the table ships empty until the probe names them), else LibKa0s-Recipes-1.0's `min` / `yellow` / `gray` with green the record's own or `floor((yellow + gray) / 2)` (source `"recipes"`; yellow or gray at 0 or below is no record, and orange is clamped to yellow); a partial or secret client answer counts as absent | `nil` |
| `RecipeInfoFields(recipeID)` | every field of `C_TradeSkillUI.GetRecipeInfo(id)` as sorted `name=type` strings (a secret value reads `secret`); `/tc probe`'s row | `{}` |
| `ProfessionSkill(recipeID)` | `C_TradeSkillUI.GetProfessionInfoByRecipeID(id).skillLevel` under pcall where present; else the open profession's `skillLevel` (`GetChildProfessionInfo`, then `GetBaseProfessionInfo`) only when the recipe's LibKa0s-Recipes-1.0 skill line is the open one (`OpenProfessionParent`); secret-guarded; a skill of 0 is none, and a linked or guild view (`TradeSkillForeign`) reads none | `nil` |
| `ProfessionName(recipeID, skillLine)` | `C_TradeSkillUI.GetProfessionInfoByRecipeID(id).professionName`, else `C_TradeSkillUI.GetTradeSkillDisplayName(skillLine)`, each under pcall and secret-guarded (the *Ready to craft* card and the Taught by section) | `nil` |
| `ItemUseText(itemID)` | `C_Item.GetItemSpell(id)`'s spell id, then `C_Spell.GetSpellDescription(spellID)`, both under pcall: a non-empty plain string, then the spell id (so a caller can wait on a description still loading; no module calls it since round 5c dropped the card's Use section) | `nil` (and the spell id when only the text is missing; nothing without `GetSpellDescription`) |
| `ItemSellPrice(itemID)` | `C_Item.GetItemInfo(id)`'s 11th answer under pcall (copper; 0 for an item no vendor buys), secret-guarded | `nil` (uncached too) |
| `LootHistoryAPI()` | Ka0s Loot History's public API v1 (`LootHistory.API.v1`, with `ItemCount`) while its `IsAvailable()` answers true (`NS.Holdings`, issues #1 and #3) | `nil` |
| `SyndicatorAPI()` | `Syndicator.API` (with `GetInventoryInfoByItemID`) while its `IsReady()` answers true, and `Syndicator.CallbackRegistry` | `nil` |
| `AuctionatorLoaded()` | whether `Auctionator.API.v1.GetAuctionPriceByItemID` is a function (Search Master's `core/CompatSearch.lua` shape) | `false` |
| `AuctionPrice(itemID)` | `Auctionator.API.v1.GetAuctionPriceByItemID(C.PRICES.AUCTION_CALLER, id)` under pcall, a positive plain number only; read, never stored | `nil` |
| `SetGradient(tex, orientation, top, bottom)` | `tex:SetGradient` with two `CreateColor` colors, else `SetGradientAlpha` with the eight numbers, under pcall (the skill bar's gloss, round 3 R1); answers whether one drew | `false` |
| `Triangle(tex, dir)` | `tex:SetVertexOffset` on two corners, cutting the texture into a triangle pointing `"UP"` or `"DOWN"`, under pcall; else the declared `chevron-up` / `chevron-down` art, square | `false` (the art drawn) |
| `SpellIcon(spellID)` | `C_Spell.GetSpellTexture` under pcall, secret-guarded (the recipe card's header for an enchant, which makes no item) | `nil` |
| `ModifyMenu(tag, fn)` | `Menu.ModifyMenu(tag, fn)` under pcall: `fn(owner, rootDescription)` runs after the game's own entries of every menu with that tag (the recipe row's Add to shopping list and Add to tracker, R9-TC1); additive, so it is called once | `false` |
| `EllesmereProfessionsAvailable()` | whether EllesmereUI could restyle the profession window (R9-TC4): `EllesmereUI` a table and `EUI_CLIENT_BLOCKED` not true, the EllesmereUIBlizzardSkin addon loaded (`AddOnLoaded`), `EllesmereUIDB.reskinProfessions` not false, and neither `EllesmereUI.PadGamepadUI()` nor `BlizzWindowSkinsKilled()` holding it back (each pcall'd; an error or a secret answer counts as held back); live reads, no writes | `false` |
| `EllesmereTabs()` | EllesmereUI's Profession Tabs option as stored (`EllesmereUIDB.professionTabs`: nil or true on, false off; account-wide, read by EllesmereUI when it loads) | `true` |
| `SetEllesmereTabs(on)` | writes `EllesmereUIDB.professionTabs` (off stores false, on clears the key), the one write TradeCraft makes to another addon's SavedVariables, made only from the profile's choice; answers whether it changed | `false` |
| `CaptureEllesmere()` | once a session, at login before the profile's choice is written back: whether EllesmereUI's restyle runs (`EllesmereProfessionsAvailable()` and `EllesmereTabs()`) | `false` |
| `EllesmereProfessions()` | that session reading (R9-TC3, R9-TC4), taken now if login has not run | `false` |
| `ReloadUI()` | `ReloadUI`, for the Profession Tabs change; answers whether it ran | `false` |

The table runs in the order the reads arrived: the data core's (the plan's M2) from `PlainNumber`
to `BasicReagentType`, the recipe list's (M3), the reagent badges' and their pcall-guarded field
reads (M4), the Recipe tree's (M5, from `ItemName` to `MerchantOpen`), the map reads, the mats bar's
(M6, `BagItems` to `InsertLink`), the extras' (M7: world positions, the merchant, the money) and
v0.2.0's (the Recipe tree's frame time and strata, M2; Show in Professions, M4; the recipe card's
thresholds, skill, Use text, sell price and Auctionator price, M5), then the bank and alt counts'
two data addons, round 3's paint reads (the gradient, the triangle, the spell icon) and round 9's
(the recipe row's menu hook, EllesmereUI's profession restyle reads and its one write, the reload). `PlainBool`,
the text measures, the auction house's search box, the profession's name, the quality reads and `EdgeColumn` sit beside their kin.
`MapWorldPos` and `PlayerWorldPos` repeat LibKa0s-WaypointArrow-1.0's own reads so the waypoint stub
(library absent) still picks a spot. The trade-skill and merchant reads are Retail's shapes, assumed
on WoW Forever until `/tc probe` reads them ([forever-quirks.md](forever-quirks.md)); each answers its
absent value when the API is missing.
