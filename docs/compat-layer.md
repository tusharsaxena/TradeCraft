# Compat layer — Ka0s TradeCraft

Every client call this addon makes outside LibKa0s's majors goes through `NS.Compat`
(`core/Compat.lua`, compat). ForeverDB's reads are LibKa0s-ForeverDB-1.0's and the recipe data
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
| `ItemCount(itemID)` | `C_Item.GetItemCount(item, false)`: the bags, not the bank; secret-guarded | `0` |
| `ItemClass(itemID)` | `C_Item.GetItemInfoInstant`'s classID and subclassID (no item cache needed); secret-guarded | `nil, nil` |
| `TradeSkillReady()` | `C_TradeSkillUI.IsTradeSkillReady` | `false` |
| `TradeSkillForeign()` | `C_TradeSkillUI.IsTradeSkillLinked` or `IsTradeSkillGuild` | `false` |
| `OpenProfessionParent()` | `C_TradeSkillUI.GetChildProfessionInfo().parentProfessionID`, else `GetBaseProfessionInfo().professionID`; secret-guarded | `nil` |
| `AllRecipeIDs()` | `C_TradeSkillUI.GetAllRecipeIDs` | `{}` |
| `RecipeLearned(recipeID)` | `C_TradeSkillUI.GetRecipeInfo(id).learned` | `false` |
| `RecipeSchematic(recipeID)` | `C_TradeSkillUI.GetRecipeSchematic(id, false)` | `nil` |
| `BasicReagentType()` | `Enum.CraftingReagentType.Basic` | `1` |
| `RecipeListFrame()` | `ProfessionsFrame.CraftingPage.RecipeList`, field by field | `nil` |
| `AddRowInitializer(box, fn, owner)` | `ScrollUtil.AddInitializedFrameCallback` | `false` |
| `ContinueOnAddOnLoaded(addon, fn)` | `EventUtil.ContinueOnAddOnLoaded` | `false` |
| `Field(frame, key)` | `frame[key]`, pcall-guarded (a raising read is treated as forbidden) | `nil` |
| `Forbidden(frame)` | `frame:IsForbidden()`, pcall-guarded; a raise counts as forbidden | `false` |
| `SchematicForm()` | `ProfessionsFrame.CraftingPage.SchematicForm`, field by field; nil while forbidden | `nil` |
| `PostHook(obj, method, fn)` | `hooksecurefunc(obj, method, fn)` | `false` |
| `OnAllocationsModified(form, fn, owner)` | `form:RegisterCallback(ProfessionsRecipeSchematicFormMixin.Event.AllocationsModified, fn, owner)`, pcall-guarded | `false` |
| `AuctionatorCraftFrame()` | `AuctionatorCraftingInfoProfessionsFrame` (read, never written) | `nil` |
| `PlayerMap()` | `C_Map.GetBestMapForUnit("player")`, secret-guarded | `nil` |
| `PlayerMapPosition(uiMapID)` | `C_Map.GetPlayerMapPosition(id, "player"):GetXY()`, pcall- and secret-guarded | `nil` |
| `MapName(uiMapID)` | `C_Map.GetMapInfo(id).name`, secret-guarded | `nil` |
| `BagItems()` | `C_Container.GetContainerNumSlots` / `GetContainerItemInfo` over bags 0..4 and `Enum.BagIndex.ReagentBag` when defined: item id -> count, stacks summed; secret-guarded per slot | `{}` |
| `ItemLink(itemID)` | `C_Item.GetItemInfo(id)`'s link (needs the item cached), secret-guarded | `nil` |
| `InsertLink(link)` | `ChatFrameUtil.InsertLink`, else `ChatEdit_InsertLink` | `false` |

The data core's reads (the plan's M2) are the rows from `PlainNumber` to `BasicReagentType`; the
recipe list's (M3) the next three; the reagent badges' (M4) the rest down to `MapName`, and the
mats bar's (M6) the last three. The Mats tree's reads (M5: item names, links, modifiers, the global
post-hook, EventRegistry callbacks, ProfessionsFrame) sit in `core/Compat.lua` too. The trade-skill reads
are Retail's `C_TradeSkillUI` shapes, assumed on WoW Forever until `/tc probe` reads them
([forever-quirks.md](forever-quirks.md)); each answers its absent value when the API is missing.
