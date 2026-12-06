-- tests/test_probe.lua — `/tc probe` (modules/Probe.lua): every fact the plan names is listed, read
-- by presence, and the events seen are counted.
local T = _G.TC_TEST
local test, assertTrue = T.test, T.assertTrue
local loadDegraded = dofile("tests/degraded_env.lua")

test("probe: the report lists every fact the plan names", function()
    local NS = T.enableAddon()
    local text = table.concat(NS.Probe.Lines(), "\n")
    for _, want in ipairs({ "ProfessionsFrame", "C_TradeSkillUI.OpenRecipe", "TooltipDataProcessor",
        "Enum.CraftingReagentType.Basic", "RecipeList", "ScrollUtil.AddInitializedFrameCallback",
        "EventUtil.ContinueOnAddOnLoaded", "RecipeList.FilterDropdown", "RecipeList.ScrollBox.GetDataProvider",
        "SchematicForm", "SchematicForm.reagentSlotPool", "AllocationsModified", "hooksecurefunc",
        "AuctionatorCraftingInfoProfessionsFrame", "C_Map.GetMapInfo",
        NS.L["Schematic fields"], NS.L["Reagent slot fields"], NS.L["Events seen"] }) do
        assertTrue(text:find(want, 1, true) ~= nil, "lists " .. want)
    end
end)

test("probe: a present path reads by its type and an absent one as missing", function()
    local NS = T.enableAddon()
    -- The addon reads a path through `_G`, which the sandbox leaves as the real global table.
    local real = rawget(_G, "C_TradeSkillUI")
    rawset(_G, "C_TradeSkillUI", { OpenRecipe = function() end })
    local text = table.concat(NS.Probe.Lines(), "\n")
    rawset(_G, "C_TradeSkillUI", real)
    assertTrue(text:find("ProfessionsFrame: missing", 1, true) ~= nil, text)
    assertTrue(text:find("C_TradeSkillUI.OpenRecipe: function", 1, true) ~= nil, text)
end)

test("probe: events seen are counted and the schematic fields recorded", function()
    local NS = T.enableAddon()
    NS.Probe.Seen("TRADE_SKILL_SHOW")
    NS.Probe.Seen("TRADE_SKILL_SHOW")
    NS.Probe.Note({ "reagentSlotSchematics", "quantityMin" })
    local text = table.concat(NS.Probe.Lines(), "\n")
    assertTrue(text:find("TRADE_SKILL_SHOW x2", 1, true) ~= nil, text)
    assertTrue(text:find("reagentSlotSchematics, quantityMin", 1, true) ~= nil, text)
end)

test("probe: `/tc probe` writes the report to the debug console with one chat pointer", function()
    local NS, _, m = T.enableAddon()
    local D = NS.DebugLog
    local beforeChat, beforeBuf = #m.__printed(), #D.buffer
    NS.Slash:OnSlash("probe")
    local chat = m.__printed()
    -- debug-logging-§15: the header, the report's lines, then exactly one pointer line in chat.
    local written = #D.buffer - beforeBuf
    assertTrue(written >= #NS.Probe.Lines() + 1, "the report and its header land in the console")
    assertTrue(D:FindLine("ProfessionsFrame: ") ~= nil, "a fact line is in the console")
    assertTrue(#chat - beforeChat == 1, "exactly one chat line, got " .. (#chat - beforeChat))
    assertTrue(chat[#chat]:find("written to the debug console", 1, true) ~= nil, chat[#chat])
end)

test("probe: on a library-absent load the report streams to chat with no pointer", function()
    local NS2, m2 = loadDegraded()
    NS2.addon:OnInitialize()
    local before = #m2.__quiet
    NS2.Probe.Run()
    local chat = m2.__quiet
    assertTrue(#chat - before == #NS2.Probe.Lines(), "one chat line per report line")
    for i = before + 1, #chat do
        assertTrue(not chat[i]:find("written to the debug console", 1, true), "no pointer: " .. chat[i])
    end
end)

test("probe output lists all facts", function()
    -- red under: a probe list missing a fact the plan's M8 names or a hook a later milestone hangs on
    -- (the tooltip's post call and its data type, the coexisting-addon read, the merchant frame the
    -- shopping window docks to)
    local NS = T.enableAddon()
    local text = table.concat(NS.Probe.Lines(), "\n")
    for _, want in ipairs({
        -- the plan's M8 list
        "ProfessionsFrame:", "C_TradeSkillUI.OpenRecipe:", "TooltipDataProcessor:", "Enum.CraftingReagentType.Basic:",
        NS.L["Schematic fields"], "RecipeList.ScrollBox.GetDataProvider:", NS.L["Events seen"],
        -- the hooks and reads M3 to M8 rest on
        "TooltipDataProcessor.AddTooltipPostCall:", "Enum.TooltipDataType.Item:", "GameTooltip:",
        "C_MerchantFrame.GetItemInfo:", "BuyMerchantItem:", "MerchantFrame:", "C_Map.GetWorldPosFromMapPos:",
        "C_AddOns.IsAddOnLoaded:", "C_Container.GetContainerItemInfo:", "OnRecipeSelected:",
        "HandleModifiedItemClick:" }) do
        assertTrue(text:find(want, 1, true) ~= nil, "lists " .. want .. " in:\n" .. text)
    end
end)

test("probe: reports the recipe-info field names, GetProfessionInfoByRecipeID, the profession skill read, GetItemSpell, GetSpellDescription, ContinueOnSpellLoad and Auctionator.API.v1", function()
    -- red under: a card read (v0.2.0's M5) the probe cannot tell present from absent in game
    local NS, _, m = T.enableAddon()
    local text = table.concat(NS.Probe.Lines(), "\n")
    for _, want in ipairs({ "C_TradeSkillUI.GetProfessionInfoByRecipeID:", "C_Item.GetItemSpell:",
        "C_Spell.GetSpellDescription:", "ContinueOnSpellLoad:", "Auctionator.API.v1:",
        "LootHistory.API.v1:", "Syndicator.API:",
        NS.L["Recipe info fields"] .. ": " .. NS.L["no recipe selected yet"],
        NS.L["Profession skill"] .. ": " .. NS.L["no recipe selected yet"] }) do
        assertTrue(text:find(want, 1, true) ~= nil, "lists " .. want .. " in:\n" .. text)
    end
    -- a selected recipe: every field of its info, and the skill read for it
    m.C_TradeSkillUI = { GetRecipeInfo = function() return { learned = true, name = "Fixture", skillLineAbilityID = 7 } end,
        GetChildProfessionInfo = function() return { parentProfessionID = 164, skillLevel = 42 } end }
    NS.RecipeTree.Current = function() return 990304 end
    text = table.concat(NS.Probe.Lines(), "\n")
    assertTrue(text:find(NS.L["Recipe info fields"] .. ": learned=boolean, name=string, skillLineAbilityID=number", 1, true) ~= nil, text)
    assertTrue(text:find(NS.L["Profession skill"] .. ": ", 1, true) ~= nil, text)
end)

test("probe: the dispatcher counts every feature event, whichever module handles it", function()
    -- red under: events counted only by the handlers that remember to call NS.Probe.Seen (the
    -- merchant's, the zone's and the tracker's item-data handlers did not)
    local NS, _, m = T.enableAddon()
    m.__fireEvent("MERCHANT_CLOSED")
    m.__fireEvent("ZONE_CHANGED_NEW_AREA")
    m.__fireEvent("ZONE_CHANGED_NEW_AREA")
    m.__fireEvent("BAG_UPDATE_DELAYED")
    local text = table.concat(NS.Probe.Lines(), "\n")
    assertTrue(text:find("MERCHANT_CLOSED x1", 1, true) ~= nil, text)
    assertTrue(text:find("ZONE_CHANGED_NEW_AREA x2", 1, true) ~= nil, text)
    assertTrue(text:find("BAG_UPDATE_DELAYED x1", 1, true) ~= nil, "counted once, not by the handler too: " .. text)
end)
