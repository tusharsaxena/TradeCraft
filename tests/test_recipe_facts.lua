-- tests/test_recipe_facts.lua — NS.RecipeFacts (modules/RecipeFacts.lua): one recipe's reagents and
-- yield, the open profession's live schematic first and LibKa0s-Recipes-1.0 after (the plan's M2).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertNil = T.test, T.assertEqual, T.assertTrue, T.assertNil
local Core = dofile("tests/datacore_env.lua")
local I = Core.IDS

local BASIC, MODIFYING = 1, 0

-- An open profession whose schematic for the potion is `slots`.
local function liveSchematic(m, slots, extra)
    extra = extra or {}
    m.Enum = m.Enum or {}
    m.Enum.CraftingReagentType = { Modifying = MODIFYING, Basic = BASIC, Finishing = 2 }
    m.C_TradeSkillUI = {
        IsTradeSkillReady = function() return true end,
        GetRecipeSchematic = function(id, isRecraft)
            if id ~= I.potion or isRecraft ~= false then return nil end
            return { recipeID = id, name = "Live Fixture Potion", outputItemID = I.potionItem,
                     quantityMin = extra.min or 1, quantityMax = extra.max or 4, reagentSlotSchematics = slots }
        end,
    }
end

local function slot(kind, item, count)
    return { reagentType = kind, quantityRequired = count, reagents = { { itemID = item } } }
end

test("recipe facts: falls back to library", function()
    -- red under: a Get that answers nil with no profession open, or reagents in pairs order
    local c = Core.new(T)
    local f = c.NS.RecipeFacts:Get(I.potion)
    assertTrue(f ~= nil, "the library answers")
    assertEqual(#f.reagents, 2)
    assertEqual(f.reagents[1].item, I.herb, "reagents in item order")
    assertEqual(f.reagents[1].count, 2)
    assertEqual(f.reagents[2].item, I.vial)
    assertEqual(f.reagents[2].count, 1)
    assertEqual(f.made, I.potionItem)
    assertEqual(f.madeMin, 2)
    assertEqual(f.madeMax, 3)
    assertEqual(f.skillLine, 171)
    assertEqual(f.name, "Fixture Potion")
    assertNil(c.NS.RecipeFacts:Get(990999), "an unknown recipe is nil")
    c.fake.restore()
end)

test("recipe facts: live schematic wins", function()
    -- red under: the library read first, or a modifying slot counted as a reagent
    local c = Core.new(T)
    liveSchematic(c.m, { slot(BASIC, I.herb, 3), slot(MODIFYING, I.ore, 1), slot(BASIC, I.vial, 1) })
    c.NS.RecipeFacts:Invalidate()
    local f = c.NS.RecipeFacts:Get(I.potion)
    assertEqual(#f.reagents, 2, "the Basic slots only")
    assertEqual(f.reagents[1].item, I.herb)
    assertEqual(f.reagents[1].count, 3, "the live count, not the library's 2")
    assertEqual(f.madeMin, 1, "the live yield")
    assertEqual(f.madeMax, 4)
    assertEqual(f.name, "Live Fixture Potion")
    assertEqual(f.skillLine, 171, "the skill line still comes from the library")
    c.fake.restore()
end)

test("recipe facts: a live schematic with a secret count, or no Basic slot, falls back", function()
    -- red under: a secret compared, or an empty live answer winning over the library
    local restore = T.kit.installSecretValue()
    local c = Core.new(T)
    liveSchematic(c.m, { slot(BASIC, I.herb, T.secret(3)) })
    c.NS.RecipeFacts:Invalidate()
    local ok, f = pcall(function() return c.NS.RecipeFacts:Get(I.potion) end)
    restore()
    assertTrue(ok, "Get raised on a secret: " .. tostring(f))
    assertEqual(f.reagents[1].count, 2, "the library's count")
    liveSchematic(c.m, { slot(MODIFYING, I.ore, 1) })
    c.NS.RecipeFacts:Invalidate()
    assertEqual(c.NS.RecipeFacts:Get(I.potion).reagents[1].count, 2, "no Basic slot: the library")
    c.fake.restore()
end)

test("recipe facts: the answer is cached until Invalidate, which KNOWN_CHANGED drives", function()
    -- red under: no cache, or a cache the trade-skill refresh does not clear
    local c = Core.new(T)
    local NS = c.NS
    local first = NS.RecipeFacts:Get(I.potion)
    assertTrue(NS.RecipeFacts:Get(I.potion) == first, "the same record while nothing changed")
    NS.bus:SendMessage(NS.MSG.KNOWN_CHANGED, 171)
    assertTrue(NS.RecipeFacts:Get(I.potion) ~= first, "KNOWN_CHANGED clears it")
    c.fake.restore()
end)

test("recipe facts: MakersOf is the library's ByMade", function()
    -- red under: a maker list built some other way
    local c = Core.new(T)
    local makers = c.NS.RecipeFacts:MakersOf(I.bar)
    assertEqual(#makers, 2)
    assertEqual(makers[1], I.smelt)
    assertEqual(makers[2], I.smeltAlt)
    assertEqual(#c.NS.RecipeFacts:MakersOf(I.herb), 0, "a gathered item has no maker")
    c.fake.restore()
end)

test("recipe facts: a live schematic's field names are noted for /tc probe", function()
    -- red under: the live read not recording what the client's schematic carries
    local c = Core.new(T)
    liveSchematic(c.m, { slot(BASIC, I.herb, 3) })
    c.NS.RecipeFacts:Invalidate()
    c.NS.RecipeFacts:Get(I.potion)
    local text = table.concat(c.NS.Probe.Lines(), "\n")
    assertTrue(text:find("outputItemID, quantityMax, quantityMin", 1, true) ~= nil, text)
    c.fake.restore()
end)

test("recipe facts: an answer cached before the window was ready gives way to the live schematic", function()
    -- red under: the library answer kept for the session when the learned set is unchanged (no
    -- KNOWN_CHANGED), or NS.Craft's memo not following the facts
    local c = Core.new(T)
    local NS, m = c.NS, c.m
    m.C_TradeSkillUI = { IsTradeSkillReady = function() return false end }
    c.bags[I.herb], c.bags[I.vial] = 3, 1
    assertEqual(NS.RecipeFacts:Get(I.potion).reagents[1].count, 2, "closed: the library's count")
    assertEqual(NS.Craft:Evaluate(I.potion).state, "full", "2 herbs needed, 3 held")
    local v = NS.RecipeFacts:Version()
    liveSchematic(m, { slot(BASIC, I.herb, 7), slot(BASIC, I.vial, 1) })
    m.C_TradeSkillUI.GetChildProfessionInfo = function() return { parentProfessionID = 171 } end
    m.C_TradeSkillUI.GetAllRecipeIDs = function() return {} end
    m.__fireEvent("TRADE_SKILL_LIST_UPDATE")
    m.__fireTimers()
    assertTrue(NS.RecipeFacts:Version() > v, "the facts version bumped")
    assertEqual(NS.RecipeFacts:Get(I.potion).reagents[1].count, 7, "ready: the live count wins")
    assertEqual(NS.Craft:Evaluate(I.potion).state, "partial", "Craft re-evaluated on the live facts")
    m.__fireEvent("TRADE_SKILL_LIST_UPDATE")
    v = NS.RecipeFacts:Version()
    m.__fireTimers()
    assertEqual(NS.RecipeFacts:Version(), v, "a list update while already ready keeps the cache")
    m.__fireEvent("TRADE_SKILL_DATA_SOURCE_CHANGED")
    m.__fireTimers()
    assertTrue(NS.RecipeFacts:Version() > v, "a data-source change clears it")
    c.fake.restore()
end)

test("recipe facts: a live yield below 1 is clamped to 1", function()
    -- red under: a live quantityMin of 0 passed through (NS.Craft's batches rest on madeMin >= 1)
    local c = Core.new(T)
    liveSchematic(c.m, { slot(BASIC, I.herb, 3) }, { min = 0, max = -2 })
    c.NS.RecipeFacts:Invalidate()
    local f = c.NS.RecipeFacts:Get(I.potion)
    assertEqual(f.madeMin, 1)
    assertEqual(f.madeMax, 1)
    c.fake.restore()
end)
