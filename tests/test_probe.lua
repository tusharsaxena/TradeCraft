-- tests/test_probe.lua — `/tc probe` (modules/Probe.lua): every fact the plan names is listed, read
-- by presence, and the events seen are counted.
local T = _G.TC_TEST
local test, assertTrue = T.test, T.assertTrue

test("probe: the report lists every fact the plan names", function()
    local NS = T.enableAddon()
    local text = table.concat(NS.Probe.Lines(), "\n")
    for _, want in ipairs({ "ProfessionsFrame", "C_TradeSkillUI.OpenRecipe", "TooltipDataProcessor",
        "Enum.CraftingReagentType.Basic", "RecipeList", NS.L["Schematic fields"], NS.L["Events seen"] }) do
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

test("probe: `/tc probe` prints the report", function()
    local NS, _, m = T.enableAddon()
    local before = #m.__printed()
    NS.Slash:OnSlash("probe")
    assertTrue(#m.__printed() - before >= #NS.Probe.PATHS, "one line per fact at least")
end)
