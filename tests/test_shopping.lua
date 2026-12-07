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

local KIT, BLADE_KIT, CASING, SHELL = 990950, 990951, 990952, 990953
local RECIPES = {
    -- a casing from ore x2, and a shell from one casing: the casing is a crafted sub-reagent
    [CASING] = { skillLine = 164, made = 990962, madeMin = 1, madeMax = 1, name = "Fixture Casing",
        reagents = { [F.ore] = 2 } },
    [SHELL] = { skillLine = 164, made = 990963, madeMin = 1, madeMax = 1, name = "Fixture Shell",
        reagents = { [990962] = 1 } },
    -- ore x3 (a vendor mat), herb x2 (gathered), vial x1
    [KIT] = { skillLine = 164, made = 990960, madeMin = 1, madeMax = 1, name = "Fixture Kit",
        reagents = { [F.ore] = 3, [I.herb] = 2, [I.vial] = 1 } },
    -- ore x1 and the blade (another vendor mat)
    [BLADE_KIT] = { skillLine = 164, made = 990961, madeMin = 1, madeMax = 1, name = "Fixture Blade Kit",
        reagents = { [F.ore] = 1, [F.blade] = 1 } },
}

-- The fake merchant: `M.items` is its list, { id, price, qty, avail, max } each (avail counts bundles
-- of qty). A buy lands in `M.bags` (the case's bags) unless `M.deliver` is false (a refused buy);
-- the case bumps the bag generation to see it, as BAG_UPDATE_DELAYED would.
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
    m.BuyMerchantItem = function(i, q)
        M.buys[#M.buys + 1] = { i, q }
        local it = M.items[i]
        if it and M.deliver ~= false and M.bags then M.bags[it.id] = (M.bags[it.id] or 0) + q end
    end
    m.GetMoney = function() return M.money or 1000000 end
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
    M.bags = c.bags
    local data = FDBK.fixture()
    if opts.edit then opts.edit(data) end
    c.fdb = FDBK.install(c.m, { preset = "present", client = "forever", data = data })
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

test("shopping: a gathered herb some vendor also sells is not to buy", function()
    -- red under: any vendor listing (limited or not) outranking the Herb category, so the herb lands
    -- on the list (the in-game Earthroot / Peacebloom / Silverleaf report)
    local c = setup({ edit = function(d)
        d.vend[I.herb] = { F.vendor, F.trainer }
        d.vendx[F.vendor][I.herb] = { p = 20, s = 4 }
    end })
    c.NS.Shopping:Add(KIT, 1)
    assertTrue(c.entry(F.ore) ~= nil, "the ore is still to buy")
    assertTrue(c.entry(I.herb) == nil, "the herb is gathered, not bought")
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

test("shopping: an add refused in combat lands when combat ends", function()
    -- red under: the refused add dropped (the chat line promises it waits), or replayed twice
    local c = setup()
    c.m.inCombat = true
    c.NS.Shopping:Add(KIT, 1)
    assertEqual(#c.NS.Shopping:List(), 0, "nothing added in combat")
    c.m.inCombat = false
    c.m.__fireEvent("PLAYER_REGEN_ENABLED")
    assertEqual(c.entry(F.ore).n, 3, "the waiting add lands once the fight ends")
    c.m.__fireEvent("PLAYER_REGEN_ENABLED")
    assertEqual(c.entry(F.ore).n, 3, "and only once")
    c.done()
end)

test("shopping: an add waiting on combat is dropped by the stand-down", function()
    -- red under: the queue surviving a disable and landing after the addon comes back
    local c = setup()
    c.m.inCombat = true
    c.NS.Shopping:Add(KIT, 1)
    c.NS.SetByPath("enabled", false)
    c.m.inCombat = false
    c.NS.SetByPath("enabled", true)
    c.m.__fireEvent("PLAYER_REGEN_ENABLED")
    assertEqual(#c.NS.Shopping:List(), 0, "the stand-down cleared the waiting add")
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
    local c = setup({ items = { { id = I.herb }, { id = F.ore, price = 120, qty = 2, avail = 2 } } })
    c.NS.Shopping:Add(KIT, 2)
    local matches = c.NS.Shopping:OnMerchantShow()
    assertEqual(#matches, 1)
    local m1 = matches[1]
    assertEqual(m1.itemID, F.ore)
    assertEqual(m1.index, 2)
    assertEqual(m1.n, 4, "6 wanted, 4 in stock (2 bundles of 2)")
    assertEqual(m1.available, 4, "stock in items")
    assertEqual(m1.stack, 2)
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
    assertTrue(c.entry(F.ore) ~= nil, "listed until the bags show it")
    c.bump()
    assertEqual(c.entry(F.ore), nil, "bought: off the list")
    c.done()
end)

test("shopping: Buy passes min(n, available, maxStack) and keeps the rest listed", function()
    local c = setup({ items = { { id = F.ore, max = 20 } } })
    c.NS.Shopping:Add(KIT, 10)
    c.M.open()
    c.buy()
    assertEqual(c.M.buys[1][2], 20, "a stack at most")
    c.bump()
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

test("shopping: the window's total is the library Footer's status line", function()
    -- red under: a host-built total line and band (standalone-windows, The footer; #118)
    local c = setup({ items = { { id = F.ore } } })
    c.NS.Shopping:Add(KIT, 1)
    c.M.open()
    local f = c.NS.ShoppingWindow.Frame()
    assertTrue(f.footer ~= nil and f.footer.line ~= nil and f.footer.Relayout ~= nil,
        "the library's footer (FOOTER.HEIGHT tall by construction), with its hairline")
    assertEqual(f.footer.left:GetText(), c.NS.L["Total: %s"]:format(c.NS.Format.Money(c.NS.ShoppingWindow.Total())))
    c.done()
end)

test("shopping: the window is HIGH strata, opened on demand (frame-layering-§1 T4, owner ruling 2026-12-04)", function()
    -- red under: the window at MEDIUM, under the merchant and other windows
    local c = setup({ items = { { id = F.ore } } })
    c.NS.Shopping:Add(KIT, 1)
    c.M.open()
    assertTrue(c.NS.ShoppingWindow.IsShown())
    assertEqual(c.NS.ShoppingWindow.Frame():GetFrameStrata(), "HIGH")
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

test("shopping: one held stack counts once across adds", function()
    -- red under: each add's shortfall taken against the whole bags on its own
    local c = setup()
    c.bags[F.ore] = 3
    c.NS.Shopping:Add(KIT, 1)                  -- 3 ore, all held
    c.NS.Shopping:Add(BLADE_KIT, 1)            -- 1 more ore
    assertEqual(c.entry(F.ore).n, 1, "4 needed, 3 held")
    local d = setup()
    d.bags[F.ore] = 2
    d.NS.Shopping:Add(KIT, 1)
    d.NS.Shopping:Add(KIT, 1)
    assertEqual(d.entry(F.ore).n, 4, "6 needed, 2 held")
    c.done()
    d.done()
end)

test("shopping: a refused buy leaves the row listed, and Buy waits for it to settle", function()
    -- red under: the list lowered on BuyMerchantItem's return rather than on what arrived
    local c = setup({ items = { { id = F.ore } } })
    c.NS.Shopping:Add(KIT, 1)
    c.M.open()
    c.M.deliver = false
    c.buy()
    assertEqual(#c.M.buys, 1)
    assertFalse(c.NS.ShoppingWindow.BuyButton():IsEnabled(), "off until the purchase settles")
    c.buy()
    assertEqual(#c.M.buys, 1, "a second click buys nothing more meanwhile")
    c.bump()
    assertEqual(c.entry(F.ore).n, 3, "nothing arrived: still listed")
    c.m.__fireTimers()
    assertTrue(c.NS.ShoppingWindow.BuyButton():IsEnabled(), "on again once settled")
    c.done()
end)

test("shopping: Buy stops at the money and says so once", function()
    local c = setup({ items = { { id = F.ore, price = 60 }, { id = F.blade, price = 500 } } })
    c.NS.Shopping:Add(BLADE_KIT, 1)
    c.NS.Shopping:Add(KIT, 1)                  -- ore 4, blade 1
    c.M.money = 200
    c.M.open()
    local before = #c.m.__printed()
    c.buy()
    assertEqual(#c.M.buys, 1, "the blade is not paid for")
    assertEqual(c.M.buys[1][2], 3, "200c buys 3 ore at 60c")
    assertEqual(#c.m.__printed(), before + 1, "one line says why")
    c.done()
end)

test("shopping: a bundle item is bought in whole bundles", function()
    local c = setup({ items = { { id = F.ore, price = 300, qty = 5, avail = 1, max = 20 } } })
    c.NS.Shopping:Add(KIT, 1)                  -- 3 ore
    local m1 = c.NS.Shopping:OnMerchantShow()[1]
    assertEqual(m1.available, 5, "one bundle of 5 in stock")
    assertEqual(m1.price, 60, "per item")
    c.M.open()
    c.buy()
    assertEqual(c.M.buys[1][2], 5, "3 rounded up to one bundle of 5")
    c.done()
end)

test("shopping: MERCHANT_UPDATE auto-opens once a visit when the slots arrive late", function()
    local c = setup({ items = { { id = F.ore } } })
    c.NS.Shopping:Add(KIT, 1)
    local realID = c.m.GetMerchantItemID
    c.m.GetMerchantItemID = function() return nil end   -- not cached yet at MERCHANT_SHOW
    c.M.open()
    assertFalse(c.NS.ShoppingWindow.IsShown(), "nothing matched yet")
    c.m.GetMerchantItemID = realID
    c.m.__fireEvent("MERCHANT_UPDATE")
    c.m.__fireEvent("MERCHANT_UPDATE")
    c.m.__fireTimers()
    assertTrue(c.NS.ShoppingWindow.IsShown(), "matched on the update")
    c.NS.ShoppingWindow.LaterButton():__fire("OnClick", "LeftButton")
    c.m.__fireEvent("MERCHANT_UPDATE")
    c.m.__fireTimers()
    assertFalse(c.NS.ShoppingWindow.IsShown(), "Later holds for the rest of the visit")
    c.done()
end)

test("shopping: an add in combat or without ForeverDB says why, not that nothing is needed", function()
    local c = setup({ load = false })
    c.m.inCombat = true
    c.NS.Shopping:Add(KIT, 1)
    local printed = c.m.__printed()
    assertTrue(tostring(printed[#printed]):find(c.NS.L["Adding to the shopping list waits until combat ends."], 1, true) ~= nil,
        tostring(printed[#printed]))
    c.done()
    local d = Core.new(T, { recipes = RECIPES })
    local fdb = FDBK.install(d.m, { preset = "missing", client = "forever" })
    d.NS.Shopping:Add(KIT, 1)
    printed = d.m.__printed()
    assertTrue(tostring(printed[#printed]):find(d.NS.L["The shopping list needs ForeverDB."], 1, true) ~= nil,
        tostring(printed[#printed]))
    fdb.restore()
    d.fake.restore()
end)

test("shopping: the window takes the plan's colon call and lists sold rows first", function()
    local c = setup({ items = { { id = F.blade } } })
    c.NS.Shopping:Add(BLADE_KIT, 1)            -- ore first in the list, then the blade
    c.NS.ShoppingWindow:Show(c.NS.Shopping:OnMerchantShow())
    local first = c.NS.ShoppingWindow.Info(c.rows()[1])
    assertEqual(first.itemID, F.blade, "the sold row first")
    assertTrue(first.sold, "matched through the colon form")
    c.done()
end)

test("shopping: an item whose load failed reads Unknown item", function()
    local c = setup({ items = { { id = F.ore } } })
    c.m.C_Item.GetItemNameByID = function() return nil end
    c.m.C_Item.RequestLoadItemDataByID = function() end
    c.NS.Shopping:Add(KIT, 1)
    c.M.open()
    c.m.__fireEvent("ITEM_DATA_LOAD_RESULT", F.ore, false)
    c.m.__fireTimers()
    assertTrue(c.row(F.ore).name:GetText():find(c.NS.L["Unknown item %d"]:format(F.ore), 1, true) ~= nil,
        c.row(F.ore).name:GetText())
    c.done()
end)

test("shopping: an unlearned sub-recipe's vendor mats are not listed", function()
    -- red under: the tree's fallback to an unknown maker putting the casing's ore on the list
    local c = setup()
    c.NS.Shopping:Add(SHELL, 1)
    assertEqual(c.entry(F.ore), nil, "the casing cannot be made here, so its ore is no use")
    c.learn(CASING)
    c.NS.Shopping:Add(SHELL, 1)
    assertEqual(c.entry(F.ore).n, 2, "once the casing is learned, its ore")
    c.done()
end)

-- ── v0.2.0's M6: the shopping list on the shared Ka0s window chrome (NS.TreeChrome) ─────────

-- The last ListRow state each row frame was painted with, recorded while the real paint still runs.
local function spyWashes(NS)
    local last, real = setmetatable({}, { __mode = "k" }), NS.Skin.ListRow
    NS.Skin.ListRow = function(row, state, ...)
        last[row] = state
        return real(row, state, ...)
    end
    return last, function() NS.Skin.ListRow = real end
end

local function on(state, key)
    if type(state) == "table" then return state[key] == true end
    return state == key
end

test("shopping: titled TradeCraft - Shopping List; a companion with the close alone", function()
    -- red under: the v0.1.0 "Buy missing mats" title, a settings mark on a companion, or a title bar
    -- whose height is a copy of title.height (C.SHOP_WINDOW.TITLE_H, D7)
    local c = setup({ items = { { id = F.ore } } })
    c.NS.Shopping:Add(KIT, 1)
    c.M.open()
    local SW = c.NS.ShoppingWindow
    local chrome = SW.Chrome()
    assertTrue(chrome ~= nil, "built through NS.TreeChrome")
    assertEqual(chrome.title:GetText(), "TradeCraft - Shopping List")
    assertEqual(chrome.title:GetText(), c.NS.TreeChrome.Title(c.NS.L["Shopping List"]))
    local hb = chrome.hb
    assertEqual(hb.settings, nil, "no settings mark on a companion")
    assertEqual(hb.companion, true, "a companion window")
    assertTrue(hb.close ~= nil, "the close mark")
    assertEqual(table.concat(hb.order, ","), "close", "the close alone")
    hb.close:__fire("OnClick", "LeftButton")
    assertFalse(SW.IsShown(), "the close mark closes it")
    assertEqual(c.NS.Constants.SHOP_WINDOW.TITLE_H, nil, "no copy of title.height (D7 retired)")
    c.done()
end)

test("shopping: the column header reads Item / Need / Price", function()
    -- red under: no header band, a hand-painted one, or the check column laid right of the Item label
    local c = setup({ items = { { id = F.ore } } })
    local NS, L = c.NS, c.NS.L
    local painted, real = {}, NS.Skin.SortHeaderBar
    NS.Skin.SortHeaderBar = function(bar, ...)
        painted[#painted + 1] = bar
        return real(bar, ...)
    end
    NS.Shopping:Add(KIT, 1)
    c.M.open()
    local chrome = NS.ShoppingWindow.Chrome()
    local hit = false
    for _, bar in ipairs(painted) do hit = hit or bar == chrome.header end
    assertTrue(hit, "SortHeaderBar painted the chrome's header")
    local texts = chrome.headerTexts
    assertEqual(texts.item:GetText(), L["Item"])
    assertEqual(texts.need:GetText(), L["Need"])
    assertEqual(texts.price:GetText(), L["Price"])
    assertEqual(texts.check:GetText(), "", "the check column carries no label")
    local p1, _, rp1 = texts.check:GetPoint(1)
    assertEqual(p1 .. ">" .. rp1, "LEFT>LEFT", "the check column leads, from the region's left")
    local W = NS.Constants.SHOP_WINDOW
    assertEqual(select(4, texts.item:GetPoint(1)), W.CHECK + W.GAP + W.CHECK + W.GAP,
        "the Item label sits over the names, past the box and the icon")
    NS.Skin.SortHeaderBar = real
    c.done()
end)

test("shopping: rows stripe, hover, and show a tooltip naming the item, the recipes it is for and its price", function()
    -- red under: plain rows, no hover wash, no tooltip, or the need folded into the name ("×n")
    local c = setup({ items = { { id = F.ore }, { id = F.blade, price = 500 } } })
    local NS, L = c.NS, c.NS.L
    local last, restore = spyWashes(NS)
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local shown, realShow = {}, Tip.ShowLines
    Tip.ShowLines = function(el, title, lines, ...)
        shown[#shown + 1] = { el = el, title = title, lines = lines }
        return realShow(el, title, lines, ...)
    end
    NS.Shopping:Add(KIT, 1)
    NS.Shopping:Add(BLADE_KIT, 1)
    c.M.open()
    local rows = c.rows()
    assertEqual(#rows, 2)
    assertFalse(on(last[rows[1]], "stripe"), "row 1 plain")
    assertTrue(on(last[rows[2]], "stripe"), "row 2 striped")
    local ore = c.row(F.ore)
    assertEqual(ore.name:GetText(), "Fixture " .. F.ore, "the name alone")
    assertEqual(ore.need:GetText(), "4", "the Need cell")
    assertEqual(ore.price:GetText(), NS.Format.Money(240), "the Price cell: 4 at 60c")
    ore:__fire("OnEnter")
    assertTrue(on(last[ore], "hover"), "hover")
    local got = shown[#shown]
    assertTrue(got ~= nil and got.el == ore, "a tooltip on the row")
    assertEqual(got.title, "Fixture " .. F.ore, "titled by the item")
    local text = {}
    for _, line in ipairs(got.lines) do
        text[#text + 1] = type(line) == "table" and ((line.left or "") .. "=" .. (line.right or "")) or line
    end
    local flat = table.concat(text, "|")
    assertTrue(flat:find(L["For %s"]:format("Fixture Kit"), 1, true) ~= nil, flat)
    assertTrue(flat:find(L["For %s"]:format("Fixture Blade Kit"), 1, true) ~= nil, flat)
    assertTrue(flat:find(L["Price"] .. "=" .. NS.Format.Money(240), 1, true) ~= nil, flat)
    assertTrue(flat:find(L["Each"] .. "=" .. NS.Format.Money(60), 1, true) ~= nil, flat)
    ore:__fire("OnLeave")
    assertFalse(on(last[ore], "hover"), "the leave restores it")
    ore.check:__fire("OnEnter")
    assertTrue(on(last[ore], "hover"), "the box's hover is the row's")
    ore.check:__fire("OnLeave")
    Tip.ShowLines = realShow
    restore()
    c.done()
end)

test("shopping: Later and Buy sit in the action bar above the Footer; the Footer's left line is the total and its right line v<version>", function()
    -- red under: the buttons parented to the window over the Footer's rule, no hint, or no version
    local c = setup({ items = { { id = F.ore } } })
    local NS, L = c.NS, c.NS.L
    NS.Shopping:Add(KIT, 1)
    c.M.open()
    local SW = NS.ShoppingWindow
    local chrome = SW.Chrome()
    assertTrue(chrome.actionBar ~= nil, "an action bar")
    assertEqual(SW.BuyButton():GetParent(), chrome.actionBar, "Buy in the action bar")
    assertEqual(SW.LaterButton():GetParent(), chrome.actionBar, "Later in the action bar")
    assertEqual(SW.Hint():GetText(), L["Buy missing mats"], "the hint on its left")
    assertEqual(select(2, SW.Hint():GetPoint(1)), chrome.actionBar, "the hint sits in the action bar")
    assertTrue(chrome.actionBar:GetParent() == SW.Frame() and chrome.footer ~= nil,
        "the chrome's action bar, which it lays on the Footer (FOOTER.HEIGHT up)")
    assertEqual(chrome.footer, SW.Frame().footer, "the chrome's Footer")
    assertEqual(chrome.footer.left:GetText(), L["Total: %s"]:format(NS.Format.Money(SW.Total())))
    assertEqual(chrome.footer.right:GetText(), "v" .. NS.Version())
    c.row(F.ore).check:__fire("OnClick", "LeftButton")
    assertEqual(chrome.footer.left:GetText(), L["Total: %s"]:format(NS.Format.Money(0)), "the total follows")
    c.done()
end)

-- ── the M6 review: the hover read from the pointer, the list's own need, the tooltip's group ──

-- Records every Tip.ShowLines and Tip.HideFor call; answers the two logs and a restore.
local function spyTip(c)
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local shown, hidden = {}, {}
    local realShow, realHide = Tip.ShowLines, Tip.HideFor
    Tip.ShowLines = function(el, title, lines, kind, opts, ...)
        shown[#shown + 1] = { el = el, title = title, lines = lines, opts = opts }
        return realShow(el, title, lines, kind, opts, ...)
    end
    Tip.HideFor = function(a, owner, ...)
        hidden[#hidden + 1] = owner
        return realHide(a, owner, ...)
    end
    return shown, hidden, function() Tip.ShowLines, Tip.HideFor = realShow, realHide end
end

local function flatLines(lines)
    local text = {}
    for _, line in ipairs(lines or {}) do
        text[#text + 1] = type(line) == "table" and ((line.left or "") .. "=" .. (line.right or "")) or line
    end
    return table.concat(text, "|")
end

local function holds(list, x)
    for _, v in ipairs(list) do if v == x then return true end end
    return false
end

test("shopping: a hovered row the window closed on reopens with no hover and no tooltip", function()
    -- red under: the hover flag outliving the hidden row, so the reopen paints a wash and a tooltip
    -- with no pointer on the row (the M6 review)
    local c = setup({ items = { { id = F.ore } } })
    local NS = c.NS
    local last, restoreWash = spyWashes(NS)
    local shown, hidden, restoreTip = spyTip(c)
    NS.Shopping:Add(KIT, 1)
    c.M.open()
    local ore = c.row(F.ore)
    ore:__fire("OnEnter")
    assertEqual(#shown, 1, "the hover's tooltip")
    c.M.close()
    assertTrue(holds(hidden, ore), "closing the window hides the row's tooltip")
    c.M.open()
    assertEqual(#shown, 1, "no tooltip on the reopen")
    local again = c.row(F.ore)
    assertFalse(on(last[again], "hover"), "no hover wash on the reopen")
    restoreTip()
    restoreWash()
    c.done()
end)

test("shopping: a hovered row its item left hides its tooltip", function()
    -- red under: the released row keeping its tooltip open (Tip.HideFor never called)
    local c = setup({ items = { { id = F.ore }, { id = F.blade } } })
    local NS = c.NS
    local _, hidden, restoreTip = spyTip(c)
    NS.Shopping:Add(BLADE_KIT, 1)
    c.M.open()
    local rows = c.rows()
    local lastRow = rows[#rows]
    local itemID = NS.ShoppingWindow.Info(lastRow).itemID
    lastRow:__fire("OnEnter")
    NS.Shopping:Remove(itemID)
    assertTrue(holds(hidden, lastRow), "the row's tooltip hid when its item left")
    assertEqual(#c.rows(), #rows - 1, "one row fewer")
    restoreTip()
    c.done()
end)

test("shopping: the leave hides the row's tooltip, and a repaint under a still pointer shows it again", function()
    local c = setup({ items = { { id = F.ore } } })
    local NS = c.NS
    local shown, hidden, restoreTip = spyTip(c)
    NS.Shopping:Add(KIT, 1)
    c.M.open()
    local ore = c.row(F.ore)
    ore:__fire("OnEnter")
    ore:__fire("OnLeave")
    assertTrue(holds(hidden, ore), "OnLeave: Tip.HideFor with the row")
    ore:__fire("OnEnter")
    rawset(ore, "IsMouseOver", function() return true end)
    local before = #shown
    NS.ShoppingWindow.Refresh()
    assertEqual(#shown, before + 1, "the repaint showed the tooltip again")
    assertEqual(shown[#shown].el, ore, "on the same row")
    rawset(ore, "IsMouseOver", nil)
    restoreTip()
    c.done()
end)

test("shopping: an unsold row's tooltip reads not sold here and the recipes it is for", function()
    local c = setup({ items = { { id = F.blade } } })
    local NS, L = c.NS, c.NS.L
    local shown, _, restoreTip = spyTip(c)
    NS.Shopping:Add(KIT, 1)
    NS.Shopping:Add(BLADE_KIT, 1)
    c.M.open()
    local ore = c.row(F.ore)
    assertFalse(NS.ShoppingWindow.Info(ore).sold, "the ore is not sold here")
    ore:__fire("OnEnter")
    local flat = flatLines(shown[#shown].lines)
    assertTrue(flat:find(L["not sold here"], 1, true) ~= nil, flat)
    assertTrue(flat:find(L["For %s"]:format("Fixture Kit"), 1, true) ~= nil, flat)
    restoreTip()
    c.done()
end)

test("shopping: the Need column reads what the list needs, not the vendor's stock", function()
    -- red under: the Need cell taking the match's n, capped at a limited slot's stock
    local c = setup({ items = { { id = F.ore, avail = 2 } } })
    local NS, L = c.NS, c.NS.L
    local shown, _, restoreTip = spyTip(c)
    NS.Shopping:Add(KIT, 1)
    c.M.open()
    local ore = c.row(F.ore)
    assertEqual(ore.need:GetText(), "3", "Need: the list's 3")
    assertEqual(ore.price:GetText(), NS.Format.Money(120), "Price: the 2 Buy takes, at 60c")
    assertEqual(NS.ShoppingWindow.Total(), 120, "the total: what Buy takes")
    ore:__fire("OnEnter")
    local flat = flatLines(shown[#shown].lines)
    assertTrue(flat:find(L["Need"] .. "=3", 1, true) ~= nil, flat)
    assertTrue(flat:find(L["%d in stock"]:format(2), 1, true) ~= nil, flat)
    restoreTip()
    c.done()
end)

test("shopping: a row's tooltip lists at most TIP_FOR_MAX recipes, then +N more", function()
    local c = setup({ items = { { id = F.ore } } })
    local NS, L = c.NS, c.NS.L
    local shown, _, restoreTip = spyTip(c)
    NS.Shopping:Add(KIT, 1)
    local many = {}
    for i = 1, NS.Constants.SHOP_WINDOW.TIP_FOR_MAX + 3 do many[i] = 991000 + i end
    c.entry(F.ore)["for"] = many
    c.M.open()
    c.row(F.ore):__fire("OnEnter")
    local fors, more = 0, false
    for _, line in ipairs(shown[#shown].lines) do
        if type(line) == "string" and line:find(L["For %s"]:format(""), 1, true) == 1 then fors = fors + 1 end
        if line == L["+%d more"]:format(3) then more = true end
    end
    assertEqual(fors, NS.Constants.SHOP_WINDOW.TIP_FOR_MAX)
    assertTrue(more, "+3 more")
    restoreTip()
    c.done()
end)

test("shopping: a row's tooltip opens beside the window and the merchant", function()
    -- red under: the group being the window alone, so a tooltip may cover MerchantFrame
    local c = setup({ items = { { id = F.ore } } })
    local NS = c.NS
    local shown, _, restoreTip = spyTip(c)
    NS.Shopping:Add(KIT, 1)
    c.M.open()
    c.row(F.ore):__fire("OnEnter")
    local group = shown[#shown].opts.group
    if type(group) == "function" then group = group() end
    assertEqual(type(group), "table")
    assertEqual(group.main, NS.ShoppingWindow.Frame(), "the window first")
    assertEqual(group.panels and group.panels[1], c.m.MerchantFrame, "the merchant beside it")
    restoreTip()
    c.done()
end)

test("shopping: the window's height follows the chrome's layout and a skin's title height", function()
    -- red under: a height copied from the chrome's geometry, or sized only on a Refresh
    local c = setup({ items = { { id = F.ore } } })
    local NS = c.NS
    NS.Shopping:Add(KIT, 1)
    c.M.open()
    local SW, W = NS.ShoppingWindow, NS.Constants.SHOP_WINDOW
    local chrome, f = SW.Chrome(), SW.Frame()
    chrome.titleBar:__setGeom(W.WIDTH, 30)   -- the kit answers geometry only where a case arms it
    chrome.top:__setGeom(W.WIDTH, 1)
    local got
    rawset(f, "SetHeight", function(_, h) got = h end)
    NS.SkinRepaint()
    local T0 = NS.Constants.TREE
    local expect = 1 + 30 + 1 + T0.HEADER_H + 2 + W.ROW_H + W.GAP
        + T0.ACTION_H + NS.Widgets.FOOTER.HEIGHT + T0.GAP
    assertEqual(got, chrome:HeightFor(W.ROW_H + W.GAP), "one row, through the chrome")
    assertEqual(got, expect, "the title bar's inset and height, the spacer, the header, the row, the action bar and the Footer")
    chrome.titleBar:__setGeom(W.WIDTH, 40)
    NS.SkinRepaint()
    assertEqual(got, expect + 10, "a taller title bar after a skin switch")
    rawset(f, "SetHeight", nil)
    c.done()
end)

test("shopping: the Price cell is wide enough for gold, silver and copper", function()
    -- red under: a 60px cell that cuts "12g 34s 56c" off
    local c = setup()
    local C = c.NS.Constants
    assertTrue(C.SHOP_WINDOW.COL_PRICE - C.TREE.GAP >= 76, "the Price cell's width")
    c.done()
end)

-- Record the window's anchors and moves (the kit's base frame keeps neither).
local function spyFrame(f)
    local spy = { points = {}, moves = 0 }
    f.SetPoint = function(_, ...) spy.points[#spy.points + 1] = { ... } end
    f.ClearAllPoints = function() spy.points = {} end
    f.GetPoint = function() local p = spy.drop or spy.points[1]; if p then return unpack(p) end end
    f.StartMoving = function() spy.moves = spy.moves + 1 end
    f.StopMovingOrSizing = function() end
    f.SetMovable = function(_, v) spy.movable = v end
    f.SetClampedToScreen = function(_, v) spy.clamped = v end
    return spy
end

test("shopping window: its title bar drags it, never locked, and the drop is remembered per character", function()
    -- red under: a window stuck where it opens (round 5, the owner: "make it always movable without a lock")
    local c = setup()
    local NS = c.NS
    NS.ShoppingWindow.Show({})
    local f = NS.ShoppingWindow.Frame()
    local spy = spyFrame(f)
    NS.SetByPath("tree.locked", true)        -- no lock reaches the list
    local bar = f.titleBar
    bar:__fire("OnDragStart", "LeftButton")
    assertEqual(spy.moves, 1, "the drag moves it")
    spy.drop = { "TOPLEFT", c.m.UIParent, "BOTTOMLEFT", 300, 500 }
    bar:__fire("OnDragStop")
    local pt = NS.db.char.shopPoint
    assertTrue(type(pt) == "table", "the drop is kept")
    assertEqual(pt[1], "TOPLEFT")
    assertEqual(pt[2], "BOTTOMLEFT")
    assertEqual(pt[3], 300)
    assertEqual(pt[4], 500)
    assertTrue(NS.db.profile.char == nil or NS.db.profile.char.shopPoint == nil, "not in the profile")
    c.done()
end)

test("shopping window: away from a vendor it opens at the remembered point; at a vendor beside the merchant", function()
    -- red under: a remembered point never read, or one that moves the window off the merchant's side
    local c = setup({ items = { { id = F.ore } } })
    local NS = c.NS
    NS.ShoppingWindow.Show({})
    local spy = spyFrame(NS.ShoppingWindow.Frame())
    NS.ShoppingWindow.Hide()
    NS.db.char.shopPoint = { "TOPLEFT", "BOTTOMLEFT", 300, 500 }
    NS.ShoppingWindow.Show({})
    local p = spy.points[1]
    assertEqual(p[1], "TOPLEFT", "the remembered point")
    assertTrue(p[2] == c.m.UIParent, "against UIParent")
    assertEqual(p[3], "BOTTOMLEFT")
    assertEqual(p[4], 300)
    assertEqual(p[5], 500)
    NS.ShoppingWindow.Hide()
    c.M.open()
    NS.ShoppingWindow.Show({})
    p = spy.points[1]
    assertEqual(p[1], "TOPLEFT")
    assertTrue(p[2] == c.m.MerchantFrame, "beside the merchant at a vendor")
    assertEqual(p[3], "TOPRIGHT")
    c.done()
end)

test("shopping window: movable and clamped on screen from its build", function()
    -- red under: a remembered point from a bigger screen leaving it off the edge
    local c = setup()
    local NS = c.NS
    local spy
    local create = c.m.CreateFrame
    c.m.CreateFrame = function(...)
        local f = create(...)
        if select(2, ...) == NS.Constants.SHOP_WINDOW.NAME then spy = spyFrame(f) end
        return f
    end
    NS.ShoppingWindow.Show({})
    c.m.CreateFrame = create
    assertTrue(spy ~= nil, "the window built here")
    assertEqual(spy.clamped, true, "clamped to the screen")
    assertEqual(spy.movable, true, "movable")
    c.done()
end)

test("shopping: SHOP_ADD (every + Shopping list) adds the recipe and opens the list", function()
    -- red under: an add that only prints (round 5, the owner: "+ Shopping list should open the shopping list")
    local c = setup()
    assertFalse(c.NS.ShoppingWindow.IsShown(), "precondition")
    c.NS.bus:SendMessage(c.NS.MSG.SHOP_ADD, KIT, 1)
    assertEqual(c.entry(F.ore).n, 3, "added")
    assertTrue(c.NS.ShoppingWindow.IsShown(), "and the list opens")
    c.done()
end)

test("shopping window: each row's − + × under the pointer change the need and remove", function()
    -- red under: no way to change what the list holds (round 5, the owner: "add controls to
    -- add/remove/change qty of items")
    local c = setup()
    local NS, SH = c.NS, c.NS.Shopping
    SH:Add(KIT, 1)                                -- 3 ore, none held
    NS.ShoppingWindow.Show({})
    local r = c.row(F.ore)
    assertTrue(r ~= nil, "the ore's row")
    for _, k in ipairs({ "minus", "plus", "remove" }) do
        assertTrue(r[k] ~= nil, k .. " built")
        assertFalse(r[k]:IsShown(), k .. " hidden at rest")
    end
    r:__fire("OnEnter")
    for _, k in ipairs({ "minus", "plus", "remove" }) do assertTrue(r[k]:IsShown(), k .. " shown under the pointer") end
    r:__fire("OnLeave")
    assertFalse(r.plus:IsShown(), "gone when the pointer leaves")
    r.plus:__fire("OnClick", "LeftButton")
    assertEqual(c.entry(F.ore).n, 4, "+: one more")
    c.row(F.ore).minus:__fire("OnClick", "LeftButton")
    assertEqual(c.entry(F.ore).n, 3, "−: one fewer")
    c.row(F.ore).remove:__fire("OnClick", "LeftButton")
    assertTrue(c.entry(F.ore) == nil, "×: off the list")
    assertTrue(c.row(F.ore) == nil, "and off the window")
    c.done()
end)

test("shopping: SetNeed down to what the bags hold takes the item off; a need of 0 or less removes it", function()
    -- red under: an entry left at 0 to buy, kept forever out of sight
    local c = setup()
    local SH = c.NS.Shopping
    c.bags[F.ore] = 2
    SH:Add(KIT, 1)                                -- need 3, 2 held: 1 to buy
    assertEqual(c.entry(F.ore).n, 1)
    assertEqual(c.entry(F.ore).need, 3, "the gross need")
    local before = c.changed
    assertTrue(SH:SetNeed(F.ore, 2), "set")
    assertTrue(c.entry(F.ore) == nil, "need 2 with 2 held: nothing to buy, off the list")
    assertTrue(c.changed > before, "SHOP_CHANGED")
    SH:Add(KIT, 1)
    assertTrue(SH:SetNeed(F.ore, 0))
    assertTrue(c.entry(F.ore) == nil, "0 removes")
    assertFalse(SH:SetNeed(F.ore, 5), "not on the list: nothing set")
    c.done()
end)

test("shopping window: a row released under the pointer (× on the last row, Escape) comes back with its controls hidden", function()
    -- red under: − + × left shown on a pooled row the pointer is no longer on (the final review's
    -- Important 2): leaveRow keeps them while IsMouseOver, and paintRow never hid them
    local c = setup()
    local NS, SH = c.NS, c.NS.Shopping
    SH:Add(KIT, 1)
    NS.ShoppingWindow.Show({})
    local r = c.row(F.ore)
    r.IsMouseOver = function() return true end   -- the pointer on the row as it is released
    r:__fire("OnEnter")
    assertTrue(r.plus:IsShown(), "precondition: shown under the pointer")
    r.remove:__fire("OnClick", "LeftButton")      -- the row leaves the list, released while hovered
    r.IsMouseOver = function() return false end
    assertFalse(r.plus:IsShown(), "released: its controls hidden")
    SH:Add(KIT, 1)                                -- the pooled row comes back
    local again = c.row(F.ore)
    assertFalse(again.minus:IsShown() or again.plus:IsShown() or again.remove:IsShown(), "repainted at rest")
    c.done()
end)

test("shopping: SHOP_ADD that adds nothing opens no list", function()
    -- red under: the window opened empty or unchanged on an add that found nothing to buy, or one
    -- that waits on combat (round 5 review)
    local c = setup()
    c.bags[F.ore] = 3                 -- the bags hold all the kit needs
    c.NS.bus:SendMessage(c.NS.MSG.SHOP_ADD, KIT, 1)
    assertFalse(c.NS.ShoppingWindow.IsShown(), "nothing left to buy: no list")
    c.bags[F.ore] = 0
    c.m.inCombat = true
    c.NS.bus:SendMessage(c.NS.MSG.SHOP_ADD, KIT, 1)
    assertFalse(c.NS.ShoppingWindow.IsShown(), "waiting on combat: no list yet")
    c.m.inCombat = false
    c.m.__fireEvent("PLAYER_REGEN_ENABLED")
    assertTrue(c.NS.ShoppingWindow.IsShown(), "the add lands after the fight, and the list opens then")
    c.done()
end)

test("shopping window: a drop anchored to another frame saves a point against the screen", function()
    -- red under: savePoint storing the relative point of a frame other than UIParent (the merchant
    -- the window opened beside), restored against UIParent somewhere else
    local c = setup()
    local NS = c.NS
    NS.ShoppingWindow.Show({})
    local f = NS.ShoppingWindow.Frame()
    local spy = spyFrame(f)
    rawset(f, "GetLeft", function() return 300 end)
    rawset(f, "GetTop", function() return 650 end)
    spy.drop = { "TOPLEFT", c.m.CreateFrame("Frame", nil, c.m.UIParent), "TOPRIGHT", 4, 0 }
    f.titleBar:__fire("OnDragStop")
    local pt = NS.db.char.shopPoint
    assertTrue(type(pt) == "table", "a point saved")
    assertEqual(table.concat({ pt[1], pt[2], pt[3], pt[4] }, ","), "TOPLEFT,BOTTOMLEFT,300,650",
        "the window's top-left against the screen's bottom-left")
    c.done()
end)

test("shopping window: the − + × art draws at one small size, the − cropped to its ink so all three read alike", function()
    -- red under: the catalog art at the full control size, + and × edge to edge beside a thin −
    -- (round 5b, the owner: "horribly sized")
    local c = setup()
    local NS, SH = c.NS, c.NS.Shopping
    local TREE = NS.Constants.TREE
    SH:Add(KIT, 1)
    NS.ShoppingWindow.Show({})
    local r = c.row(F.ore)
    for _, k in ipairs({ "minus", "plus", "remove" }) do
        local art = r[k].art
        assertTrue(art ~= nil, k .. ": its art")
        assertEqual(art:GetWidth(), TREE.CTL_ART, k .. ": CTL_ART wide")
        assertEqual((art:GetPoint(1)), "CENTER", k .. ": centered in its control")
        assertTrue(TREE.CTL_ART < TREE.CTL, k .. ": smaller than the control it sits in")
    end
    assertEqual(r.plus.art:GetHeight(), TREE.CTL_ART, "+ square")
    assertTrue(r.minus.art:GetHeight() < TREE.CTL_ART, "− keeps its ink's proportions")
    local ul = select(1, r.minus.art:GetTexCoord())
    assertTrue(ul > 0, "− cropped to its ink box")
    c.done()
end)

test("shopping: with Loot History, what the bank and alts hold is not left to buy", function()
    -- red under: the shopping list asking to buy ore the bank already holds (TradeCraft #1, #3)
    local c = setup()
    c.m.LootHistory = { API = { v1 = {
        IsAvailable = function() return true end,
        HolderInfo = function(h) return { name = h, isCurrent = h == "Me" } end,
        ItemCount = function(id) return 0, id == F.ore and { Me = { bank = 3 } } or {} end,
    } } }
    c.bags[I.vial] = 5
    c.bags[F.ore] = 2
    c.NS.Shopping:Add(KIT, 2)
    assertEqual(c.entry(F.ore).n, 1, "6 needed, 2 in the bags, 3 in the bank")
    c.m.LootHistory = nil
    c.NS.Holdings:Changed()
    c.m.__fireTimers()
    assertEqual(c.entry(F.ore).n, 4, "without Loot History: the bags alone")
    c.done()
end)

-- A Loot History fake whose holdings the case moves: `held` is { holder -> { bags, bank, mail } }
-- for the ore, and `current` names the holder that is this character.
local function lootHistory(c, held, current)
    c.m.LootHistory = { API = { v1 = {
        IsAvailable = function() return true end,
        HolderInfo = function(h) return { name = h, isCurrent = h == current } end,
        ItemCount = function(id) return 0, id == F.ore and held or {} end,
    } } }
end

-- The stored entry for `itemID` (db.char.shopping), shown or not.
local function stored(c, itemID)
    for _, e in ipairs(c.NS.db.char.shopping or {}) do if e.itemID == itemID then return e end end
end

test("shopping: a bank withdraw does not take off an entry still short", function()
    -- red under: an entry removed whenever bags + bank + alts reach its need, so the withdrawn
    -- stack, in the bags while the bank's count is still the old one, wiped an entry still short
    local c = setup()
    local held = { Me = { bank = 3 } }
    lootHistory(c, held, "Me")
    c.bags[I.vial] = 5
    c.bags[F.ore] = 2
    c.NS.Shopping:Add(KIT, 2)
    assertEqual(c.entry(F.ore).n, 1, "6 needed, 2 in the bags, 3 in the bank")
    c.bags[F.ore] = 5                       -- the 3 withdrawn; Loot History has not seen it yet
    c.bump()
    assertTrue(stored(c, F.ore) ~= nil, "still stored: the bags hold 5 of 6")
    assertTrue(c.entry(F.ore) == nil, "out of sight while the stale bank count covers it")
    held.Me.bank = 0                        -- Loot History catches up
    c.NS.Holdings:Changed()
    c.m.__fireTimers()
    assertEqual(c.entry(F.ore).n, 1, "back, 1 to buy")
    c.bags[F.ore] = 6                       -- the bags alone cover it: now it leaves
    c.bump()
    assertTrue(stored(c, F.ore) == nil, "the bags take it off")
    c.done()
end)

test("shopping: turning Count the bank and alts on hides a covered entry and off shows it again", function()
    -- red under: the switch's reconcile deleting every entry the bank and alts cover, for good
    local c = setup()
    lootHistory(c, { Me = { bank = 4 } }, "Me")
    c.NS.SetByPath("list.elsewhere", false)
    c.m.__fireTimers()
    c.bags[I.vial] = 5
    c.bags[F.ore] = 2
    c.NS.Shopping:Add(KIT, 2)
    assertEqual(c.entry(F.ore).n, 4, "the bags alone: 6 needed, 2 held")
    c.NS.SetByPath("list.elsewhere", true)
    c.m.__fireTimers()
    assertTrue(c.entry(F.ore) == nil, "the bank covers it: out of the list")
    assertTrue(stored(c, F.ore) ~= nil, "and still stored")
    c.NS.SetByPath("list.elsewhere", false)
    c.m.__fireTimers()
    assertEqual(c.entry(F.ore).n, 4, "off again: back, 4 to buy")
    c.done()
end)

test("shopping: a data addon counting the bags twice hides an entry, never deletes it", function()
    -- red under: the current character's bags, read again as an alt's (C11's double count), taking
    -- the entry off the list for good
    local c = setup()
    local held = {}
    lootHistory(c, held, "Me")
    c.bags[I.vial] = 5
    c.bags[F.ore] = 2
    c.NS.Shopping:Add(KIT, 2)
    assertEqual(c.entry(F.ore).n, 4)
    c.bags[F.ore] = 3
    held.Other = { bags = 3 }               -- the same 3 ore, under a holder not marked current
    c.bump()
    c.NS.Holdings:Changed()
    c.m.__fireTimers()
    assertTrue(c.entry(F.ore) == nil, "6 counted: out of the list")
    assertTrue(stored(c, F.ore) ~= nil, "but the bags hold 3 of 6: still stored")
    held.Other = nil                        -- the data addon sorts itself out
    c.NS.Holdings:Changed()
    c.m.__fireTimers()
    assertEqual(c.entry(F.ore).n, 3, "back, 3 to buy")
    c.done()
end)
