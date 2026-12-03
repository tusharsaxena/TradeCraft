-- tests/test_known.lua — NS.Known (modules/Known.lua): the per-character learned-recipe cache, keyed
-- by the parent skill line, refreshed by the trade-skill events, never written from a linked or
-- guild view (the plan's M2; Review Focus 4's data half).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")

local PARENT, CHILD = 164, 990164
local R1, R2, R3 = 990901, 990902, 990903

-- A trade-skill API showing one open profession: `learned` lists the learned recipe ids.
local function openProfession(m, learned, flags)
    flags = flags or {}
    local set = {}
    for _, id in ipairs(learned) do set[id] = true end
    m.C_TradeSkillUI = {
        IsTradeSkillReady  = function() return flags.ready ~= false end,
        IsTradeSkillLinked = function() return flags.linked == true end,
        IsTradeSkillGuild  = function() return flags.guild == true end,
        GetChildProfessionInfo = function() return { professionID = CHILD, parentProfessionID = PARENT } end,
        GetBaseProfessionInfo  = function() return { professionID = PARENT } end,
        GetAllRecipeIDs = function() return { R1, R2, R3 } end,
        GetRecipeInfo   = function(id) return { recipeID = id, learned = set[id] == true } end,
    }
end

local function knownMessages(NS, fn)
    local target, got = NS.NewBusTarget(), {}
    target:RegisterMessage(NS.MSG.KNOWN_CHANGED, function(_, parent) got[#got + 1] = parent end)
    fn()
    target:UnregisterAllMessages()
    return got
end

test("known: keyed by parent skill line", function()
    -- red under: keyed by the child line, or unlearned recipes recorded
    local c = Core.new(T)
    local NS = c.NS
    openProfession(c.m, { R1, R2 })
    local sent = knownMessages(NS, function() NS.Known:Refresh() end)
    local store = NS.db.char.known
    assertTrue(store[PARENT] ~= nil, "db.char.known[parentSkillLineID]")
    assertTrue(store[CHILD] == nil, "nothing under the child line")
    assertTrue(store[PARENT][R1] and store[PARENT][R2], "the learned recipes are recorded")
    assertTrue(store[PARENT][R3] == nil, "an unlearned recipe is not")
    assertTrue(NS.Known:IsKnown(R1))
    assertFalse(NS.Known:IsKnown(R3))
    assertEqual(table.concat(NS.Known:Professions(), ","), tostring(PARENT))
    assertEqual(#sent, 1, "one KNOWN_CHANGED")
    assertEqual(sent[1], PARENT, "its payload is the parent line")
    c.fake.restore()
end)

test("known: linked view skipped", function()
    -- red under: a refresh that writes another player's recipes into this character's cache
    local c = Core.new(T)
    local NS = c.NS
    openProfession(c.m, { R1 }, { linked = true })
    local sent = knownMessages(NS, function() NS.Known:Refresh() end)
    assertTrue(next(NS.db.char.known) == nil, "nothing written from a linked view")
    assertEqual(#sent, 0)
    openProfession(c.m, { R1 }, { guild = true })
    NS.Known:Refresh()
    assertTrue(next(NS.db.char.known) == nil, "nothing written from a guild view")
    openProfession(c.m, { R1 }, { ready = false })
    NS.Known:Refresh()
    assertTrue(next(NS.db.char.known) == nil, "nothing written before the list is ready")
    c.fake.restore()
end)

test("known: a refresh replaces the profession's set, and an unchanged one sends nothing", function()
    -- red under: a merge that keeps a recipe the list no longer has, or a message per refresh
    local c = Core.new(T)
    local NS = c.NS
    openProfession(c.m, { R1, R2 })
    NS.Known:Refresh()
    local sent = knownMessages(NS, function() NS.Known:Refresh() end)
    assertEqual(#sent, 0, "the same list is no change")
    openProfession(c.m, { R2 })
    NS.Known:Refresh()
    assertFalse(NS.Known:IsKnown(R1), "the set is replaced")
    assertTrue(NS.Known:IsKnown(R2))
    c.fake.restore()
end)

test("known: TRADE_SKILL_LIST_UPDATE and TRADE_SKILL_DATA_SOURCE_CHANGED refresh it", function()
    -- red under: an event row missing from NS.FEATURE_EVENTS
    local c = Core.new(T)
    openProfession(c.m, { R1 })
    c.m.__fireEvent("TRADE_SKILL_LIST_UPDATE")
    assertTrue(c.NS.Known:IsKnown(R1), "the list update refreshed")
    openProfession(c.m, { R2 })
    c.m.__fireEvent("TRADE_SKILL_DATA_SOURCE_CHANGED")
    assertTrue(c.NS.Known:IsKnown(R2), "the data-source change refreshed")
    c.fake.restore()
end)

test("known: no trade-skill API is no answer and no error", function()
    -- red under: an unguarded C_TradeSkillUI read
    local c = Core.new(T)
    c.m.C_TradeSkillUI = nil
    c.NS.Known:Refresh()
    assertFalse(c.NS.Known:IsKnown(R1))
    assertEqual(#c.NS.Known:Professions(), 0)
    c.fake.restore()
end)

test("known: the trade-skill events are counted for /tc probe, and its facts include the profession reads", function()
    -- red under: a handler that does not call NS.Probe.Seen, or a probe list without the reads the
    -- data core rests on
    local c = Core.new(T)
    openProfession(c.m, { R1 })
    c.m.__fireEvent("TRADE_SKILL_LIST_UPDATE")
    c.m.__fireEvent("BAG_UPDATE_DELAYED")
    local text = table.concat(c.NS.Probe.Lines(), "\n")
    assertTrue(text:find("TRADE_SKILL_LIST_UPDATE x1", 1, true) ~= nil, "the list update is counted")
    assertTrue(text:find("BAG_UPDATE_DELAYED x1", 1, true) ~= nil, "the bag update is counted")
    for _, fact in ipairs({ "C_TradeSkillUI.GetChildProfessionInfo", "C_TradeSkillUI.GetAllRecipeIDs",
                            "C_TradeSkillUI.IsTradeSkillLinked", "C_Item.GetItemCount" }) do
        assertTrue(text:find(fact, 1, true) ~= nil, fact .. " is a probe fact")
    end
    c.fake.restore()
end)
