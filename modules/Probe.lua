local _, NS = ...
-- modules/Probe.lua — `/tc probe` (the plan's M8): what this WoW Forever client offers TradeCraft,
-- written to the debug console (debug-logging-§15), so the facts the plan's conservative defaults hedge on can be read in game
-- (the plan's Global Constraints: "Open recipe" hidden, the Have mats filter dims, the tooltip hook
-- falls back). Read only: it calls nothing it reports on and writes nothing to a Blizzard frame.
--
-- It reports the presence facts and the events seen. Every feature event is counted by the one
-- dispatcher (core/TradeCraft.lua, OnFeatureEvent), whichever module handles it. The selected
-- recipe's schematic field names arrive with the plan's M2 (NS.RecipeFacts), which records them
-- through NS.Probe.Note; a reagent slot's fields with M4 (NS.Probe.NoteSlot).

NS.Probe = NS.Probe or {}
local PR = NS.Probe
local L = NS.L

-- The presence facts, in print order: { label, dotted global path }.
PR.PATHS = {
    { "ProfessionsFrame",                 "ProfessionsFrame" },
    { "C_TradeSkillUI.OpenRecipe",        "C_TradeSkillUI.OpenRecipe" },
    { "C_TradeSkillUI.GetRecipeSchematic", "C_TradeSkillUI.GetRecipeSchematic" },
    { "TooltipDataProcessor",             "TooltipDataProcessor" },
    { "Enum.CraftingReagentType.Basic",   "Enum.CraftingReagentType.Basic" },
    { "RecipeList",                       "ProfessionsFrame.CraftingPage.RecipeList" },
    { "RecipeList.ScrollBox",             "ProfessionsFrame.CraftingPage.RecipeList.ScrollBox" },
    -- The recipe list's pips and the Have mats filter (the plan's M3, modules/RecipeList.lua): the
    -- two hooks it hangs on, the Filter button its chip sits beside, and the data provider a safe
    -- "hide" would have to go through (until it is measured the filter dims).
    { "ScrollUtil.AddInitializedFrameCallback", "ScrollUtil.AddInitializedFrameCallback" },
    { "EventUtil.ContinueOnAddOnLoaded",  "EventUtil.ContinueOnAddOnLoaded" },
    { "RecipeList.FilterDropdown",        "ProfessionsFrame.CraftingPage.RecipeList.FilterDropdown" },
    { "RecipeList.ScrollBox.GetDataProvider", "ProfessionsFrame.CraftingPage.RecipeList.ScrollBox.GetDataProvider" },
    -- The reagent badges (the plan's M4, modules/ReagentBadges.lua): the form and the block the
    -- buttons hang under, the slot pool the badges walk, the two hooks, Auctionator's frame the
    -- buttons move below, and the detail line's map reads. A slot's own fields are not globals; the
    -- first slot the badges paint records them (`Reagent slot fields` below).
    { "SchematicForm",                    "ProfessionsFrame.CraftingPage.SchematicForm" },
    { "SchematicForm.Reagents",           "ProfessionsFrame.CraftingPage.SchematicForm.Reagents" },
    { "SchematicForm.reagentSlotPool",    "ProfessionsFrame.CraftingPage.SchematicForm.reagentSlotPool" },
    { "SchematicForm.Init",               "ProfessionsFrame.CraftingPage.SchematicForm.Init" },
    { "SchematicForm.RegisterCallback",   "ProfessionsFrame.CraftingPage.SchematicForm.RegisterCallback" },
    { "AllocationsModified",              "ProfessionsRecipeSchematicFormMixin.Event.AllocationsModified" },
    { "hooksecurefunc",                   "hooksecurefunc" },
    -- Whether the form's CallbackRegistry can isolate our AllocationsModified callback the way
    -- Retail's does (its TriggerEvent runs callbacks through secureexecuterange); smoke row BADGES-4
    -- confirms no taint follows an allocation change and a craft.
    { "secureexecuterange",               "secureexecuterange" },
    { "AuctionatorCraftingInfoProfessionsFrame", "AuctionatorCraftingInfoProfessionsFrame" },
    { "C_Map.GetBestMapForUnit",          "C_Map.GetBestMapForUnit" },
    { "C_Map.GetMapInfo",                 "C_Map.GetMapInfo" },
    -- The Recipe tree (the plan's M5): the recipe list's selection event, the Alt+click post-hook's
    -- target, and the item-name reads behind the uncached placeholder.
    { "EventRegistry",                    "EventRegistry" },
    { "OnRecipeSelected",                 "ProfessionsRecipeListMixin.Event.OnRecipeSelected" },
    { "HandleModifiedItemClick",          "HandleModifiedItemClick" },
    { "C_Item.GetItemNameByID",           "C_Item.GetItemNameByID" },
    { "C_Item.RequestLoadItemDataByID",   "C_Item.RequestLoadItemDataByID" },
    -- The mats bar (the plan's M6): the bag scan, whether the client has a reagent bag, and the
    -- Shift+click chat link (the item's link and where it goes).
    { "C_Container.GetContainerItemInfo", "C_Container.GetContainerItemInfo" },
    { "Enum.BagIndex.ReagentBag",         "Enum.BagIndex.ReagentBag" },
    { "C_Item.GetItemInfo",               "C_Item.GetItemInfo" },
    { "ChatEdit_InsertLink",              "ChatEdit_InsertLink" },
    { "ChatFrameUtil.InsertLink",         "ChatFrameUtil.InsertLink" },
    -- the extras (the plan's M7): the tooltip hook's fallback, the merchant reads and the one buy,
    -- and the waypoint's world positions
    { "GameTooltip",                      "GameTooltip" },
    { "TooltipDataProcessor.AddTooltipPostCall", "TooltipDataProcessor.AddTooltipPostCall" },
    { "Enum.TooltipDataType.Item",        "Enum.TooltipDataType.Item" },
    { "MerchantFrame",                    "MerchantFrame" },
    { "C_MerchantFrame.GetItemInfo",      "C_MerchantFrame.GetItemInfo" },
    { "GetMerchantItemMaxStack",          "GetMerchantItemMaxStack" },
    { "BuyMerchantItem",                  "BuyMerchantItem" },
    { "C_Map.GetWorldPosFromMapPos",      "C_Map.GetWorldPosFromMapPos" },
    -- the diagnostics report's coexisting-addon read (the plan's M8)
    { "C_AddOns.IsAddOnLoaded",           "C_AddOns.IsAddOnLoaded" },
    -- The data core's reads (the plan's M2, core/Compat.lua).
    { "C_Item.GetItemCount",              "C_Item.GetItemCount" },
    { "C_TradeSkillUI.GetChildProfessionInfo", "C_TradeSkillUI.GetChildProfessionInfo" },
    { "C_TradeSkillUI.GetAllRecipeIDs",   "C_TradeSkillUI.GetAllRecipeIDs" },
    { "C_TradeSkillUI.IsTradeSkillLinked", "C_TradeSkillUI.IsTradeSkillLinked" },
    { "C_TradeSkillUI.IsTradeSkillGuild", "C_TradeSkillUI.IsTradeSkillGuild" },
    { "C_TradeSkillUI.IsTradeSkillReady", "C_TradeSkillUI.IsTradeSkillReady" },
    { "C_TradeSkillUI.GetRecipeInfo",     "C_TradeSkillUI.GetRecipeInfo" },
    { "C_TradeSkillUI.GetBaseProfessionInfo", "C_TradeSkillUI.GetBaseProfessionInfo" },
    { "C_Item.GetItemInfoInstant",        "C_Item.GetItemInfoInstant" },
    -- Not read yet: whether a dropped profession can be pruned from the known cache rests on it
    -- (which lines it lists on WoW Forever, First Aid included).
    { "GetProfessions",                   "GetProfessions" },
}

local seen = {}         -- [event] = count this session
local schematic         -- the selected recipe's schematic field names (the plan's M2)
local slotFields        -- a reagent slot's fields the badges read, by type (the plan's M4)

--- Count one event seen this session (each feature's handler calls it).
--- @param event string
function PR.Seen(event)
    if type(event) == "string" then seen[event] = (seen[event] or 0) + 1 end
end

--- Record the selected recipe's schematic field names (the plan's M2).
--- @param names table a list of strings
function PR.Note(names)
    if type(names) == "table" then schematic = names end
end

--- Record what a reagent slot offers the badges, as "name=type" strings (the plan's M4).
--- @param names table a list of strings
function PR.NoteSlot(names)
    if type(names) == "table" then slotFields = names end
end

--- The report's lines, in order (the suite reads them).
--- @return table
function PR.Lines()
    local out = { L["Probe: what this client offers TradeCraft"] }
    for _, fact in ipairs(PR.PATHS) do
        out[#out + 1] = ("  %s: %s"):format(fact[1], NS.Compat.PathType(fact[2]))
    end
    local fields = schematic and table.concat(schematic, ", ") or L["no recipe selected yet"]
    out[#out + 1] = ("  %s: %s"):format(L["Schematic fields"], fields)
    local slot = slotFields and table.concat(slotFields, ", ") or L["no recipe selected yet"]
    out[#out + 1] = ("  %s: %s"):format(L["Reagent slot fields"], slot)
    local names = {}
    for event, n in pairs(seen) do names[#names + 1] = ("%s x%d"):format(event, n) end
    table.sort(names)
    out[#out + 1] = ("  %s: %s"):format(L["Events seen"], #names > 0 and table.concat(names, ", ") or L["none"])
    return out
end

--- `/tc probe`: write the report to the debug console through D:Report (debug-logging-§15): the
--- console opens if hidden and chat gets one pointer line. Without the library the DebugLogSetup
--- stub's Report streams the lines to chat with no pointer.
--- @return number the lines written
function PR.Run()
    return NS.DebugLog:Report("Probe", "probe", function(out)
        for _, line in ipairs(PR.Lines()) do out(line) end
    end)
end
