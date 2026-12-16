-- tests/test_tree_model.lua — NS.TreeModel (modules/TreeModel.lua): the Recipe tree's model, a recipe
-- or an item expanded into its reagents and their sub-recipes, and its roll-up (the plan's M5; Review
-- Focus 1's tree half and Review Focus 2's "uncached item").
--
-- Built on the data core's fixture (tests/datacore_env.lua): the kit's invented recipe table
-- (tests/_kit/mock_recipes.lua) unless a case brings its own, and the ForeverDB fake
-- (tests/_kit/mock_foreverdb.lua) where a case reads sources. Every id is invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local FDBK = dofile("tests/_kit/mock_foreverdb.lua")
local I, F = Core.IDS, FDBK.IDS

-- Item names the client has cached: every fixture item, unless a case takes one out.
local function itemNames(m, names)
    m.C_Item = m.C_Item or {}
    m.__itemRequests = {}
    m.C_Item.GetItemNameByID = function(id) return names[id] end
    m.C_Item.RequestLoadItemDataByID = function(id) m.__itemRequests[#m.__itemRequests + 1] = id end
end

local function setup(opts)
    opts = opts or {}
    local names = {}
    for k, v in pairs(I) do names[v] = "Fixture " .. k end
    for k, v in pairs(F) do names[v] = names[v] or ("Fixture " .. k) end
    local c = Core.new(T, { recipes = opts.recipes, inCombat = opts.inCombat, mock = function(m)
        itemNames(m, names)
        if opts.mock then opts.mock(m) end
    end })
    c.names = names
    if opts.preset then
        c.fdb = FDBK.install(c.m, { preset = opts.preset, client = "forever" })
    end
    c.NS.MAT_CATEGORIES[I.herb] = "Herb"
    function c.done()
        if c.fdb then c.fdb.restore() end
        c.fake.restore()
    end
    return c
end

-- The child of `node` holding `itemID`.
local function child(node, itemID)
    for _, ch in ipairs(node.children or {}) do
        if ch.itemID == itemID then return ch end
    end
    return nil
end

-- How deep the tree goes below `node` (0 for a leaf).
local function height(node)
    local h = 0
    for _, ch in ipairs(node.children or {}) do h = math.max(h, 1 + height(ch)) end
    return h
end

test("tree model: scaling by qty", function()
    -- red under: children that ignore the stepper, or a qty read as items rather than crafts
    local c = setup()
    local root = c.NS.TreeModel:Build({ recipeID = I.dagger }, 3)
    assertEqual(root.recipeID, I.dagger, "the root is the recipe")
    assertEqual(root.need, 3, "the root asks for 3 crafts")
    assertEqual(child(root, I.bar).need, 6, "bar x2 per craft")
    assertEqual(child(root, I.herb).need, 3, "herb x1 per craft")
    local again = c.NS.TreeModel:Build({ recipeID = I.dagger }, 1)
    assertEqual(child(again, I.bar).need, 2, "one craft halves nothing: x2")
    c.done()
end)

test("tree model: crafted node expands via madeMin", function()
    -- red under: a sub-recipe scaled by madeMax, by need instead of the shortfall, or by one craft per item
    local c = setup()
    c.learn(I.potion)
    c.bags[I.potionItem] = 1
    local root = c.NS.TreeModel:Build({ recipeID = I.enchant }, 5)
    local potion = child(root, I.potionItem)
    assertEqual(potion.need, 5)
    assertEqual(potion.have, 1)
    assertEqual(potion.kind, "crafted")
    assertEqual(potion.recipeID, I.potion, "the known maker")
    assertTrue(potion.known, "the maker is learned")
    -- short 4, madeMin 2: two batches of herb x2 + vial x1
    assertEqual(child(potion, I.herb).need, 4, "ceil(4 / 2) batches of herb x2")
    assertEqual(child(potion, I.vial).need, 2, "and of vial x1")
    c.done()
end)

test("tree model: an unknown sub-recipe still expands, marked not learned", function()
    -- red under: an unlearned maker hidden (the design: the tree shows unknown sub-recipes too)
    local c = setup()
    local root = c.NS.TreeModel:Build({ recipeID = I.enchant }, 1)
    local potion = child(root, I.potionItem)
    assertEqual(potion.recipeID, I.potion)
    assertFalse(potion.known, "not learned")
    assertTrue(potion.note:find(c.NS.L["not learned"], 1, true) ~= nil, potion.note)
    assertTrue(child(potion, I.herb) ~= nil, "its reagents are listed")
    c.done()
end)

test("tree model: cycle guard", function()
    -- red under: dustA -> dustB -> dustA expanding until the depth cap, or forever
    local c = setup()
    c.learn(I.cycleA, I.cycleB)
    local root = c.NS.TreeModel:Build({ itemID = I.dustA }, 1)
    assertEqual(root.recipeID, I.cycleA)
    local dustB = child(root, I.dustB)
    assertTrue(dustB ~= nil, "dustB is a reagent")
    assertEqual(dustB.recipeID, I.cycleB, "dustB's maker")
    local back = child(dustB, I.dustA)
    assertTrue(back ~= nil, "dustA listed again as dustB's reagent")
    assertEqual(#(back.children or {}), 0, "but never expanded a second time on the path")
    assertTrue(back.cycle == true, "marked as a cycle")
    assertTrue(height(root) <= 2, "finite")
    c.done()
end)

test("tree model: depth cap", function()
    -- red under: sub-recipes expanded past four levels, or tree.depth ignored
    local recipes = {}
    for i = 0, 6 do
        recipes[990900 + i] = { skillLine = 186, made = 990800 + i, madeMin = 1, madeMax = 1,
            name = "Chain " .. i, reagents = { [990800 + i + 1] = 1 } }
    end
    local c = setup({ recipes = recipes })
    for i = 0, 6 do c.learn(990900 + i) end
    local root = c.NS.TreeModel:Build({ recipeID = 990900 }, 1)
    assertEqual(height(root), 5, "the root's reagents plus four levels of sub-recipes")
    c.NS.SetByPath("tree.depth", 2)
    root = c.NS.TreeModel:Build({ recipeID = 990900 }, 1)
    assertEqual(height(root), 3, "tree.depth 2: the reagents plus two levels")
    c.done()
end)

test("tree model: uncached item placeholder then refresh on ITEM_DATA_LOAD_RESULT", function()
    -- red under: a nil name or icon raising, no load request, or a window that never repaints
    local c = setup()
    local NS, m = c.NS, c.m
    c.names[I.herb] = nil
    local root = NS.TreeModel:Build({ recipeID = I.dagger }, 1)
    local herb = child(root, I.herb)
    assertFalse(herb.cached, "the herb is not cached")
    assertEqual(herb.name, NS.L["Loading item %d"]:format(I.herb), "a placeholder name")
    assertTrue(herb.icon ~= nil, "a placeholder icon")
    local asked = false
    for _, id in ipairs(m.__itemRequests) do if id == I.herb then asked = true end end
    assertTrue(asked, "the item's data was requested")
    -- the window shows the placeholder, then the name once the client has it
    NS.RecipeTree.ShowRecipe(I.dagger)
    local function herbRowText()
        for _, row in ipairs(NS.RecipeTree.View():Rows()) do
            if row.node and row.node.itemID == I.herb then return row.name:GetText() end
        end
    end
    assertEqual(herbRowText(), NS.L["Loading item %d"]:format(I.herb))
    c.names[I.herb] = "Fixture Herb"
    m.__fireEvent("ITEM_DATA_LOAD_RESULT", I.herb, true)
    m.__fireTimers()
    assertEqual(herbRowText(), "Fixture Herb", "repainted with the name")
    c.done()
end)

test("tree model: an unrelated item's data loading repaints nothing", function()
    -- red under: every ITEM_DATA_LOAD_RESULT in the session rebuilding the tree
    local c = setup()
    local NS, m = c.NS, c.m
    NS.RecipeTree.ShowRecipe(I.dagger)
    local seen, realNote = 0, NS.Perf.Note
    NS.Perf.Note = function(key) if key == "tree" then seen = seen + 1 end end
    NS.Perf.on = true
    m.__fireEvent("ITEM_DATA_LOAD_RESULT", 123, true)
    m.__fireTimers()
    NS.Perf.on = false
    NS.Perf.Note = realNote
    assertEqual(seen, 0)
    c.done()
end)

test("tree model: rollup gather/buy totals", function()
    -- red under: a satisfied leaf counted, a vendor mat in gather, or no cost on the buy list
    local recipes = {
        [990950] = { skillLine = 164, made = 990960, madeMin = 1, madeMax = 1, name = "Fixture Kit",
            reagents = { [F.ore] = 3, [I.herb] = 2, [I.vial] = 1 } },
    }
    local c = setup({ recipes = recipes, preset = "present" })
    c.NS.Classify:LoadSources()
    c.bags[I.vial] = 5
    local root = c.NS.TreeModel:Build({ recipeID = 990950 }, 2)
    local r = c.NS.TreeModel:Rollup(root)
    assertEqual(#r.buy, 1, "one vendor mat")
    assertEqual(r.buy[1].itemID, F.ore)
    assertEqual(r.buy[1].n, 6, "ore x3 per craft, two crafts")
    assertEqual(r.buy[1].cost, 6 * 60, "at the best vendor's price")
    assertEqual(#r.gather, 1, "the vial is held: only the herb is left to get")
    assertEqual(r.gather[1].itemID, I.herb)
    assertEqual(r.gather[1].n, 4)
    assertEqual(r.craftNow, 0)
    c.done()
end)

test("tree model: vendor prices read the same through NS.Prices.Vendor", function()
    -- red under: the model pricing a vendor through a copy of its own (v0.2.0's M5 moved it to
    -- modules/Prices.lua), or the vendor note and the buy cost reading different prices
    local recipes = {
        [990950] = { skillLine = 164, made = 990960, madeMin = 1, madeMax = 1, name = "Fixture Kit",
            reagents = { [F.ore] = 3 } },
    }
    local c = setup({ recipes = recipes, preset = "present" })
    local NS = c.NS
    NS.Classify:LoadSources()
    local asked = {}
    local vendor = NS.Prices.Vendor
    NS.Prices.Vendor = function(id)
        asked[#asked + 1] = id
        return vendor(id)
    end
    local root = NS.TreeModel:Build({ recipeID = 990950 }, 2)
    local ore = child(root, F.ore)
    assertEqual(ore.note, NS.L["Vendor · %s"]:format(NS.Format.Money(60)), "the note at the best vendor's price")
    assertEqual(NS.TreeModel:Rollup(root).buy[1].cost, 6 * 60, "the roll-up at the same price")
    assertTrue(#asked >= 2, "both through NS.Prices.Vendor")
    for _, id in ipairs(asked) do assertEqual(id, F.ore) end
    assertEqual(vendor(F.ore), 60, "the moved function answers the old figure")
    c.done()
end)

test("tree model: rollup counts a crafted reagent's own reagents, not the reagent", function()
    -- red under: the crafted bar on the gather list as well as the ore it is smelted from
    local c = setup()
    c.learn(I.smelt)
    local r = c.NS.TreeModel:Rollup(c.NS.TreeModel:Build({ recipeID = I.dagger }, 1))
    local got = {}
    for _, e in ipairs(r.gather) do got[e.itemID] = e.n end
    for _, e in ipairs(r.buy) do got[e.itemID] = e.n end
    assertEqual(got[I.bar], nil, "the bar is crafted")
    assertEqual(got[I.ore], 2, "two bars' worth of ore")
    assertEqual(got[I.herb], 1)
    c.done()
end)

test("tree model: an unlearned sub-recipe's mats are not to buy or gather, its item is", function()
    -- red under: the roll-up and the tracker's leaves looking through a maker the player has not
    -- learned, so the footer lists mats its own "Add to shopping list" then refuses to add
    local c = setup()
    local root = c.NS.TreeModel:Build({ recipeID = I.enchant }, 1)
    local r = c.NS.TreeModel:Rollup(root)
    local got = {}
    for _, e in ipairs(r.gather) do got[e.itemID] = e.n end
    for _, e in ipairs(r.buy) do got[e.itemID] = e.n end
    assertEqual(got[I.herb], nil, "the potion cannot be made here, so its herb is no use")
    assertEqual(got[I.vial], nil, "nor its vial")
    assertEqual(got[I.potionItem], 1, "the potion itself is what the player must obtain")
    local leaves = c.NS.TreeModel:Leaves(root)
    assertEqual(#leaves, 1, "one leaf: the potion")
    assertEqual(leaves[1].itemID, I.potionItem)
    assertTrue(child(child(root, I.potionItem), I.herb) ~= nil, "the tree still draws its reagents")
    c.learn(I.potion)
    r = c.NS.TreeModel:Rollup(c.NS.TreeModel:Build({ recipeID = I.enchant }, 1))
    got = {}
    for _, e in ipairs(r.gather) do got[e.itemID] = e.n end
    for _, e in ipairs(r.buy) do got[e.itemID] = e.n end
    assertEqual(got[I.herb], 2, "once learned, its herb")
    assertEqual(got[I.potionItem], nil)
    c.done()
end)

test("tree model: rollup's after sub-crafts reads the gain when the bags already make one", function()
    -- red under: afterSub taken from Evaluate's extra, so the footer reads +0 once now >= 1
    local c = setup()
    c.learn(I.smelt)
    c.bags[I.bar], c.bags[I.herb], c.bags[I.ore] = 2, 3, 4
    local r = c.NS.TreeModel:Rollup(c.NS.TreeModel:Build({ recipeID = I.dagger }, 1))
    assertEqual(r.craftNow, 1)
    assertEqual(r.afterSub, 2, "two more daggers once the ore is smelted")
    c.done()
end)

test("tree model: shared reagent across two parents is counted once", function()
    -- red under: each node comparing the whole bag count against its own need, so 4 X cover 3 + 3
    local recipes = {
        [990970] = { skillLine = 164, made = 990980, madeMin = 1, madeMax = 1, name = "Fixture Top",
            reagents = { [990981] = 1, [990982] = 1 } },
        [990971] = { skillLine = 164, made = 990981, madeMin = 1, madeMax = 1, name = "Fixture A",
            reagents = { [990983] = 3 } },
        [990972] = { skillLine = 164, made = 990982, madeMin = 1, madeMax = 1, name = "Fixture B",
            reagents = { [990983] = 3 } },
    }
    local c = setup({ recipes = recipes })
    c.learn(990971, 990972)   -- the roll-up looks through learned makers only (review F-002)
    c.bags[990983] = 4
    local root = c.NS.TreeModel:Build({ recipeID = 990970 }, 1)
    local xa = child(child(root, 990981), 990983)
    local xb = child(child(root, 990982), 990983)
    assertEqual(xa.have + xb.have, 4, "the four X are handed out once between the two parents")
    assertFalse(xa.satisfied and xb.satisfied, "both cannot be covered")
    local r = c.NS.TreeModel:Rollup(root)
    local got = {}
    for _, e in ipairs(r.gather) do got[e.itemID] = e.n end
    assertEqual(got[990983], 2, "6 needed, 4 held: 2 to gather")
    c.done()
end)

test("tree model: a held node's display-only children consume no stock", function()
    -- red under: the sub-recipe of a held bar eating the ore a later reagent needs
    local recipes = {
        [990970] = { skillLine = 164, made = 990980, madeMin = 1, madeMax = 1, name = "Fixture Top",
            reagents = { [990981] = 1, [990983] = 2 } },
        [990971] = { skillLine = 164, made = 990981, madeMin = 1, madeMax = 1, name = "Fixture A",
            reagents = { [990983] = 2 } },
    }
    local c = setup({ recipes = recipes })
    c.bags[990981] = 1
    c.bags[990983] = 2
    local root = c.NS.TreeModel:Build({ recipeID = 990970 }, 1)
    assertTrue(child(root, 990981).satisfied, "A is held")
    local x = child(root, 990983)
    assertEqual(x.have, 2, "the X under the held A took nothing from the pool")
    assertTrue(x.satisfied)
    c.done()
end)

test("tree model: an uncached item is requested once a session, and a failed load is not asked again", function()
    -- red under: every rebuild requesting every uncached id again (a failed id loops forever)
    local c = setup()
    local NS, m = c.NS, c.m
    c.names[I.herb] = nil
    NS.TreeModel:Build({ recipeID = I.dagger }, 1)
    NS.TreeModel:Build({ recipeID = I.dagger }, 2)
    local n = 0
    for _, id in ipairs(m.__itemRequests) do if id == I.herb then n = n + 1 end end
    assertEqual(n, 1, "asked once")
    NS.RecipeTree.ShowRecipe(I.dagger)
    local seen, realNote = 0, NS.Perf.Note
    NS.Perf.Note = function(key) if key == "tree" then seen = seen + 1 end end
    NS.Perf.on = true
    for _ = 1, 3 do
        m.__fireEvent("ITEM_DATA_LOAD_RESULT", I.herb, false)
        m.__fireTimers()
    end
    NS.Perf.on = false
    NS.Perf.Note = realNote
    assertEqual(seen, 0, "a failed load rebuilds nothing")
    n = 0
    for _, id in ipairs(m.__itemRequests) do if id == I.herb then n = n + 1 end end
    assertEqual(n, 1, "and is not requested again")
    local herb = child(NS.TreeModel:Build({ recipeID = I.dagger }, 1), I.herb)
    assertEqual(herb.name, NS.L["Unknown item %d"]:format(I.herb), "a failed item reads Unknown")
    assertTrue(NS.TreeModel:Build({ recipeID = I.dagger }, 1).pending[I.herb] == nil, "and waits on nothing")
    c.done()
end)

-- ── used in (the plan's M6: a mats-bar slot's click) ────────────────────────────────────────

test("tree model: a used-in root lists the recipes that use the item, known first", function()
    -- red under: ByReagent's ascending order kept with a known recipe behind an unknown one, or
    -- the root expanded as a crafting tree
    local c = setup()
    c.bags[I.herb] = 3
    local root = c.NS.TreeModel:Build({ itemID = I.herb, usedIn = true }, 1)
    assertTrue(root.root and root.usedIn, "a used-in root")
    assertEqual(root.itemID, I.herb)
    assertEqual(root.have, 3)
    assertEqual(#root.children, 2, "the potion and the dagger use the herb")
    assertEqual(root.children[1].recipeID, I.potion, "ascending while neither is known")
    c.learn(I.dagger)
    root = c.NS.TreeModel:Build({ itemID = I.herb, usedIn = true }, 1)
    local first, second = root.children[1], root.children[2]
    assertEqual(first.recipeID, I.dagger, "the known recipe first")
    assertTrue(first.known)
    assertEqual(first.name, "Fixture Dagger", "the recipe's name")
    assertEqual(first.itemID, I.daggerItem, "and what it makes")
    assertEqual(first.need, 1, "the dagger takes one herb a craft")
    assertTrue(first.satisfied, "three held")
    assertEqual(second.recipeID, I.potion)
    assertFalse(second.known)
    assertEqual(second.need, 2)
    assertEqual(#first.children, 0, "a recipe row does not expand")
    local r = c.NS.TreeModel:Rollup(root)
    assertEqual(#r.gather + #r.buy, 0, "a used-in root has nothing to gather or buy")
    c.done()
end)

test("tree model: a used-in row whose per-craft amount is unknown is never a green 0/0", function()
    -- red under: per-craft 0 read as satisfied (have >= 0) and noted "Uses 0"
    local c = setup()
    c.bags[I.herb] = 3
    local RF = c.NS.RecipeFacts
    local get = RF.Get
    local get2 = c.NS.Recipes.Get
    RF.Get = function() return nil end
    local root = c.NS.TreeModel:Build({ itemID = I.herb, usedIn = true }, 1)
    local row = root.children[1]
    assertTrue(row.need > 0, "with no facts the library record still names the per-craft amount")
    assertTrue(row.satisfied, "three held covers it")
    c.NS.Recipes.Get = function() return nil end
    root = c.NS.TreeModel:Build({ itemID = I.herb, usedIn = true }, 1)
    row = root.children[1]
    assertEqual(row.need, 0)
    assertFalse(row.satisfied, "an unknown amount is not satisfied")
    assertTrue(row.unknownNeed, "flagged unknown")
    assertEqual(row.note:sub(1, #c.NS.L["Uses ?"]), c.NS.L["Uses ?"], "noted with a question mark")
    RF.Get, c.NS.Recipes.Get = get, get2
    c.done()
end)

test("tree model: one recipe using the item reads in the singular", function()
    -- red under: "Used in 1 recipes"
    local c = setup()
    local by = c.NS.Recipes.ByReagent
    c.NS.Recipes.ByReagent = function() return { I.dagger } end
    local root = c.NS.TreeModel:Build({ itemID = I.herb, usedIn = true }, 1)
    assertEqual(root.note, c.NS.L["Used in %d recipe"]:format(1))
    c.NS.Recipes.ByReagent = by
    c.done()
end)

test("tree model: an item no recipe uses has an empty used-in root", function()
    local c = setup()
    local root = c.NS.TreeModel:Build({ itemID = I.daggerItem, usedIn = true }, 1)
    assertEqual(#root.children, 0)
    assertEqual(root.note, c.NS.L["Used in no recipe"])
    c.done()
end)

test("tree model: a mat root is one band with no children, keyed m<id>", function()
    -- red under: the mat view (round 3 R3) listing the recipes as rows (that is the card's Used in
    -- tab), or a root keyed like a used-in or an item root
    local c = setup()
    c.bags[I.herb] = 3
    local root = c.NS.TreeModel:Build({ itemID = I.herb, mat = true }, 1)
    assertEqual(root.key, "m" .. I.herb, "keyed m<id>")
    assertEqual(root.depth, -1, "the tree's header band")
    assertTrue(root.mat == true and root.root == true, "a mat root")
    assertEqual(#root.children, 0, "no children")
    assertEqual(root.itemID, I.herb)
    assertEqual(root.have, 3, "what the bags hold")
    assertTrue(root.recipeID == nil, "no recipe: the reagent card, not the recipe card")
    assertEqual(#c.NS.TreeModel:Leaves(root), 0, "nothing to gather or buy")
    c.done()
end)

test("tree model: with Loot History, the roll-up fetches what the bank and alts hold before gathering or buying, and a short node carries them", function()
    -- red under: the footer asking to buy or gather what the bank or an alt already holds (TradeCraft
    -- #1, #3), a fetch counted past the shortfall, or the Have cell's held/needed taking the bank
    local recipes = {
        [990950] = { skillLine = 164, made = 990960, madeMin = 1, madeMax = 1, name = "Fixture Kit",
            reagents = { [F.ore] = 3, [I.herb] = 2, [I.vial] = 1 } },
    }
    local c = setup({ recipes = recipes, preset = "present" })
    local NS = c.NS
    NS.Classify:LoadSources()
    c.m.LootHistory = { API = { v1 = {
        IsAvailable = function() return true end,
        HolderInfo = function(h) return { name = h, isCurrent = h == "Me" } end,
        ItemCount = function(id)
            local per = { [F.ore] = { Me = { bank = 4 } }, [I.herb] = { Alt = { bags = 10 } } }
            return 0, per[id] or {}
        end,
    } } }
    c.bags[I.vial] = 5
    local root = NS.TreeModel:Build({ recipeID = 990950 }, 2)
    local r = NS.TreeModel:Rollup(root)
    assertEqual(r.buy[1].n, 2, "ore: 6 needed, 4 in the bank, 2 to buy")
    assertEqual(r.buy[1].cost, 2 * 60, "priced on what is left")
    assertEqual(#r.gather, 0, "the herb: 4 needed, the alt holds 10")
    local fetched = 0
    for _, e in ipairs(r.fetch) do fetched = fetched + e.n end
    assertEqual(fetched, 8, "4 ore + 4 herbs to fetch")
    local ore
    for _, ch in ipairs(root.children) do if ch.itemID == F.ore then ore = ch end end
    assertEqual(ore.have, 0, "held/needed stays the bags")
    assertEqual(ore.bank, 4)
    assertEqual(ore.alts, 0)
    c.m.LootHistory = nil
    r = NS.TreeModel:Rollup(NS.TreeModel:Build({ recipeID = 990950 }, 2))
    assertEqual(r.buy[1].n, 6, "no Loot History: the bags alone")
    assertEqual(#r.fetch, 0)
    c.done()
end)
