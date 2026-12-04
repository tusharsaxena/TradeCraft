-- tests/test_recipe_card.lua — the Recipe tree's right pane (v0.2.0's M5, its spec 5): the pure card
-- model (modules/RecipeCard.lua: the skill-up chance, the thresholds, the Use text, the gathered
-- reagents' source lines, the cost table and the profit), its painter (modules/TreeCard.lua: the
-- recipe card for the recipe row, the reagent card for a reagent row, the W.Bar skill bar) and the
-- late item and spell data that repaint it. Review Focus 3 (missing or degenerate skill data) is here.
--
-- The fixture is tests/tree_env.lua's over the kit's invented recipes and ForeverDB rows. Every id is
-- invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local Env = dofile("tests/tree_env.lua")
local MR = dofile("tests/_kit/mock_recipes.lua")
local FDBK = dofile("tests/_kit/mock_foreverdb.lua")
local I, F = Core.IDS, FDBK.IDS

local rowFor, texts = Env.rowFor, Env.texts

-- Two invented recipes beside the kit's: a priced one (two ore at 12c, one vial at 50c, makes two)
-- and the same with one unpriced herb; a Tailoring one; one with no thresholds; one whose record
-- carries a green; one taking a gathered, a vendor and a crafted reagent.
local PRICED, PARTIAL, TAILOR, BARE, GREEN, MIXED = 990950, 990951, 990952, 990953, 990954, 990955
local DEGEN, INVERT = 990956, 990957   -- yellow = gray = 0, and min past yellow (shapes the real data has)
local MADE = 990960

local function recipes()
    local r = MR.fixture()
    r[PRICED] = { skillLine = 186, min = 1, yellow = 100, gray = 150, made = MADE, madeMin = 2, madeMax = 2,
        name = "Fixture Priced", reagents = { [I.ore] = 2, [I.vial] = 1 } }
    r[PARTIAL] = { skillLine = 186, min = 1, yellow = 100, gray = 150, made = MADE, madeMin = 2, madeMax = 2,
        name = "Fixture Partial", reagents = { [I.ore] = 2, [I.vial] = 1, [I.herb] = 1 } }
    r[TAILOR] = { skillLine = 197, min = 1, yellow = 50, gray = 90, made = MADE, madeMin = 1, madeMax = 1,
        name = "Fixture Cloth", reagents = { [I.herb] = 1 } }
    r[BARE] = { skillLine = 164, name = "Fixture Bare", made = MADE, madeMin = 1, madeMax = 1,
        reagents = { [I.herb] = 1 } }
    r[GREEN] = { skillLine = 164, min = 1, yellow = 45, gray = 75, green = 70, name = "Fixture Green",
        made = MADE, madeMin = 1, madeMax = 1, reagents = { [I.herb] = 1 } }
    r[MIXED] = { skillLine = 164, min = 1, yellow = 45, gray = 75, name = "Fixture Mixed", made = MADE,
        madeMin = 1, madeMax = 1, reagents = { [F.leather] = 1, [F.blade] = 1, [I.bar] = 1 } }
    r[DEGEN] = { skillLine = 164, min = 1, yellow = 0, gray = 0, name = "Fixture Degenerate", made = MADE,
        madeMin = 1, madeMax = 1, reagents = { [I.herb] = 1 } }
    r[INVERT] = { skillLine = 164, min = 75, yellow = 40, gray = 55, name = "Fixture Inverted", made = MADE,
        madeMin = 1, madeMax = 1, reagents = { [I.herb] = 1 } }
    return r
end

local function setup(opts)
    opts = opts or {}
    opts.recipes = opts.recipes or recipes()
    local c, P = Env.setup(T, opts)
    c.m.C_TradeSkillUI = c.m.C_TradeSkillUI or {}
    local name = c.m.C_Item.GetItemNameByID
    c.m.C_Item.GetItemNameByID = function(id)
        if id == MADE then return "Fixture made" end
        return name(id)
    end
    return c, P
end

-- The thresholds and the skill a case wants, and a price for each reagent (nil: unpriced).
local function stubSkill(NS, t, skill)
    NS.Compat.RecipeSkillThresholds = function() return t end
    NS.Compat.ProfessionSkill = function() return skill end
end

local function stubPrices(NS, units, sell, auction)
    NS.Prices.Unit = function(id)
        local u = units[id]
        if not u then return nil end
        return u[1], u[2]
    end
    NS.Prices.Sell = function() return sell end
    NS.Prices.Auction = function() return auction end
    NS.Compat.ItemSellPrice = function() return sell or 0 end
end

local UNITS = { [I.ore] = { 12, "vendor" }, [I.vial] = { 50, "auction" } }
local T100 = { orange = 1, yellow = 100, green = 125, gray = 150, source = "recipes" }

local function lines(NS) return texts(NS.TreeCard.Lines(NS.RecipeTree.View())) end
local function has(text, s) return text:find(s, 1, true) ~= nil end
-- A format's fixed part (the text before its first %): enough to find a line it made.
local function stem(fmt) return (fmt:match("^(.-)%%") or fmt) end
local function tail(fmt) return (fmt:match("%%[sd](.*)$") or fmt) end

local function barShown(NS)
    local bar = NS.TreeCard.Bar(NS.RecipeTree.View())
    return bar ~= nil and bar:IsShown() == true
end

test("recipe card: skill-up chance is 1 at or below yellow, 0 at gray, (gray - skill)/(gray - yellow) between", function()
    -- red under: the chance not clamped at either end, or the formula upside down
    local NS = T.newAddon()
    local RC = NS.RecipeCard
    assertEqual(RC.SkillUpChance(90, 100, 150), 1)
    assertEqual(RC.SkillUpChance(100, 100, 150), 1)
    assertEqual(RC.SkillUpChance(125, 100, 150), 0.5)
    assertEqual(RC.SkillUpChance(150, 100, 150), 0)
    assertEqual(RC.SkillUpChance(160, 100, 150), 0)
    assertTrue(RC.SkillUpChance(nil, 100, 150) == nil, "no skill: nil")
    assertTrue(RC.SkillUpChance(100, nil, 150) == nil and RC.SkillUpChance(100, 100, nil) == nil, "nil thresholds")
    assertEqual(RC.ProfitPerSkillUp(-14, 0.5), -28)
    assertTrue(RC.ProfitPerSkillUp(10, 0) == nil and RC.ProfitPerSkillUp(nil, 0.5) == nil
        and RC.ProfitPerSkillUp(10, nil) == nil, "no chance or no profit: nil")
end)

test("recipe card: without thresholds or skill the bar and chance hide, gray == yellow never divides by zero", function()
    -- red under: a bar or a chance drawn from nothing, a division by zero (inf or nan) at gray ==
    -- yellow, or profit per skill-up printed with no chance to divide by
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local RC = NS.RecipeCard
    stubPrices(NS, UNITS, 30)
    stubSkill(NS, nil, 120)
    local card = RC.Recipe(PRICED)
    assertTrue(card.thresholds == nil, "no thresholds")
    assertTrue(card.chance == nil, "no chance")
    NS.RecipeTree.ShowRecipe(PRICED)
    assertFalse(barShown(NS), "no bar")
    assertFalse(has(lines(NS), stem(L["Skill-up chance: %d%%"])), "no chance line")
    assertEqual(RC.SkillUpChance(110, 120, 120), 1, "gray == yellow, below: 1")
    assertEqual(RC.SkillUpChance(120, 120, 120), 0, "gray == yellow, at: 0")
    assertEqual(RC.SkillUpChance(130, 120, 120), 0, "gray == yellow, above: 0")
    stubSkill(NS, T100, nil)
    card = RC.Recipe(PRICED)
    assertTrue(card.thresholds ~= nil and card.skill == nil, "thresholds, no skill")
    assertTrue(card.chance == nil, "no skill: no chance")
    assertTrue(card.costs.sell.perSkillUp == nil, "no chance: no profit per skill-up")
    NS.RecipeTree.ShowRecipe(PRICED)
    NS.RecipeTree.View():Refresh()
    assertFalse(barShown(NS), "no skill: no bar")
    assertTrue(has(lines(NS), tail(L["%s per craft"])), "the profit reads per craft:\n" .. lines(NS))
    c.done()
end)

test("recipe card: client threshold fields win over LibKa0s-Recipes", function()
    -- red under: the library's numbers read while the client names its own
    local c = setup()
    local NS = c.NS
    NS.Constants.SKILL_THRESHOLD_FIELDS = { orange = "fxOrange", yellow = "fxYellow", green = "fxGreen", gray = "fxGray" }
    c.m.C_TradeSkillUI.GetRecipeInfo = function()
        return { learned = true, fxOrange = 5, fxYellow = 10, fxGreen = 15, fxGray = 20 }
    end
    local t = NS.Compat.RecipeSkillThresholds(I.dagger)
    assertTrue(t ~= nil, "thresholds")
    assertEqual(t.orange, 5)
    assertEqual(t.yellow, 10)
    assertEqual(t.green, 15)
    assertEqual(t.gray, 20)
    assertEqual(t.source, "client")
    -- a partial client answer counts as absent: the library's numbers
    c.m.C_TradeSkillUI.GetRecipeInfo = function() return { fxOrange = 5, fxYellow = 10, fxGray = T.secret(20) } end
    t = NS.Compat.RecipeSkillThresholds(I.dagger)
    assertEqual(t.source, "recipes", "a partial or secret client answer falls back")
    assertEqual(t.yellow, 45)
    c.done()
end)

test("recipe card: thresholds fall back to LibKa0s-Recipes when the client lacks them", function()
    -- red under: no thresholds while the library has them, green not the midpoint, or the record's
    -- own green ignored
    local r = recipes()
    r[I.dagger].min, r[I.dagger].yellow, r[I.dagger].gray = 1, 45, 75
    local c = setup({ recipes = r })
    local NS = c.NS
    local t = NS.Compat.RecipeSkillThresholds(I.dagger)
    assertEqual(t.orange, 1)
    assertEqual(t.yellow, 45)
    assertEqual(t.green, 60, "floor((45 + 75) / 2)")
    assertEqual(t.gray, 75)
    assertEqual(t.source, "recipes")
    assertEqual(NS.Compat.RecipeSkillThresholds(GREEN).green, 70, "the record's own green")
    assertEqual(NS.RecipeCard.Recipe(I.dagger).thresholds.gray, 75, "the card carries them")
    c.done()
end)

test("recipe card: no thresholds when neither the client nor LibKa0s-Recipes has them", function()
    -- red under: a bar drawn from a record with no numbers, or a non-number taken as one
    local r = recipes()
    r[GREEN].yellow = "45"
    local c = setup({ recipes = r })
    local NS = c.NS
    stubPrices(NS, UNITS, 30)
    assertTrue(NS.Compat.RecipeSkillThresholds(BARE) == nil, "a record with no numbers")
    assertTrue(NS.Compat.RecipeSkillThresholds(GREEN) == nil, "a non-number")
    assertTrue(NS.Compat.RecipeSkillThresholds(990999) == nil, "no record")
    NS.Compat.ProfessionSkill = function() return 50 end
    local card = NS.RecipeCard.Recipe(BARE)
    assertTrue(card.thresholds == nil and card.chance == nil, "the card has neither")
    NS.RecipeTree.ShowRecipe(BARE)
    assertFalse(barShown(NS), "no bar")
    assertFalse(has(lines(NS), stem(NS.L["Skill-up chance: %d%%"])), "no chance line")
    c.done()
end)

test("recipe card: the Use text comes from the crafted item's spell; none for an item with no Use", function()
    -- red under: no Use text for an item with a spell, an empty description taken as text, or a
    -- Use text invented for an item with none
    local c = setup()
    local NS = c.NS
    c.m.C_Item.GetItemSpell = function(id) if id == I.daggerItem then return "Fixture Spell", 990700 end end
    c.m.C_Spell = c.m.C_Spell or {}
    c.m.C_Spell.GetSpellDescription = function(id) return id == 990700 and "Restores fixture health." or "" end
    assertEqual(NS.Compat.ItemUseText(I.daggerItem), "Restores fixture health.")
    assertEqual(NS.RecipeCard.Recipe(I.dagger).useText, "Restores fixture health.")
    assertTrue(NS.RecipeCard.Recipe(I.smelt).useText == nil, "the bar has no Use")
    assertTrue(NS.RecipeCard.Recipe(I.enchant).useText == nil, "an enchant makes no item")
    NS.RecipeTree.ShowRecipe(I.dagger)
    assertTrue(has(lines(NS), "Restores fixture health."), "the pane shows it")
    c.done()
end)

test("recipe card: one source line per gathered reagent from ForeverDB; none for vendor or crafted reagents; none before ForeverDB loads", function()
    -- red under: a source line for a vendor or a crafted reagent, more than one per item, or
    -- ForeverDB loaded (or read) by the card before it was loaded
    local c = setup()
    local NS = c.NS
    assertEqual(#NS.RecipeCard.Recipe(MIXED).sources, 0, "before ForeverDB: none")
    assertEqual(c.fdb.loads, 0, "and nothing loaded")
    NS.Classify:LoadSources()
    assertEqual(NS.Classify:Primary(F.leather), "gathered", "precondition: the leather is gathered")
    local src = NS.RecipeCard.Recipe(MIXED).sources
    assertEqual(#src, 1, "one line")
    assertEqual(src[1].itemID, F.leather)
    assertTrue(type(src[1].text) == "string" and src[1].text ~= "", "with its text")
    c.done()
end)

test("recipe card: the cost table prices vendor first, then auction; the total sums the priced; profit per skill-up = profit / chance", function()
    -- red under: a wrong sum, the yield ignored in the sell value, or profit per skill-up not divided
    -- by the chance
    local c = setup()
    local NS, L = c.NS, c.NS.L
    stubPrices(NS, UNITS, 30)
    stubSkill(NS, T100, 125)
    local card = NS.RecipeCard.Recipe(PRICED)
    local k = card.costs
    assertEqual(#k.rows, 2, "two reagents")
    local byItem = {}
    for _, row in ipairs(k.rows) do byItem[row.itemID] = row end
    assertEqual(byItem[I.ore].total, 24)
    assertEqual(byItem[I.ore].source, "vendor")
    assertEqual(byItem[I.vial].total, 50)
    assertEqual(byItem[I.vial].source, "auction")
    assertEqual(k.total, 74)
    assertEqual(k.unpriced, 0)
    assertEqual(k.partial, false)
    assertEqual(card.chance, 0.5)
    assertEqual(k.sell.value, 60, "30c x madeMin 2")
    assertEqual(k.sell.profit, -14)
    assertEqual(k.sell.perSkillUp, -28)
    stubPrices(NS, UNITS, 30, 45)
    local a = NS.RecipeCard.Recipe(PRICED).costs.auction
    assertTrue(math.abs(a.value - 45 * 2 * (1 - NS.Constants.PRICES.AUCTION_CUT)) < 1e-9, "the auction value nets the cut")
    assertTrue(math.abs(a.profit - (a.value - 74)) < 1e-9, "its profit from the net value")
    NS.RecipeTree.ShowRecipe(PRICED)
    local text = lines(NS)
    assertTrue(has(text, L["Total: %s"]:format(NS.Format.Money(74))), "the total line:\n" .. text)
    assertTrue(has(text, L["%s per skill-up"]:format(L["-%s"]:format(NS.Format.Money(28)))), "the profit per skill-up:\n" .. text)
    assertTrue(has(text, L["Skill-up chance: %d%%"]:format(50)), "the chance:\n" .. text)
    c.done()
end)

test("recipe card: an unpriced reagent marks the total partial and withholds profit", function()
    -- red under: a profit printed over a total that leaves a reagent out
    local c = setup()
    local NS, L = c.NS, c.NS.L
    stubPrices(NS, UNITS, 30)
    stubSkill(NS, T100, 125)
    local k = NS.RecipeCard.Recipe(PARTIAL).costs
    assertEqual(k.total, 74)
    assertEqual(k.unpriced, 1)
    assertEqual(k.partial, true)
    assertTrue(k.sell.profit == nil and k.sell.perSkillUp == nil, "no profit while partial")
    NS.RecipeTree.ShowRecipe(PARTIAL)
    local text = lines(NS)
    assertTrue(has(text, L["Total: %s (partial)"]:format(NS.Format.Money(74))), "the partial total:\n" .. text)
    assertTrue(has(text, L["Profit: %d reagent has no price"]:format(1)), "the profit line says why:\n" .. text)
    assertTrue(has(text, L["no price"]), "the unpriced row says so:\n" .. text)
    c.done()
end)

test("recipe card: a recipe of another profession reads no skill", function()
    -- red under: the open profession's skill read for a recipe of another one
    local c = setup()
    local NS, m = c.NS, c.m
    m.C_TradeSkillUI.GetChildProfessionInfo = function() return { parentProfessionID = 197, skillLevel = 150 } end
    assertTrue(NS.Compat.ProfessionSkill(I.potion) == nil, "Alchemy while Tailoring is open: nil")
    assertEqual(NS.Compat.ProfessionSkill(TAILOR), 150, "the open profession's own recipe")
    local card = NS.RecipeCard.Recipe(I.potion)
    assertTrue(card.skill == nil and card.chance == nil, "no skill, no chance")
    m.C_TradeSkillUI.GetProfessionInfoByRecipeID = function(id)
        return { skillLevel = id == I.potion and 77 or 1 }
    end
    assertEqual(NS.Compat.ProfessionSkill(I.potion), 77, "the recipe's own profession's skillLevel")
    m.C_TradeSkillUI.GetProfessionInfoByRecipeID = function() return { skillLevel = T.secret(5) } end
    assertTrue(NS.Compat.ProfessionSkill(I.potion) == nil, "a secret is no skill")
    c.done()
end)

test("recipe card: the skill bar is a W.Bar with markers on", function()
    -- red under: the `row` preset's markers left off, markers not at yellow and green, or the card
    -- failing without a bar
    local c = setup()
    local NS = c.NS
    local W = NS.Widgets
    local asked, values = {}, {}
    local realStyle, realBar = W.BarStyle, W.Bar
    W.BarStyle = function(key, over)
        asked[#asked + 1] = { key = key, over = over }
        return realStyle(key, over)
    end
    W.Bar = function(parent, opts)
        local bar = realBar(parent, opts)
        local set = bar.SetValues
        bar.SetValues = function(self, v)
            values[#values + 1] = v
            return set(self, v)
        end
        return bar
    end
    stubSkill(NS, T100, 110)
    NS.RecipeTree.ShowRecipe(PRICED)
    assertTrue(#asked >= 1 and asked[1].key == "row", "the row preset")
    assertTrue(asked[1].over and asked[1].over.showMarkers == true, "with markers on")
    local v = values[#values]
    assertTrue(v ~= nil, "values set")
    assertEqual(v.value, 110)
    assertEqual(v.max, 150)
    assertEqual(v.markers[1].at, 100, "yellow")
    assertEqual(v.markers[2].at, 125, "green")
    assertTrue(barShown(NS), "the bar shows")
    c.done()
    local c2 = setup()
    c2.NS.Widgets.Bar = function() return nil end
    stubSkill(c2.NS, T100, 110)
    assertTrue(c2.NS.RecipeTree.ShowRecipe(PRICED), "opens")
    assertTrue(c2.NS.TreeCard.Bar(c2.NS.RecipeTree.View()) == nil, "no bar")
    assertTrue(has(lines(c2.NS), "Fixture Priced"), "the card still paints")
    c2.done()
end)

test("recipe card: late item and spell data repaint the pane", function()
    -- red under: a sell line that never appears once the item loads, a Use text that never appears
    -- once its spell loads, or a repaint for a node no longer selected
    local c = setup()
    local NS, L, m = c.NS, c.NS.L, c.m
    stubSkill(NS, T100, 110)
    NS.Prices.Unit = function(id) return UNITS[id] and UNITS[id][1], UNITS[id] and UNITS[id][2] end
    local sell
    m.C_Item.GetItemInfo = function(id)
        if id == MADE and sell then return "Fixture", "|Hitem:" .. id .. "|h", 1, 1, 1, "x", "y", 20, "", 1, sell end
        return nil
    end
    local builds = 0
    local recipe = NS.RecipeCard.Recipe
    NS.RecipeCard.Recipe = function(id)
        builds = builds + 1
        return recipe(id)
    end
    NS.RecipeTree.ShowRecipe(PRICED)
    local view = NS.RecipeTree.View()
    assertFalse(has(lines(NS), stem(L["Vendor sell: %s · %s"])), "no sell line yet")
    local before = builds
    sell = 30
    m.__fireEvent("ITEM_DATA_LOAD_RESULT", MADE, true)
    m.__fireTimers()
    assertEqual(builds, before + 1, "one repaint")
    assertTrue(has(lines(NS), L["Vendor sell: %s · %s"]:sub(1, 12)), "the sell line:\n" .. lines(NS))
    -- the Use text waits on its spell: Spell:CreateFromSpellID is a colon method
    local waits = {}
    m.Spell = {}
    m.Spell.CreateFromSpellID = function(self, id)
        assertTrue(self == m.Spell, "CreateFromSpellID is called with the Spell table as self")
        return { ContinueOnSpellLoad = function(_, fn) waits[#waits + 1] = { id = id, fn = fn } end }
    end
    local desc = ""
    m.C_Item.GetItemSpell = function(id) if id == MADE then return "Fixture Spell", 990701 end end
    m.C_Spell = m.C_Spell or {}
    m.C_Spell.GetSpellDescription = function() return desc end
    view:Refresh()
    assertEqual(#waits, 1, "waits on the spell")
    assertEqual(waits[1].id, 990701)
    for _ = 1, 4 do view:Refresh() end
    assertEqual(#waits, 1, "refreshes add no second wait")
    -- the callback fires while the root is selected: the repaint comes next frame, never inside it
    before = builds
    desc = "Fixture use."
    waits[1].fn()
    assertEqual(builds, before, "nothing rebuilds inside the callback")
    m.__fireTimers()
    assertEqual(builds, before + 1, "one repaint next frame")
    assertTrue(has(lines(NS), "Fixture use."), "the Use text arrives:\n" .. lines(NS))
    c.done()
    -- a callback for a row no longer selected repaints nothing; the root again reads the loaded text
    c = setup()
    NS, m = c.NS, c.m
    stubSkill(NS, T100, 110)
    waits, desc = {}, ""
    m.Spell = {}
    m.Spell.CreateFromSpellID = function(_, id)
        return { ContinueOnSpellLoad = function(_, fn) waits[#waits + 1] = { id = id, fn = fn } end }
    end
    m.C_Item.GetItemSpell = function(id) if id == MADE then return "Fixture Spell", 990701 end end
    m.C_Spell = m.C_Spell or {}
    m.C_Spell.GetSpellDescription = function() return desc end
    builds, recipe = 0, NS.RecipeCard.Recipe
    NS.RecipeCard.Recipe = function(id)
        builds = builds + 1
        return recipe(id)
    end
    NS.RecipeTree.ShowRecipe(PRICED)
    view = NS.RecipeTree.View()
    assertEqual(#waits, 1, "waits on the spell")
    rowFor(view, I.ore).select:__fire("OnClick")
    before = builds
    desc = "Fixture use."
    waits[1].fn()
    m.__fireTimers()
    assertEqual(builds, before, "the root is no longer selected: nothing repaints")
    assertFalse(has(lines(NS), "Fixture use."), "the reagent card stays")
    view:Rows()[1].select:__fire("OnClick")
    assertEqual(#waits, 1, "the spell is waited on once a session")
    assertTrue(has(lines(NS), "Fixture use."), "the root again reads the loaded text:\n" .. lines(NS))
    c.done()
end)

test("recipe card: at gray the profit lines read no skill-ups", function()
    -- red under: a profit per skill-up printed (or divided) at a chance of 0
    local c = setup()
    local NS, L = c.NS, c.NS.L
    stubPrices(NS, UNITS, 30, 45)
    stubSkill(NS, T100, 160)
    local card = NS.RecipeCard.Recipe(PRICED)
    assertEqual(card.chance, 0)
    assertTrue(card.costs.sell.perSkillUp == nil and card.costs.auction.perSkillUp == nil, "nothing to divide")
    NS.RecipeTree.ShowRecipe(PRICED)
    local text = lines(NS)
    local n, at = 0, 1
    while true do
        local i = text:find(L["no skill-ups"], at, true)
        if not i then break end
        n, at = n + 1, i + 1
    end
    assertEqual(n, 2, "both profit lines say so:\n" .. text)
    c.done()
end)

test("recipe card: the reagent card shows held and needed, sources with waypoint buttons, the price, and used in N recipes, K known; its link opens the Mats Tree", function()
    -- red under: a reagent row drawing the recipe card, a source line with no waypoint, no used-in
    -- count, or a link that opens nothing
    local c = setup()
    local NS, L = c.NS, c.NS.L
    c.learn(I.dagger)
    c.bags[F.blade] = 1
    NS.Classify:LoadSources()
    local to = {}
    NS.Waypoint.To = function(_, src) to[#to + 1] = src return true end
    NS.RecipeTree.ShowRecipe(MIXED)
    local view = NS.RecipeTree.View()
    rowFor(view, F.blade).select:__fire("OnClick")
    local card = NS.RecipeCard.Reagent(view:SelectedNode())
    assertEqual(card.itemID, F.blade)
    assertEqual(card.have, 1)
    assertEqual(card.need, 1)
    assertTrue(#card.sources > 0, "its sources")
    assertTrue(type(card.unit) == "number" and card.source == "vendor", "its vendor price")
    local text = lines(NS)
    assertTrue(has(text, L["Held %d · needed %d"]:format(1, 1)), "held and needed:\n" .. text)
    assertTrue(has(text, L["Used in %d recipe, %d known"]:format(1, 0)), "used in:\n" .. text)
    assertTrue(has(text, NS.Format.Money(card.unit)), "the price:\n" .. text)
    local waypoint, link
    for _, b in ipairs(view:LineButtons()) do
        if b.src and not waypoint then waypoint = b end
        if b.Text:GetText() == L["Open in the Mats tree"] then link = b end
    end
    assertTrue(waypoint ~= nil, "a source line carries its waypoint")
    waypoint:__fire("OnClick")
    assertEqual(#to, 1, "the waypoint goes")
    assertTrue(link ~= nil, "the Mats tree link")
    link:__fire("OnClick")
    assertTrue(NS.MatsTree.IsShown(), "opens the Mats tree")
    assertEqual(NS.MatsTree.ShownItem(), F.blade, "on the reagent")
    rowFor(view, I.bar).select:__fire("OnClick")
    assertTrue(has(lines(NS), L["Used in %d recipes, %d known"]:format(2, 1)), "the bar: known users counted")
    c.done()
end)

test("recipe card: the pane follows the selected row: a recipe row draws the recipe card, a reagent row the reagent card", function()
    -- red under: the pane stuck on one card, or the craft counts lost with the source list (M3)
    local c = setup()
    local NS, L = c.NS, c.NS.L
    NS.RecipeTree.ShowRecipe(I.dagger)
    local view = NS.RecipeTree.View()
    local shown = NS.TreeCard.Lines(view)
    assertEqual(shown[1], "Fixture Dagger", "the recipe card's name")
    assertTrue(has(shown[2] or "", stem(L["Craft now: %d · after sub-crafts: +%d"])), "its craft counts")
    assertTrue(view:Status():find(stem(L["Craft now: %d · after sub-crafts: +%d"]), 1, true) == nil,
        "not in the status line")
    rowFor(view, I.herb).select:__fire("OnClick")
    shown = NS.TreeCard.Lines(view)
    assertEqual(shown[1], "Fixture herb", "the reagent card's name")
    assertTrue(has(texts(shown), stem(L["Held %d · needed %d"])), "held and needed")
    assertFalse(has(texts(shown), stem(L["Craft now: %d · after sub-crafts: +%d"])), "no craft counts")
    view:Rows()[1].select:__fire("OnClick")
    assertEqual(NS.TreeCard.Lines(view)[1], "Fixture Dagger", "back on the recipe card")
    c.done()
end)

test("recipe card: a reagent's note (a cycle, the depth cap) shows muted on its card and in its tooltip extras with the block on", function()
    -- red under: the window redo's decision 3 taking v0.2.0's gray row text off the row and putting it
    -- nowhere live (the R1 review: TR.ItemExtras dropped it whenever the TradeCraft block wrote)
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local TR = NS.TreeRows
    assertTrue(NS.db.profile.tooltip.enabled, "the block is on by default")
    NS.RecipeTree.ShowRecipe(I.dagger)
    local view = NS.RecipeTree.View()
    local cases = {
        { id = I.herb, note = L["Made by %s"]:format("Fixture smelt") .. " · " .. L["made from itself"] },
        { id = I.bar, note = L["Made by %s"]:format("Fixture smelt") .. " · " .. L["deeper sub-recipes not shown"] },
    }
    for _, case in ipairs(cases) do
        local row = rowFor(view, case.id)
        row.node.note = case.note
        row.select:__fire("OnClick", "LeftButton")
        local shown = NS.TreeCard.Lines(view)
        local want = shown[2] and shown[2]:find(case.note, 1, true) ~= nil
        assertTrue(want, case.note .. ": under the card's name:\n" .. texts(shown))
        local r, g, b = NS.SkinColor("text.muted")
        local hex = ("|cff%02x%02x%02x"):format(math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
        assertEqual(shown[2]:sub(1, #hex), hex, case.note .. ": in text.muted")
        local found = false
        for _, l in ipairs(TR.ItemExtras(view, row.node, true)) do
            found = found or (type(l) == "table" and l.left == case.note)
        end
        assertTrue(found, case.note .. ": in the tooltip extras while the block wrote")
    end
    c.done()
end)

test("recipe card: building a card never loads ForeverDB", function()
    -- red under: a ForeverDB load out of the card's model (prices, sources, the reagent card)
    local c = setup()
    local NS = c.NS
    NS.RecipeCard.Recipe(I.dagger)
    NS.RecipeCard.Recipe(MIXED)
    local node = NS.TreeModel:Build({ recipeID = MIXED }, 1)
    for _, ch in ipairs(node.children) do NS.RecipeCard.Reagent(ch) end
    NS.Prices.Unit(F.blade)
    assertEqual(c.fdb.loads, 0, "nothing loaded")
    c.done()
end)

test("recipe card: a Use spell already cached with no description is waited on once and never re-enters the painter", function()
    -- red under: the client running the load callback at once (a cached spell) and the callback
    -- repainting inside it, which rebuilds the card, which waits again, without end; or one more wait
    -- per refresh; or a wait with no description API to read afterwards
    local c = setup()
    local NS, m = c.NS, c.m
    stubSkill(NS, T100, 110)
    local calls = 0
    m.Spell = {}
    m.Spell.CreateFromSpellID = function(_, id)
        return { ContinueOnSpellLoad = function(_, fn) calls = calls + 1 fn(id) end }
    end
    m.C_Item.GetItemSpell = function(id) if id == MADE then return "Fixture Spell", 990702 end end
    m.C_Spell = m.C_Spell or {}
    m.C_Spell.GetSpellDescription = function() return "" end
    local builds, recipe = 0, NS.RecipeCard.Recipe
    NS.RecipeCard.Recipe = function(id)
        builds = builds + 1
        return recipe(id)
    end
    NS.RecipeTree.ShowRecipe(PRICED)
    assertEqual(builds, 1, "one build per ShowRecipe")
    assertEqual(calls, 1, "one wait")
    m.__fireTimers()
    assertEqual(builds, 2, "the callback's one repaint, next frame")
    local view = NS.RecipeTree.View()
    for _ = 1, 4 do view:Refresh() end
    m.__fireTimers()
    assertEqual(calls, 1, "refreshes never wait again")
    assertEqual(builds, 6, "one build per refresh, nothing more")
    m.C_Spell.GetSpellDescription = nil
    local text, spell = NS.Compat.ItemUseText(MADE)
    assertTrue(text == nil and spell == nil, "no description API: nothing to wait for")
    c.done()
end)

test("recipe card: the pane's lines never wrap, and a long Use text splits onto lines of its own", function()
    -- red under: a line button left word-wrapping (a long line drawn over its neighbors in the
    -- docked pane), a line break kept inside a line, or a Use part past C.CARD.WRAP characters
    local c = setup()
    local NS, L, m = c.NS, c.NS.L, c.m
    stubSkill(NS, T100, 110)
    local long = "Restores 455 to 585 health over 21 sec.\nMust remain seated while eating. If you spend at least"
        .. " 10 seconds eating you will become well fed."
    m.C_Item.GetItemSpell = function(id) if id == MADE then return "Fixture Spell", 990703 end end
    m.C_Spell = m.C_Spell or {}
    m.C_Spell.GetSpellDescription = function() return long end
    NS.RecipeTree.ShowRecipe(PRICED)
    local view = NS.RecipeTree.View()
    for _, b in ipairs(view:LineButtons()) do
        assertFalse(b.Text:CanWordWrap(), "no word wrap: " .. tostring(b.Text:GetText()))
        assertEqual(b.Text:GetMaxLines(), 1, "one line")
    end
    local shown, parts, at = NS.TreeCard.Lines(view), {}, nil
    for i, t in ipairs(shown) do
        if t:find(stem(L["Use: %s"]), 1, true) == 1 then at = i end
    end
    assertTrue(at ~= nil, "a Use line:\n" .. texts(shown))
    parts[1] = shown[at]:sub(#stem(L["Use: %s"]) + 1)
    -- the indented lines right after it are its parts (the next heading, Gathered or Cost, is not)
    local IN, i = NS.Constants.CARD.INDENT, at + 1
    while shown[i] and shown[i]:sub(1, #IN) == IN do
        parts[#parts + 1] = shown[i]:sub(#IN + 1)
        i = i + 1
    end
    assertTrue(#parts >= 3, "the text takes several lines:\n" .. texts(shown))
    for _, p in ipairs(parts) do
        assertTrue(#p <= NS.Constants.CARD.WRAP, "a part within the wrap width: " .. p)
        assertTrue(not p:find("[\r\n]"), "no line break inside a line")
    end
    assertEqual(table.concat(parts, " "), (long:gsub("\n", " ")), "the whole text, in order")
    c.done()
end)

test("recipe card: a linked or guild view reads no skill, and a skill of 0 is none", function()
    -- red under: the viewed player's skill read as the player's in a linked or guild view, or a
    -- profession the player lacks (skillLevel 0) read as Skill 0 at a full chance
    local c = setup()
    local NS, m = c.NS, c.m
    m.C_TradeSkillUI.GetChildProfessionInfo = function() return { parentProfessionID = 197, skillLevel = 299 } end
    assertEqual(NS.Compat.ProfessionSkill(TAILOR), 299, "precondition: the open profession's own recipe")
    m.C_TradeSkillUI.IsTradeSkillLinked = function() return true end
    assertTrue(NS.Compat.ProfessionSkill(TAILOR) == nil, "a linked view: nil")
    m.C_TradeSkillUI.IsTradeSkillLinked = function() return false end
    m.C_TradeSkillUI.IsTradeSkillGuild = function() return true end
    assertTrue(NS.Compat.ProfessionSkill(TAILOR) == nil, "a guild view: nil")
    m.C_TradeSkillUI.GetProfessionInfoByRecipeID = function() return { skillLevel = 150 } end
    assertTrue(NS.Compat.ProfessionSkill(TAILOR) == nil, "a guild view: nil by recipe too")
    m.C_TradeSkillUI.IsTradeSkillGuild = function() return false end
    assertEqual(NS.Compat.ProfessionSkill(TAILOR), 150, "the player's own view reads it")
    m.C_TradeSkillUI.GetProfessionInfoByRecipeID = function() return { skillLevel = 0 } end
    assertTrue(NS.Compat.ProfessionSkill(I.potion) == nil, "a profession the player lacks: nil")
    m.C_TradeSkillUI.GetProfessionInfoByRecipeID = nil
    m.C_TradeSkillUI.GetChildProfessionInfo = function() return { parentProfessionID = 197, skillLevel = 0 } end
    assertTrue(NS.Compat.ProfessionSkill(TAILOR) == nil, "an open skill of 0: nil")
    c.done()
end)

test("recipe card: a degenerate LibKa0s-Recipes record is none, an orange past yellow is clamped, and below orange the chance hides", function()
    -- red under: a 0-max bar reading no skill-ups at every skill for a record with yellow = gray = 0,
    -- bands out of order for a min past yellow, or 100% shown for a recipe that cannot be learned yet
    local c = setup()
    local NS = c.NS
    stubPrices(NS, UNITS, 30)
    assertTrue(NS.Compat.RecipeSkillThresholds(DEGEN) == nil, "yellow = gray = 0: no thresholds")
    NS.Compat.ProfessionSkill = function() return 50 end
    local card = NS.RecipeCard.Recipe(DEGEN)
    assertTrue(card.thresholds == nil and card.chance == nil, "the card has neither")
    local t = NS.Compat.RecipeSkillThresholds(INVERT)
    assertEqual(t.orange, 40, "orange clamped to yellow")
    assertTrue(t.orange <= t.yellow and t.yellow <= t.green and t.green <= t.gray, "the bands in order")
    stubSkill(NS, { orange = 60, yellow = 100, green = 125, gray = 150 }, 50)
    card = NS.RecipeCard.Recipe(PRICED)
    assertTrue(card.thresholds ~= nil and card.skill == 50, "thresholds and a skill")
    assertTrue(card.chance == nil, "below orange: no chance")
    NS.RecipeTree.ShowRecipe(PRICED)
    assertFalse(has(lines(NS), stem(NS.L["Skill-up chance: %d%%"])), "no chance line")
    assertTrue(has(lines(NS), tail(NS.L["%s per craft"])), "the profit reads per craft")
    c.done()
end)

test("recipe card: a skin switch recolors the threshold numbers, and the Mats tree link reads as a link", function()
    -- red under: the band colors baked into the cached lines left at the old skin's after a switch,
    -- or the card's link painted as plain body text
    local c = setup()
    local NS, L = c.NS, c.NS.L
    stubSkill(NS, T100, 110)
    local color, skinColor = { 1, 0, 0 }, NS.SkinColor
    NS.SkinColor = function(token)
        if token == "tc.diffOrange" then return color[1], color[2], color[3] end
        return skinColor(token)
    end
    NS.RecipeTree.ShowRecipe(PRICED)
    assertTrue(has(lines(NS), "|cffff0000"), "the old color:\n" .. lines(NS))
    color = { 0, 0, 1 }
    NS.SkinRepaint()
    assertTrue(has(lines(NS), "|cff0000ff"), "the new color after the switch:\n" .. lines(NS))
    assertFalse(has(lines(NS), "|cffff0000"), "the old color gone")
    local roles, text = {}, NS.Skin.Text
    NS.Skin.Text = function(fs, role)
        roles[fs] = role
        return text(fs, role)
    end
    c.learn(I.dagger)
    NS.RecipeTree.ShowRecipe(MIXED)
    local view = NS.RecipeTree.View()
    rowFor(view, F.blade).select:__fire("OnClick")
    local link
    for _, b in ipairs(view:LineButtons()) do
        if b.Text:GetText() == L["Open in the Mats tree"] then link = b end
    end
    assertTrue(link ~= nil, "the link")
    assertEqual(roles[link.Text], "link", "the link's text role")
    c.done()
end)

test("recipe card: a reagent row picked before the made item loads drops the card's wait", function()
    -- red under: the made item's late ITEM_DATA_LOAD_RESULT rebuilding the reagent card picked since
    local c = setup()
    local NS, m = c.NS, c.m
    stubSkill(NS, T100, 110)
    m.C_Item.GetItemInfo = function() return nil end
    NS.RecipeTree.ShowRecipe(PRICED)
    local view = NS.RecipeTree.View()
    rowFor(view, I.ore).select:__fire("OnClick")
    local builds, reagent = 0, NS.RecipeCard.Reagent
    NS.RecipeCard.Reagent = function(node)
        builds = builds + 1
        return reagent(node)
    end
    m.__fireEvent("ITEM_DATA_LOAD_RESULT", MADE, true)
    m.__fireTimers()
    assertEqual(builds, 0, "nothing rebuilds for the recipe card's item")
    c.done()
end)
