-- tests/test_recipe_card_taught.lua — the recipe card's Taught by section (modules/TreeCard.lua, TB-02,
-- TradeCraft#8): what it says for each answer of NS.RecipeTaught, its tooltip, its waypoint, and that it
-- goes when the recipe is learned. The answers themselves are tests/test_recipe_taught.lua's.
--
-- The fixture is tests/card_env.lua's with its recipes unlearned. Every id and name is invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local K = dofile("tests/card_env.lua")
local PRICED, setup, entries, entryOf, headTexts, hasHead = K.PRICED, K.setup, K.entries, K.entryOf, K.headTexts, K.hasHead
local F = K.F

local DOT = " \194\183 "

-- `n` rows as NS.RecipeTaught ranks them, the first ones placed.
local function rows(n, how, unplaced)
    local out = {}
    for i = 1, n do
        out[i] = { name = "Teacher " .. i, zone = "Zone " .. i, how = how, placed = not unplaced,
                   src = { kind = how or "trainer", id = 990800 + i, name = "Teacher " .. i } }
    end
    return out
end

-- The section's head and row for the answer `taught`, off Card.RecipeLines alone.
local function section(NS, taught)
    local card = NS.RecipeCard.Recipe(PRICED)
    card.taught = taught
    local es = NS.TreeCard.RecipeLines(card)
    assertEqual(es[1].text, NS.L["Taught by"], "the first section")
    assertTrue(es[1].head and es[1].band, "a section head")
    assertTrue(es[3].head == true, "one row")
    assertEqual(es[2].rightRole, "muted")
    return es[2], es[1]
end

local function trainer(list, extra)
    local t = { kind = "trainer", profession = "Fixturing", skill = 105, rows = list }
    for k, v in pairs(extra or {}) do t[k] = v end
    return t
end

test("taught by: a trainer recipe names the nearest trainer, its zone and how many more", function()
    local c = setup()
    local list = rows(6)
    local r = section(c.NS, trainer(list))
    assertEqual(r.text, "Teacher 1")
    assertEqual(r.right, "Zone 1" .. DOT .. "+5 more")
    assertEqual(r.src, list[1].src, "a click goes to the one named")
    assertEqual(section(c.NS, trainer(rows(1))).right, "Zone 1", "one alone")
    list = rows(3, nil, true)
    list[1].zone = nil
    r = section(c.NS, trainer(list))
    assertEqual(r.right, "+2 more", "no zone recorded")
    assertEqual(r.src, nil, "no position: no waypoint")
    c.done()
end)

test("taught by: a trainer recipe with no trainer recorded says so", function()
    local c = setup()
    local r = section(c.NS, trainer({}, { status = "none" }))
    assertEqual(r.text, c.NS.L["A trainer"])
    assertEqual(r.right, c.NS.L["none recorded"])
    assertEqual(r.src, nil)
    c.done()
end)

test("taught by: a pattern recipe names the pattern, its best source and the zone", function()
    local c = setup()
    local function item(list, status)
        return { kind = "item", itemID = F.pattern, rows = list, status = status }
    end
    local r = section(c.NS, item(rows(3, "vendor")))
    assertEqual(r.text, c.NS.Compat.ItemName(F.pattern))
    assertEqual(r.right, "Teacher 1" .. DOT .. "Zone 1" .. DOT .. "+2 more")
    assertEqual(r.src.kind, "vendor")
    assertEqual(section(c.NS, item({}, "none")).right, c.NS.L["none recorded"])
    c.done()
end)

test("taught by: before ForeverDB is readable the row says why there is no name yet, and nothing loads", function()
    local c = setup({ unlearned = true, noFdb = true })
    local NS, L = c.NS, c.NS.L
    local r = NS.TreeCard.RecipeLines(NS.RecipeCard.Recipe(PRICED))[2]
    assertEqual(r.text, L["A trainer"])
    assertEqual(r.right, L["Source needs ForeverDB"])
    NS.Classify.SourcesLoading = function() return true end
    r = section(NS, { kind = "item", itemID = F.pattern, rows = {}, status = "loading" })
    assertEqual(r.text, NS.Compat.ItemName(F.pattern), "the pattern is known already")
    assertEqual(r.right, L["Loading sources…"])
    assertEqual(c.fdb.loads, 0)
    c.done()
end)

test("taught by: the tooltip has the profession and skill, eight names with their zones, and how many are left", function()
    local c = setup()
    local L = c.NS.L
    local r = section(c.NS, trainer(rows(25)))
    assertEqual(r.tip.title, L["Taught by"])
    local lines = r.tip.lines
    assertEqual(lines[1], "Fixturing 105")
    assertEqual(lines[2].left, "Teacher 1")
    assertEqual(lines[2].right, "Zone 1")
    assertEqual(lines[9].left, "Teacher 8")
    assertEqual(lines[10], L["and %d more"]:format(17))
    assertEqual(lines[11], L["Click for a waypoint to the nearest spot."])
    assertEqual(#lines, 11)
    lines = section(c.NS, trainer(rows(8))).tip.lines
    assertEqual(#lines, 10, "eight: none left over")
    lines = section(c.NS, trainer(rows(1), { skill = false })).tip.lines
    assertEqual(lines[1], "Fixturing", "no skill recorded")
    c.done()
end)

test("taught by: the tooltip says how a pattern comes, and lists the pattern of a recipe a trainer teaches", function()
    local c = setup()
    local L = c.NS.L
    local r = section(c.NS, { kind = "item", itemID = F.pattern, rows = rows(1, "drop") })
    assertEqual(r.tip.lines[1].right, L["drop"] .. DOT .. "Zone 1")
    r = section(c.NS, trainer(rows(1), { others = { F.pattern } }))
    assertEqual(r.tip.lines[3].left, L["Also taught by"])
    assertEqual(r.tip.lines[3].right, c.NS.Compat.ItemName(F.pattern))
    c.done()
end)

-- An open tree on PRICED, which `n` trainers teach, the player's side unknown.
local function open(n)
    local c = setup({ unlearned = true })
    local D = c.fdb.data
    local list = {}
    for i = 1, n do
        local id = 991000 + i
        D.npc[id] = { "Teacher " .. i }
        D.spm["c" .. id] = { [F.mapB] = { 10 * i, 10 * i } }
        list[i] = id
    end
    D.recipe[PRICED] = { s = 186, l = 105, t = list }
    c.NS.RecipeTree.ShowRecipe(PRICED)
    local view = c.NS.RecipeTree.View()
    view.srcPane:__setGeom(390, 2000)
    view:PaintDetail()
    return c, view
end

test("taught by: a recipe the character knows has no section and no Not learned", function()
    local c = setup()
    local NS = c.NS
    NS.RecipeTree.ShowRecipe(PRICED)
    assertFalse(hasHead(NS, NS.L["Taught by"]))
    assertFalse(NS.TreeCard.HeadLines(NS.RecipeTree.View())[2]:find(NS.L["Not learned"], 1, true) ~= nil)
    c.done()
end)

test("taught by: learning the recipe takes the section and Not learned off the open card (Review Focus 5)", function()
    -- red under: a kept answer painted after KNOWN_CHANGED, whichever subscriber hears it first
    local c, view = open(2)
    local NS, L = c.NS, c.NS.L
    assertEqual(headTexts(entries(NS))[1], L["Taught by"])
    assertEqual(NS.TreeCard.HeadLines(view)[2]:find(L["Not learned"] .. DOT, 1, true), 1, "the sub-line starts with it")
    -- the open profession's list, now with the recipe learned
    c.m.C_TradeSkillUI = {
        IsTradeSkillReady = function() return true end,
        IsTradeSkillLinked = function() return false end,
        IsTradeSkillGuild = function() return false end,
        GetChildProfessionInfo = function() return { professionID = 990186, parentProfessionID = 186 } end,
        GetBaseProfessionInfo = function() return { professionID = 186 } end,
        GetAllRecipeIDs = function() return { PRICED } end,
        GetRecipeInfo = function(id) return { recipeID = id, learned = true } end,
    }
    c.m.__fireEvent("TRADE_SKILL_LIST_UPDATE")
    c.m.__fireTimers()
    assertTrue(NS.Known:IsKnown(PRICED), "precondition: learned")
    assertFalse(hasHead(NS, L["Taught by"]), "the section went")
    assertFalse(NS.TreeCard.HeadLines(view)[2]:find(L["Not learned"], 1, true) ~= nil, "and so did Not learned")
    c.done()
end)

test("taught by: 25 trainers on another continent still name one, and a second paint reads no spot (Review Focus 4)", function()
    -- red under: every trainer placed again on each bag change
    local c, view = open(25)
    local NS = c.NS
    local r = entries(NS)[2]
    assertEqual(r.text, "Teacher 1", "the first recorded")
    assertTrue(r.right:find("+24 more", 1, true) ~= nil)
    assertTrue(r.src ~= nil, "a waypoint to it")
    local real, n = NS.ForeverDB.Spots, 0
    NS.ForeverDB.Spots = function(...) n = n + 1 return real(...) end
    view:Refresh()
    view:PaintDetail()
    NS.ForeverDB.Spots = real
    assertEqual(n, 0)
    assertEqual(entries(NS)[2].text, "Teacher 1")
    c.done()
end)

test("taught by: a click on the row sets a waypoint to the trainer named, and a row with no position sets none", function()
    local c, view = open(2)
    local NS, to = c.NS, {}
    NS.Waypoint.To = function(_, src) to[#to + 1] = src.name return true end
    local b = K.buttonOf(view, entries(NS)[2])
    b:__fire("OnClick", "LeftButton")
    assertEqual(table.concat(to, ","), "Teacher 1")
    c.fdb.data.spm["c991001"], c.fdb.data.spm["c991002"] = nil, nil
    NS.RecipeTaught.Forget()
    view:Refresh()
    K.buttonOf(view, entries(NS)[2]):__fire("OnClick", "LeftButton")
    assertEqual(#to, 1)
    c.done()
end)

test("taught by: a pattern the client has not cached is asked for, and its name repaints the row", function()
    local r = K.recipes()
    r[PRICED].taught = 990879
    local c = setup({ recipes = r, unlearned = true })
    local NS, m, asked, name = c.NS, c.m, {}, nil
    m.C_Item.RequestLoadItemDataByID = function(id) asked[id] = true end
    local real = m.C_Item.GetItemNameByID
    m.C_Item.GetItemNameByID = function(id)
        if id == 990879 then return name end
        return real(id)
    end
    NS.RecipeTree.ShowRecipe(PRICED)
    assertEqual(entries(NS)[2].text, NS.L["Loading item %d"]:format(990879))
    assertTrue(asked[990879], "asked for")
    name = "Plans: Fixture"
    m.__fireEvent("ITEM_DATA_LOAD_RESULT", 990879, true)
    m.__fireTimers()
    assertTrue(entryOf(entries(NS), name) ~= nil, "repainted")
    c.done()
end)

test("taught by: a pattern from a quest names the quest and says so, with no waypoint (REV-FIX)", function()
    local c = setup()
    local L = c.NS.L
    local list = { { name = "Fixture Stone", how = "quest", placed = false, src = { kind = "quest", id = 990891, name = "Fixture Stone" } } }
    local r = section(c.NS, { kind = "item", itemID = F.pattern, rows = list })
    assertEqual(r.right, "Fixture Stone" .. DOT .. L["quest"])
    assertEqual(r.src, nil)
    assertEqual(r.tip.lines[1].left, "Fixture Stone")
    assertEqual(r.tip.lines[1].right, L["quest"])
    r = section(c.NS, { kind = "item", itemID = F.pattern, rows = {}, status = "none" })
    assertEqual(r.tip.lines[1], L["No source you can use is recorded."])
    c.done()
end)

test("taught by: a zone change names the nearest from there on a card left open (REV-FIX)", function()
    -- red under: the model's answer dropped and the open card's lines kept
    local c, view = open(2)
    local NS, m = c.NS, c.m
    assertEqual(entries(NS)[2].text, "Teacher 1")
    local rank = NS.Waypoint.Rank
    NS.Waypoint.Rank = function(self, srcs)
        local out = rank(self, srcs)
        out[1], out[2] = out[2], out[1]
        return out
    end
    m.__fireEvent("ZONE_CHANGED_NEW_AREA")
    m.__fireTimers()
    assertEqual(entries(NS)[2].text, "Teacher 2", "ranked again")
    -- a card with no Taught by section has nothing to rank again: its lines stay
    c.learn(PRICED)
    view:Refresh()
    local kept = entries(NS)
    m.__fireEvent("ZONE_CHANGED_NEW_AREA")
    m.__fireTimers()
    assertTrue(entries(NS) == kept, "a known recipe's card is left alone")
    c.done()
end)
