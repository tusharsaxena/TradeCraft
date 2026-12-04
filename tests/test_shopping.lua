-- tests/test_shopping.lua — the vendor shopping list (the plan's M7): NS.Shopping (modules/Shopping.lua:
-- the per-character list fed by SHOP_ADD, vendor leaves only, and the merchant match) and
-- NS.ShoppingWindow (modules/ShoppingWindow.lua: "Buy missing mats" beside the merchant, a checkbox
-- per row, a total, Later and Buy). BuyMerchantItem runs only inside the Buy button's click, never in
-- combat, once per checked row, after the merchant index is checked again.
--
-- The merchant is a fake (C_MerchantFrame.GetItemInfo, GetMerchantNumItems, GetMerchantItemID,
-- GetMerchantItemMaxStack, a recording BuyMerchantItem and a MerchantFrame). Every id is invented
-- (990000+): the ore is the ForeverDB fake's vendor item (60c at the fixture vendor).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local FDBK = dofile("tests/_kit/mock_foreverdb.lua")
local I, F = Core.IDS, FDBK.IDS

local KIT, BLADE_KIT = 990950, 990951
local RECIPES = {
    -- ore x3 (a vendor mat), herb x2 (gathered), vial x1
    [KIT] = { skillLine = 164, made = 990960, madeMin = 1, madeMax = 1, name = "Fixture Kit",
        reagents = { [F.ore] = 3, [I.herb] = 2, [I.vial] = 1 } },
    -- ore x1 and the blade (another vendor mat)
    [BLADE_KIT] = { skillLine = 164, made = 990961, madeMin = 1, madeMax = 1, name = "Fixture Blade Kit",
        reagents = { [F.ore] = 1, [F.blade] = 1 } },
}

-- The fake merchant: `M.items` is its list, { id, price, qty, avail, max } each.
local function merchant(m, M)
    M.items, M.buys = M.items or {}, {}
    m.GetMerchantNumItems = function() return #M.items end
    m.GetMerchantItemID = function(i) return M.items[i] and M.items[i].id end
    m.C_MerchantFrame = {
        GetItemInfo = function(i)
            local it = M.items[i]
            if not it then return nil end
            return { name = "Fixture " .. it.id, price = it.price or 60, stackCount = it.qty or 1,
                     numAvailable = it.avail or -1, isPurchasable = it.purchasable ~= false }
        end,
    }
    m.GetMerchantItemMaxStack = function(i) return M.items[i] and (M.items[i].max or 20) end
    m.BuyMerchantItem = function(i, q) M.buys[#M.buys + 1] = { i, q } end
    local mf = m.CreateFrame("Frame", "MerchantFrame", m.UIParent)
    mf:Hide()
    m.MerchantFrame = mf
    function M.open()
        mf:Show()
        m.__fireEvent("MERCHANT_SHOW")
    end
    function M.close()
        mf:Hide()
        m.__fireEvent("MERCHANT_CLOSED")
    end
end

local function setup(opts)
    opts = opts or {}
    local M = { items = opts.items }
    local c = Core.new(T, { recipes = RECIPES, inCombat = opts.inCombat, mock = function(m)
        merchant(m, M)
        m.C_Item = m.C_Item or {}
        m.C_Item.GetItemNameByID = function(id) return "Fixture " .. tostring(id) end
    end })
    c.M = M
    c.fdb = FDBK.install(c.m, { preset = "present", client = "forever" })
    if opts.load ~= false then c.NS.Classify:LoadSources() end
    c.NS.MAT_CATEGORIES[I.herb] = "Herb"
    c.changed = 0
    local target = c.NS.NewBusTarget()
    target:RegisterMessage(c.NS.MSG.SHOP_CHANGED, function() c.changed = c.changed + 1 end)
    function c.entry(itemID)
        for _, e in ipairs(c.NS.Shopping:List()) do if e.itemID == itemID then return e end end
    end
    function c.rows() return c.NS.ShoppingWindow.Rows() end
    function c.row(itemID)
        for _, r in ipairs(c.rows()) do
            if c.NS.ShoppingWindow.Info(r).itemID == itemID then return r end
        end
    end
    function c.buy() c.NS.ShoppingWindow.BuyButton():__fire("OnClick", "LeftButton") end
    function c.done()
        c.fdb.restore()
        c.fake.restore()
    end
    return c
end

test("shopping only vendor leaves", function()
    -- red under: a gathered or held reagent on the list, or the need rather than the shortfall
    local c = setup()
    c.bags[I.vial] = 5
    c.bags[F.ore] = 2
    c.NS.Shopping:Add(KIT, 2)
    local list = c.NS.Shopping:List()
    assertEqual(#list, 1, "the ore alone (the herb is gathered, the vial held)")
    assertEqual(list[1].itemID, F.ore)
    assertEqual(list[1].n, 4, "6 needed, 2 held")
    assertEqual(list[1]["for"][1], KIT, "the recipe it is for")
    assertEqual(c.changed, 1, "SHOP_CHANGED once")
    c.done()
end)

test("shopping: adds merge, each recipe named once", function()
    local c = setup()
    c.NS.Shopping:Add(KIT, 1)
    c.NS.Shopping:Add(KIT, 1)
    c.NS.Shopping:Add(BLADE_KIT, 1)
    local ore = c.entry(F.ore)
    assertEqual(ore.n, 3 + 3 + 1)
    assertEqual(#ore["for"], 2, "the kit and the blade kit")
    assertTrue(c.entry(F.blade) ~= nil, "the blade is a vendor mat too")
    c.done()
end)

test("shopping: SHOP_ADD from the tree footer or a badge button adds through the bus", function()
    local c = setup()
    c.NS.bus:SendMessage(c.NS.MSG.SHOP_ADD, KIT, 2)
    assertEqual(c.entry(F.ore).n, 6)
    c.done()
end)

test("shopping: an add is where the player asked, so it may load ForeverDB, never in combat", function()
    local c = setup({ load = false })
    c.m.inCombat = true
    c.NS.Shopping:Add(KIT, 1)
    assertEqual(c.fdb.loads, 0, "no load in combat")
    assertEqual(#c.NS.Shopping:List(), 0, "no vendor known without ForeverDB")
    c.m.inCombat = false
    c.NS.Shopping:Add(KIT, 1)
    assertEqual(c.entry(F.ore).n, 3, "loaded on the click, out of combat")
    c.done()
end)

test("shopping: Remove and Clear", function()
    local c = setup()
    c.NS.Shopping:Add(BLADE_KIT, 1)
    c.NS.Shopping:Remove(F.ore)
    assertEqual(c.entry(F.ore), nil)
    assertTrue(c.entry(F.blade) ~= nil)
    c.NS.Shopping:Clear()
    assertEqual(#c.NS.Shopping:List(), 0)
    c.done()
end)

test("merchant match caps at available", function()
    -- red under: a limited-stock item matched for more than the vendor has
    local c = setup({ items = { { id = I.herb }, { id = F.ore, price = 120, qty = 2, avail = 4 } } })
    c.NS.Shopping:Add(KIT, 2)
    local matches = c.NS.Shopping:OnMerchantShow()
    assertEqual(#matches, 1)
    local m1 = matches[1]
    assertEqual(m1.itemID, F.ore)
    assertEqual(m1.index, 2)
    assertEqual(m1.n, 4, "6 wanted, 4 in stock")
    assertEqual(m1.available, 4)
    assertEqual(m1.price, 60, "the price is per item (120 for a stack of 2)")
    c.M.items[2].avail = -1
    assertEqual(c.NS.Shopping:OnMerchantShow()[1].n, 6, "unlimited stock")
    c.done()
end)

test("BuyMerchantItem never called without click", function()
    -- red under: a buy on MERCHANT_SHOW, on a refresh, on Later, or in a loop past the checked rows
    local c = setup({ items = { { id = F.ore } } })
    c.NS.Shopping:Add(KIT, 2)
    c.M.open()
    assertTrue(c.NS.ShoppingWindow.IsShown(), "auto-opened: the vendor sells the ore")
    c.bump()
    c.NS.ShoppingWindow.Refresh()
    c.NS.ShoppingWindow.LaterButton():__fire("OnClick", "LeftButton")
    assertFalse(c.NS.ShoppingWindow.IsShown(), "Later closes it")
    assertEqual(#c.M.buys, 0, "nothing bought without the Buy click")
    c.NS.ShoppingWindow.Show(c.NS.Shopping:OnMerchantShow())
    c.buy()
    assertEqual(#c.M.buys, 1, "one buy for the one checked row")
    assertEqual(c.M.buys[1][1], 1)
    assertEqual(c.M.buys[1][2], 6)
    assertEqual(c.entry(F.ore), nil, "bought: off the list")
    c.done()
end)

test("shopping: Buy passes min(n, available, maxStack) and keeps the rest listed", function()
    local c = setup({ items = { { id = F.ore, max = 20 } } })
    c.NS.Shopping:Add(KIT, 10)
    c.M.open()
    c.buy()
    assertEqual(c.M.buys[1][2], 20, "a stack at most")
    assertEqual(c.entry(F.ore).n, 10, "30 wanted, 20 bought")
    c.done()
end)

test("shopping: Buy checks the merchant index again before buying", function()
    local c = setup({ items = { { id = F.ore } } })
    c.NS.Shopping:Add(KIT, 1)
    c.M.open()
    table.insert(c.M.items, 1, { id = I.herb })   -- the list moved under the open window
    c.buy()
    assertEqual(#c.M.buys, 1)
    assertEqual(c.M.buys[1][1], 2, "bought at the ore's new index, never the herb's")
    c.NS.Shopping:Add(KIT, 1)
    c.NS.ShoppingWindow.Show(c.NS.Shopping:OnMerchantShow())
    c.M.items = { { id = I.herb } }               -- the vendor no longer sells it
    c.buy()
    assertEqual(#c.M.buys, 1, "nothing bought for an item the vendor stopped selling")
    c.done()
end)

test("shopping: Buy refuses in combat and buys no unchecked row", function()
    local c = setup({ items = { { id = F.ore }, { id = F.blade } } })
    c.NS.Shopping:Add(BLADE_KIT, 1)
    c.M.open()
    c.m.inCombat = true
    local before = #c.m.__printed()
    c.buy()
    assertEqual(#c.M.buys, 0, "never in combat")
    assertEqual(#c.m.__printed(), before + 1, "one line says why")
    c.m.inCombat = false
    c.row(F.blade).check:__fire("OnClick", "LeftButton")   -- unticked
    assertFalse(c.NS.ShoppingWindow.Info(c.row(F.blade)).checked)
    c.buy()
    assertEqual(#c.M.buys, 1, "only the checked row")
    assertEqual(c.M.buys[1][1], 1, "the ore")
    c.done()
end)

test("shopping: rows the vendor does not sell are grayed, not sold here", function()
    local c = setup({ items = { { id = F.ore } } })
    c.NS.Shopping:Add(BLADE_KIT, 1)
    c.M.open()
    assertEqual(#c.rows(), 2, "every listed item")
    local blade = c.NS.ShoppingWindow.Info(c.row(F.blade))
    assertFalse(blade.sold, "not sold here")
    assertFalse(blade.checked)
    assertFalse(c.row(F.blade).check:IsEnabled(), "its box is off")
    assertTrue(c.row(F.blade).note:GetText():find(c.NS.L["not sold here"], 1, true) ~= nil)
    local ore = c.NS.ShoppingWindow.Info(c.row(F.ore))
    assertTrue(ore.sold and ore.checked, "the ore is sold and ticked")
    assertEqual(c.NS.ShoppingWindow.Total(), 60, "the total of the checked rows")
    assertEqual(c.NS.ShoppingWindow.BuyButton().Text:GetText(), c.NS.L["Buy %d item"]:format(1), "singular")
    c.done()
end)

test("shopping: auto-open only if the vendor sells something on the list (setting)", function()
    local c = setup({ items = { { id = I.herb } } })
    c.NS.Shopping:Add(KIT, 1)
    c.M.open()
    assertFalse(c.NS.ShoppingWindow.IsShown(), "nothing on the list sold here")
    c.M.close()
    c.M.items = { { id = F.ore } }
    c.NS.SetByPath("shop.autoOpen", false)
    c.M.open()
    assertFalse(c.NS.ShoppingWindow.IsShown(), "auto-open off")
    c.NS.Slash:OnSlash("shop")
    assertTrue(c.NS.ShoppingWindow.IsShown(), "`/tc shop` opens it")
    c.M.close()
    assertFalse(c.NS.ShoppingWindow.IsShown(), "the merchant closing takes it down")
    c.done()
end)

test("shopping: the window comes down with the addon", function()
    local c = setup({ items = { { id = F.ore } } })
    c.NS.Shopping:Add(KIT, 1)
    c.M.open()
    c.NS.SetByPath("enabled", false)
    assertFalse(c.NS.ShoppingWindow.IsShown())
    c.buy()
    assertEqual(#c.M.buys, 0, "a stood-down Buy buys nothing")
    c.NS.SetByPath("enabled", true)
    c.done()
end)

test("shopping: uncached item", function()
    -- Review Focus 2: a placeholder, then the name once ITEM_DATA_LOAD_RESULT says it loaded
    local c = setup({ items = { { id = F.ore } } })
    local names = {}
    c.m.C_Item.GetItemNameByID = function(id) return names[id] end
    c.m.C_Item.RequestLoadItemDataByID = function() end
    c.NS.Shopping:Add(KIT, 1)
    c.M.open()
    assertTrue(c.row(F.ore).name:GetText():find(c.NS.L["Loading item %d"]:format(F.ore), 1, true) ~= nil)
    names[F.ore] = "Invented Ore"
    c.m.__fireEvent("ITEM_DATA_LOAD_RESULT", F.ore, true)
    c.m.__fireTimers()
    assertTrue(c.row(F.ore).name:GetText():find("Invented Ore", 1, true) ~= nil, "repainted")
    c.done()
end)

test("shopping: ForeverDB missing, failing or reshaped lists nothing and raises nothing", function()
    -- Review Focus 5: no vendor is known without ForeverDB, so no mat is a vendor mat
    for _, preset in ipairs({ "missing", "loadfails", "reshaped" }) do
        local c = Core.new(T, { recipes = RECIPES })
        local fdb = FDBK.install(c.m, { preset = preset, client = "forever" })
        c.NS.Shopping:Add(KIT, 1)
        assertEqual(#c.NS.Shopping:List(), 0, preset)
        fdb.restore()
        c.fake.restore()
    end
end)
