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
    { "OnInitializedFrame",               "ScrollBoxListMixin.Event.OnInitializedFrame" },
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
    { "SchematicForm.UnregisterCallback", "ProfessionsFrame.CraftingPage.SchematicForm.UnregisterCallback" },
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
    -- the Look tab's quality reads (the window redo's R5): the slot edge by quality and the quality sort
    { "C_Item.GetItemQualityByID",        "C_Item.GetItemQualityByID" },
    { "C_Item.GetItemQualityColor",       "C_Item.GetItemQualityColor" },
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
    -- The recipe card (v0.2.0's M5): the player's skill in a recipe's own profession, the Use text and
    -- its late load, and Auctionator's price read. The recipe-info field names (where the client's skill
    -- thresholds would be) and the skill read for the selected recipe follow as their own rows.
    { "C_TradeSkillUI.GetProfessionInfoByRecipeID", "C_TradeSkillUI.GetProfessionInfoByRecipeID" },
    { "C_Item.GetItemSpell",              "C_Item.GetItemSpell" },
    { "C_Spell.GetSpellDescription",      "C_Spell.GetSpellDescription" },
    { "Spell.CreateFromSpellID",          "Spell.CreateFromSpellID" },
    { "ContinueOnSpellLoad",              "SpellMixin.ContinueOnSpellLoad" },
    { "Auctionator.API.v1",               "Auctionator.API.v1" },
    -- The bank and alt counts' data addons (TradeCraft #1, #3; modules/Holdings.lua), in its order.
    { "LootHistory.API.v1",               "LootHistory.API.v1" },
    { "Syndicator.API",                   "Syndicator.API" },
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

--- The selected recipe's rows (v0.2.0's M5): every field of its recipe info (smoke CARD-1 reads where
--- the client's skill thresholds would be) and the player's skill as Compat.ProfessionSkill reads it.
--- @return table
function PR.RecipeRows()
    local id = NS.RecipeTree and NS.RecipeTree.Current and NS.RecipeTree.Current()
    if type(id) ~= "number" then
        return { ("  %s: %s"):format(L["Recipe info fields"], L["no recipe selected yet"]),
                 ("  %s: %s"):format(L["Profession skill"], L["no recipe selected yet"]) }
    end
    local fields = NS.Compat.RecipeInfoFields(id)
    local skill = NS.Compat.ProfessionSkill(id)
    return { ("  %s: %s"):format(L["Recipe info fields"], #fields > 0 and table.concat(fields, ", ") or L["none"]),
             ("  %s: %s"):format(L["Profession skill"], skill and tostring(skill) or L["unreadable"]) }
end

-- The recipe row's hover poll (TC-37): whether its OnUpdate is armed, and the recipe under the pointer.
local function hoverPoll()
    local RL = NS.RecipeList
    if not (RL and type(RL.HoverState) == "function") then return "missing" end
    local armed, id = RL.HoverState()
    return L["%s, hovered recipe %s"]:format(armed and L["armed"] or L["stopped"], id and tostring(id) or L["none"])
end

-- The recipe row's right-click entries (R9-TC1, forever-probes P15): whether Menu.ModifyMenu took
-- the callback, and how many recipe row menus it has seen (0 after a right-click: the tag is wrong).
local function rowMenu()
    local RL = NS.RecipeList
    if not (RL and type(RL.MenuState) == "function") then return "missing" end
    local hooked, n = RL.MenuState()
    return L["%s, %d menus seen"]:format(hooked and L["hooked"] or L["not hooked"], n)
end

-- R9-TC4: the profile's window choice, rows mode, EllesmereUI availability and Profession Tabs option.
local function professionChoice()
    local PC = NS.ProfessionChoice
    return L["%s, rows %s, EllesmereUI available %s, Profession Tabs %s"]:format(
        PC and PC.Owner() or "missing", PC and PC.RowMode() or "missing",
        NS.Compat.EllesmereProfessionsAvailable() and L["yes"] or L["no"],
        NS.Compat.EllesmereTabs() and L["on"] or L["off"])
end

-- The events seen so far, "EVENT xN" sorted, or "none".
local function eventsSeen()
    local names = {}
    for event, n in pairs(seen) do names[#names + 1] = ("%s x%d"):format(event, n) end
    table.sort(names)
    return #names > 0 and table.concat(names, ", ") or L["none"]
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
    for _, row in ipairs(PR.RecipeRows()) do out[#out + 1] = row end
    out[#out + 1] = ("  %s: %s"):format(L["Recipe row hover poll"], hoverPoll())
    out[#out + 1] = ("  %s: %s"):format(L["Recipe row menu"], rowMenu())
    -- R9-TC3 (forever-probes P16): whether the recipe rows step aside for EllesmereUI's restyle.
    out[#out + 1] = ("  %s: %s"):format(L["EllesmereUI profession restyle"],
        NS.Compat.EllesmereProfessions() and L["on"] or L["off"])
    -- R9-TC4 (forever-probes P16): the profile's choice, whether EllesmereUI could restyle the window
    -- and its Profession Tabs option as stored now (a change waits for a reload).
    out[#out + 1] = ("  %s: %s"):format(L["Profession window choice"], professionChoice())
    out[#out + 1] = ("  %s: %s"):format(L["Events seen"], eventsSeen())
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
