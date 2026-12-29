-- tests/test_recipe_card.lua — the Recipe tree's right pane (v0.2.0's M5, its spec 5): the pure card
-- model (modules/RecipeCard.lua: the skill-up chance, the thresholds, the Use text, the gathered
-- reagents' source lines, the cost table and the profit), its painter (modules/TreeCard.lua: the
-- recipe card for the recipe row, the reagent card for a reagent row, the skill bar) and the late item
-- and spell data that repaint it. Review Focus 3 (missing or degenerate skill data) is here; the window
-- redo's R2 layout cases are tests/test_recipe_card_layout.lua.
--
-- The fixture is tests/card_env.lua's (over tests/tree_env.lua, the kit's invented recipes and
-- ForeverDB rows). Every id is invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local K = dofile("tests/card_env.lua")
local rowFor, texts, PRICED, PARTIAL, TAILOR, BARE = K.rowFor, K.texts, K.PRICED, K.PARTIAL, K.TAILOR, K.BARE
local recipes = K.recipes
local GREEN, MIXED, DEGEN, INVERT, MADE, setup = K.GREEN, K.MIXED, K.DEGEN, K.INVERT, K.MADE, K.setup
local stubSkill, stubPrices, UNITS, T100, lines, has = K.stubSkill, K.stubPrices, K.UNITS, K.T100, K.lines, K.has
local stem, barShown, entries, entryOf, hasHead, I = K.stem, K.barShown, K.entries, K.entryOf, K.hasHead, K.I
local F = K.F

-- `text` with its color escapes taken out (the reagent header's lines are tinted, R8-TC2).
local function plain(text) return (tostring(text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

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
    assertFalse(hasHead(NS, L["Skill-up chance"]), "no chance section")
    assertFalse(hasHead(NS, L["Skill"]), "no skill section")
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
    assertTrue(entryOf(entries(NS), L["Vendor profit"]) ~= nil, "the profit still shows, per craft")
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
    assertFalse(hasHead(NS, NS.L["Skill-up chance"]), "no chance section")
    c.done()
end)

test("recipe card: the card draws no Use text, even for an item with one (round 5c)", function()
    -- red under: the Use text back on the card (round 5c, the owner: "remove the use section")
    local c = setup()
    local NS = c.NS
    c.m.C_Item.GetItemSpell = function(id) if id == I.daggerItem then return "Fixture Spell", 990700 end end
    c.m.C_Spell = c.m.C_Spell or {}
    c.m.C_Spell.GetSpellDescription = function(id) return id == 990700 and "Restores fixture health." or "" end
    assertEqual(NS.Compat.ItemUseText(I.daggerItem), "Restores fixture health.", "the client has one")
    assertTrue(NS.RecipeCard.Recipe(I.dagger).useText == nil, "the model reads none")
    NS.RecipeTree.ShowRecipe(I.dagger)
    assertFalse(has(lines(NS), "Restores fixture health."), "the pane shows none")
    c.done()
end)

test("recipe card: one source line per gathered reagent from ForeverDB; none for vendor or crafted reagents; none before ForeverDB loads", function()
    -- red under: a source line for a vendor or a crafted reagent, more than one per item, or
    -- ForeverDB loaded (or read) by the card before it was loaded
    local c = setup({ noFdb = true })
    local NS = c.NS
    assertEqual(#NS.RecipeCard.Recipe(MIXED).sources, 0, "before ForeverDB: none")
    assertEqual(c.fdb.loads, 0, "and nothing loaded")
    NS.ForeverDB.Available()
    assertEqual(NS.Classify:Primary(F.leather), "gathered", "precondition: the leather is gathered")
    local src = NS.RecipeCard.Recipe(MIXED).sources
    assertEqual(#src, 1, "one line")
    assertEqual(src[1].itemID, F.leather)
    assertTrue(type(src[1].name) == "string" and src[1].name ~= "", "with its name")
    assertTrue(type(src[1].where) == "string" and src[1].where ~= "", "and where it comes from")
    c.done()
end)

test("recipe card: a merged node's zone is kept under all its ids, one look per source (LibKa0s#144)", function()
    -- red under: the zone cache keyed by the first id, so another item's node answers for this one
    local c = setup()
    local NS, picks = c.NS, 0
    NS.Waypoint.Pick = function(_, src) picks = picks + 1 return { mapID = src.ids and 9902 or 9901 } end
    NS.Compat.MapName = function(id) return "Fixture Map " .. id end
    local RC = NS.RecipeCard
    RC.ForgetZones()
    local lone, merged = { kind = "object", id = 990701 }, { kind = "object", id = 990701, ids = { 990701, 990702 } }
    assertEqual(RC.ZoneOf(lone), "Fixture Map 9901")
    assertEqual(RC.ZoneOf(merged), "Fixture Map 9902")
    RC.ZoneOf(lone); RC.ZoneOf(merged)
    assertEqual(picks, 2, "one look each until the zone changes")
    c.done()
end)

test("recipe card: a vein outside the curated table is a mining node with no skill (LibKa0s#144)", function()
    local c = setup()
    local NS, L = c.NS, c.NS.L
    NS.Classify.Primary = function() return "gathered", "mining" end
    NS.Classify.Sources = function() return { { kind = "object", id = 990701, name = "Invented Vein", chance = 0.8 } } end
    NS.Waypoint.Pick = function() return nil end
    NS.RecipeCard.ForgetZones()
    assertEqual(NS.RecipeCard.Gathered(I.ore), L["Mining node"])
    c.done()
end)

test("recipe card: the cost table prices vendor first, then auction; the total sums the priced; the model's profit per skill-up = profit / chance", function()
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
    local es = entries(NS)
    assertEqual(entryOf(es, L["Total"]).right, NS.TreeCard.Coins(74), "the total")
    local sell = entryOf(es, L["Vendor profit"])
    assertTrue(has(sell.right, L["-%s"]:format(NS.Format.Money(14))), "the card's profit per craft (round 5c): " .. sell.right)
    assertEqual(entryOf(es, L["Skill-up chance"]).right, "50%", "the chance")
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
    assertEqual(entryOf(entries(NS), L["Total"]).right, L["%s (partial)"]:format(NS.TreeCard.Coins(74)), "the partial total")
    assertTrue(entryOf(entries(NS), L["Vendor profit"]) == nil, "no profit row while partial:\n" .. text)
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

test("recipe card: late item data repaints the pane", function()
    -- red under: a sell line that never appears once the item loads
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
    assertEqual(entryOf(entries(NS), L["Vendor sell price"]).right, L["no price"], "no sell price yet")
    local before = builds
    sell = 30
    m.__fireEvent("ITEM_DATA_LOAD_RESULT", MADE, true)
    m.__fireTimers()
    assertEqual(builds, before + 1, "one repaint")
    assertTrue(entryOf(entries(NS), L["Vendor sell price"]).right ~= L["no price"], "the sell price:\n" .. lines(NS))
    c.done()
end)

test("recipe card: at gray the profit lines read per craft", function()
    -- red under: a profit per skill-up divided at a chance of 0
    local c = setup()
    local NS, L = c.NS, c.NS.L
    stubPrices(NS, UNITS, 30, 45)
    stubSkill(NS, T100, 160)
    local card = NS.RecipeCard.Recipe(PRICED)
    assertEqual(card.chance, 0)
    assertTrue(card.costs.sell.perSkillUp == nil and card.costs.auction.perSkillUp == nil, "nothing to divide")
    NS.RecipeTree.ShowRecipe(PRICED)
    local es = entries(NS)
    assertTrue(has(entryOf(es, L["Vendor profit"]).right, L["-%s"]:format(NS.Format.Money(14))), "the sell profit per craft")
    assertTrue(entryOf(es, L["Auction price"]).right ~= nil, "the auction line")
    c.done()
end)

test("recipe card: the reagent card shows held and needed in its header, its sources as waypoints on the Sources tab, and the recipes using it on Used in", function()
    -- red under: a reagent row drawing the recipe card, a source row with no waypoint, or no Used in
    -- count (round 3 R3: the old Sources, Price and Recipes sections and the Mats tree link became the
    -- two list tabs, tests/test_reagent_card.lua)
    local c = setup()
    local NS, L = c.NS, c.NS.L
    c.learn(I.dagger)
    c.bags[F.blade] = 1
    NS.ForeverDB.Available()
    local to = {}
    NS.Waypoint.To = function(_, src) to[#to + 1] = src return true end
    NS.Waypoint.Pick = function(_, src) return { mapID = 9901, x = 0.5, y = 0.5, label = src.name } end
    NS.RecipeTree.ShowRecipe(MIXED)
    local view = NS.RecipeTree.View()
    rowFor(view, F.blade).select:__fire("OnClick")
    view.srcPane:__setGeom(390, 2000)   -- the whole list on screen
    view:PaintDetail()
    local card = NS.RecipeCard.Reagent(view:SelectedNode())
    assertEqual(card.itemID, F.blade)
    assertEqual(card.have, 1)
    assertEqual(card.need, 1)
    local text = plain(lines(NS))
    local node = view:SelectedNode()
    local source = NS.Prices.SourceText(node.kind, node.sub, node.itemID)
    assertTrue(has(text, source), "line 1, the source with its price (R8-TC2):\n" .. text)
    assertTrue(has(text, L["held %s · needed %s"]:format(1, 1)), "line 2, held and needed:\n" .. text)
    assertFalse(has(text, " · " .. L["held %s · needed %s"]:format(1, 1)), "no kind before held: one Gathered, not two")
    local waypoint
    for _, r in ipairs(NS.TreeCardList.Rows(view.cardList)) do
        if r.entry and r.entry.src and not waypoint then waypoint = r end
    end
    assertTrue(waypoint ~= nil, "a source row carries its waypoint")
    waypoint.button:__fire("OnClick", "LeftButton")
    assertEqual(#to, 1, "the waypoint goes")
    local tabs = NS.TreeCardList.Tabs(view.cardList)
    assertEqual(tabs.usedIn.count:GetText(), "1", "used in one recipe")
    rowFor(view, I.bar).select:__fire("OnClick")
    assertEqual(NS.TreeCardList.Tabs(view.cardList).usedIn.count:GetText(), "2", "the bar: both users counted")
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
    local herb = view:SelectedNode()
    assertTrue(has(plain(texts(shown)), L["held %s · needed %s"]:format(herb.have, herb.need)), "held and needed")
    assertFalse(has(texts(shown), stem(L["Craft now: %d · after sub-crafts: +%d"])), "no craft counts")
    view:Rows()[1].select:__fire("OnClick")
    assertEqual(NS.TreeCard.Lines(view)[1], "Fixture Dagger", "back on the recipe card")
    c.done()
end)

local roleOf = {}

test("recipe card: a reagent's note (a cycle, the depth cap) shows muted on its card", function()
    -- red under: the window redo's decision 3 taking v0.2.0's gray row text off the row and putting it
    -- nowhere live (the R1 review). Since R3 (spec 6) the row's item tooltip is the need and one hint
    -- line, so the card is the note's one home.
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local TR = NS.TreeRows
    roleOf = {}
    local text = NS.Skin.Text
    NS.Skin.Text = function(fs, role)
        roleOf[fs] = role
        return text(fs, role)
    end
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
        row.node.kind = "crafted"   -- a cycle's and the depth cap's notes are a crafted node's (TreeModel)
        row.select:__fire("OnClick", "LeftButton")
        -- R8-TC2: a crafted reagent's note is the header's first sub-line, in the crafted token
        assertEqual(plain(NS.TreeCard.HeadLines(view)[2]), case.note, case.note .. ": under the card's name")
        local sub = NS.TreeCard.Head(view).sub[1]
        assertTrue(sub:IsShown() and plain(sub:GetText()) == case.note, case.note .. ": painted")
        assertEqual(sub:GetText(), NS.SkinEscape("tc.badgeCrafted", case.note), case.note .. ": in the crafted token")
        assertEqual(roleOf[sub], "muted", case.note .. ": the line's own role muted")
        for _, l in ipairs(TR.ItemExtras(view, row.node)) do
            assertFalse(type(l) == "table" and l.left == case.note, case.note .. ": not repeated in the tooltip")
        end
    end
    c.done()
end)

test("recipe card: building a card never loads ForeverDB", function()
    -- red under: a ForeverDB load out of the card's model (prices, sources, the reagent card)
    local c = setup({ noFdb = true })
    local NS = c.NS
    NS.RecipeCard.Recipe(I.dagger)
    NS.RecipeCard.Recipe(MIXED)
    local node = NS.TreeModel:Build({ recipeID = MIXED }, 1)
    for _, ch in ipairs(node.children) do NS.RecipeCard.Reagent(ch) end
    NS.Prices.Unit(F.blade)
    assertEqual(c.fdb.loads, 0, "nothing loaded")
    c.done()
end)

test("recipe card: the pane's lines never wrap", function()
    -- red under: a line button left word-wrapping (a long line drawn over its neighbors in the
    -- docked pane)
    local c = setup()
    local NS, m = c.NS, c.m
    stubSkill(NS, T100, 110)
    local long = "Restores 455 to 585 health over 21 sec.\nMust remain seated while eating. If you spend at least"
        .. " 10 seconds eating you will become well fed. Fixture words run on long enough to wrap twice more."
    m.C_Item.GetItemSpell = function(id) if id == MADE then return "Fixture Spell", 990703 end end
    m.C_Spell = m.C_Spell or {}
    m.C_Spell.GetSpellDescription = function() return long end
    NS.RecipeTree.ShowRecipe(PRICED)
    local view = NS.RecipeTree.View()
    for _, b in ipairs(view:LineButtons()) do
        assertFalse(b.Text:CanWordWrap(), "no word wrap: " .. tostring(b.Text:GetText()))
        assertEqual(b.Text:GetMaxLines(), 1, "one line")
    end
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
    assertFalse(hasHead(NS, NS.L["Skill-up chance"]), "no chance section")
    assertTrue(entryOf(entries(NS), NS.L["Vendor profit"]) ~= nil, "the profit still shows")
    c.done()
end)

test("recipe card: a skin switch repaints the bar's segments and the loss color (Review Focus 1)", function()
    -- red under: the bar's segment colors, or the loss escape baked into the cached lines, left at
    -- the old skin's after a switch (round 3 R3 retired the card's Mats tree link)
    local c = setup()
    local NS, m = c.NS, c.m
    stubSkill(NS, T100, 110)
    stubPrices(NS, UNITS, 30)
    local color, skinColor = { 1, 0, 0 }, NS.SkinColor
    NS.SkinColor = function(token)
        if token == "tc.diffOrange" or token == "sem.danger" then return color[1], color[2], color[3] end
        return skinColor(token)
    end
    -- the loss escape is LibKa0s-Skin-1.0's Escape (TC-35), which reads the library's own Color
    local skinLib = m.LibStub("LibKa0s-Skin-1.0")
    local libColor = skinLib.Color
    skinLib.Color = function(self, owner, token)
        if token == "tc.diffOrange" or token == "sem.danger" then return color[1], color[2], color[3] end
        return libColor(self, owner, token)
    end
    NS.RecipeTree.ShowRecipe(PRICED)
    local bar = NS.TreeCard.Bar(NS.RecipeTree.View())
    local seg = m.__paint(bar.segs[1]).color
    assertTrue(seg[1] == 1 and seg[3] == 0, "the old orange segment")
    assertTrue(has(lines(NS), "|cffff0000"), "the old loss color:\n" .. lines(NS))
    color = { 0, 0, 1 }
    NS.SkinRepaint()
    seg = m.__paint(bar.segs[1]).color
    assertTrue(seg[1] == 0 and seg[3] == 1, "the new orange segment after the switch")
    assertTrue(has(lines(NS), "|cff0000ff"), "the new loss color after the switch:\n" .. lines(NS))
    assertFalse(has(lines(NS), "|cffff0000"), "the old color gone")
    skinLib.Color = libColor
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

test("recipe card: a Profit / Loss section under Cost, each sale's price and its profit on rows of their own", function()
    -- red under: one row reading "2s -13c", a price and a profit with nothing to tell them apart (round
    -- 5b, the owner: "split them up ... move the sell price to a new section called Profit / Loss")
    local c = setup()
    local NS, L = c.NS, c.NS.L
    stubPrices(NS, UNITS, 30, 45)
    stubSkill(NS, T100, 125)
    NS.RecipeTree.ShowRecipe(PRICED)
    local es = entries(NS)
    local _, reagentsAt = entryOf(es, L["Total"])
    local pl, plAt = entryOf(es, L["Profit / Loss"])
    assertTrue(pl ~= nil and pl.head == true, "a section head")
    assertTrue(plAt > reagentsAt, "under Cost")
    local sell, sellAt = entryOf(es, L["Vendor sell price"])
    assertEqual(sell.right, NS.TreeCard.Coins(60), "the vendor price alone")
    local vp, vpAt = entryOf(es, L["Vendor profit"])
    assertTrue(vpAt > sellAt and vpAt > plAt, "its profit on the next row")
    assertTrue(has(vp.right, NS.TreeCard.Coins(-14)), "the loss per craft: " .. vp.right)
    local auction = entryOf(es, L["Auction price"])
    local net = 45 * 2 * (1 - NS.Constants.PRICES.AUCTION_CUT)
    assertEqual(auction.right, NS.TreeCard.Coins(net), "the auction price alone")
    assertTrue(entryOf(es, L["Auction profit"]) ~= nil, "and its profit")
    c.done()
end)

test("recipe card: RC.Profit, the per-craft profit at the auction house and at a vendor", function()
    -- red under: a profit per skill-up where the recipe list and the row tooltip show per craft, or the
    -- auction value taken before the cut (round 5b)
    local c = setup()
    local NS = c.NS
    stubPrices(NS, UNITS, 30, 45)
    stubSkill(NS, T100, 125)
    local p = NS.RecipeCard.Profit(PRICED)
    assertEqual(p.sell, -14, "30c x 2 less 74c")
    assertTrue(math.abs(p.auction - (45 * 2 * (1 - NS.Constants.PRICES.AUCTION_CUT) - 74)) < 1e-9, "net of the cut")
    assertEqual(p.best, p.auction, "the auction house first")
    assertEqual(p.bestSource, "auction")
    stubPrices(NS, UNITS, 30, nil)
    p = NS.RecipeCard.Profit(PRICED)
    assertEqual(p.best, -14, "no auction data: the vendor's")
    assertEqual(p.bestSource, "vendor")
    p = NS.RecipeCard.Profit(PARTIAL)
    assertTrue(p.best == nil and p.partial, "an unpriced reagent: no profit")
    c.done()
end)

test("recipe card: RC.Profit is memoized per recipe until a price input moves", function()
    -- red under: no memo (every recipe-list row paint re-reads each reagent's ForeverDB sources and
    -- re-ranks its vendors), or a memo that outlives FDB_LOADED, a zone change, a data-source change,
    -- a RecipeFacts invalidation or the stand-down
    local c = setup()
    local NS, m = c.NS, c.m
    NS.Compat.ItemSellPrice = function() return 30 end   -- the made item cached: the answer is final
    assertTrue(NS.ForeverDB.Available(), "precondition: ForeverDB readable")
    local reads, real = 0, NS.ForeverDB.ItemSources
    NS.ForeverDB.ItemSources = function(...) reads = reads + 1 return real(...) end
    local function fresh()
        reads = 0
        NS.RecipeCard.Profit(MIXED)
        return reads
    end
    local first = NS.RecipeCard.Profit(MIXED)
    assertTrue(reads > 0, "precondition: the first Profit reads the reagents' sources")
    assertEqual(fresh(), 0, "a second Profit reads nothing")
    assertTrue(NS.RecipeCard.Profit(MIXED) == first, "the same answer")
    NS.bus:SendMessage(NS.MSG.FDB_LOADED, true)
    assertTrue(fresh() > 0, "FDB_LOADED re-reads")
    assertEqual(fresh(), 0, "and memoizes again")
    m.__fireEvent("ZONE_CHANGED_NEW_AREA")
    assertTrue(fresh() > 0, "a zone change re-reads (the nearest vendor)")
    m.__fireEvent("TRADE_SKILL_DATA_SOURCE_CHANGED")
    assertTrue(fresh() > 0, "a data-source change re-reads (a fresh Auctionator scan)")
    NS.RecipeFacts:Invalidate()
    assertTrue(fresh() > 0, "a RecipeFacts invalidation re-reads")
    NS.SetByPath("enabled", false)
    NS.SetByPath("enabled", true)
    assertTrue(fresh() > 0, "the stand-down drops the memo")
    NS.Compat.ItemSellPrice = function() return nil end   -- the made item not cached yet
    NS.RecipeCard.ForgetProfits()
    NS.RecipeCard.Profit(MIXED)
    assertTrue(fresh() > 0, "an answer waiting on the made item's sell price is not kept")
    NS.ForeverDB.ItemSources = real
    c.done()
end)

test("tree rows: the recipe's band shows no count since the stepper went", function()
    -- red under: a `×1` on the root band (round 5b, the owner: "we removed the count functionality")
    local NS = T.newAddon()
    assertEqual(NS.TreeRows.CountText({ root = true, depth = -1, need = 1 }), "")
    assertEqual(NS.TreeRows.CountText({ depth = 0, have = 0, need = 2 }), "0/2", "a reagent keeps held/needed")
end)

test("recipe card: the total reads Total, no Use section, no profit caption or cut note, the profit per craft", function()
    -- red under: "Reagents" as the total's label, a Use section, "profit per skill-up" or "after the
    -- cut" still drawn (round 5c, the owner), or a profit per skill-up left on the card with no caption
    -- to say so (it would disagree with the row tooltip's per-craft figure)
    local c = setup()
    local NS, L = c.NS, c.NS.L
    stubPrices(NS, UNITS, 30, 45)
    stubSkill(NS, T100, 125)
    NS.RecipeTree.ShowRecipe(PRICED)
    local es = entries(NS)
    assertEqual(entryOf(es, L["Total"]).right, NS.TreeCard.Coins(74), "the total reads Total")
    assertTrue(entryOf(es, L["Reagents"]) == nil, "no Reagents row")
    assertFalse(hasHead(NS, L["Use"]), "no Use section")
    local text = lines(NS)
    assertFalse(has(text, L["profit per skill-up"]) or has(text, L["profit per craft"]), "no caption:\n" .. text)
    assertTrue(entryOf(es, L["Auction price"]).note == nil, "no cut note")
    assertTrue(has(entryOf(es, L["Vendor profit"]).right, NS.TreeCard.Coins(-14)), "per craft: 60 less 74")
    NS.RecipeTree.ShowRecipe(MIXED)
    assertFalse(hasHead(NS, L["Use"]), "a recipe with a Use text: still no section")
    c.done()
end)
