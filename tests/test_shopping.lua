-- tests/test_shopping.lua — the vendor shopping list (the plan's M7): NS.Shopping (modules/Shopping.lua:
-- the per-character list fed by SHOP_ADD, vendor leaves only, and the merchant match) and
-- NS.ShoppingWindow's buy (modules/ShoppingWindow.lua: "Buy missing mats" beside the merchant, a
-- checkbox per row, a total, Later and Buy). BuyMerchantItem runs only inside the Buy button's click,
-- never in combat, once per checked row, after the merchant index is checked again. The window's
-- chrome, rows, tooltips, placement and row controls are tests/test_shopping_window.lua's; the fake
-- merchant both read is tests/shopping_env.lua's.
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local FDBK = dofile("tests/_kit/mock_foreverdb.lua")
local E = dofile("tests/shopping_env.lua")
local I, F = Core.IDS, FDBK.IDS
local KIT, BLADE_KIT, CASING, SHELL, RECIPES = E.KIT, E.BLADE_KIT, E.CASING, E.SHELL, E.RECIPES
local CRATE = E.CRATE
local setup = E.setup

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
        d.vlim[F.vendor][I.herb] = { 4, 600 }   -- limited (ForeverDB 8: `vlim` alone); the trainer is not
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

-- PL-R-TradeCraft SCHED (performance-§14): an add before the base ForeverDB is loaded asks for it,
-- says so in chat and is queued; it lands on the FDB_LOADED a frame after the load, never in the
-- click's frame, and in combat the load waits for the fight's end.
test("shopping: an add before ForeverDB loads asks for it, queues the add and never loads in the click's frame", function()
    -- red under: the old LoadSources (the base loaded in the click's frame), the add dropped, or it
    -- landing twice
    local c = setup({ load = false })
    c.NS.Shopping:Add(KIT, 1)
    assertEqual(c.fdb.loads, 0, "nothing loads in the click's frame")
    assertEqual(#c.NS.Shopping:List(), 0, "queued, not yet listed")
    local printed = c.m.__printed()
    assertTrue(tostring(printed[#printed]):find(c.NS.L["Loading ForeverDB: the shopping list adds it next."], 1, true) ~= nil,
        tostring(printed[#printed]))
    c.m.__fireTimers()
    assertEqual(c.fdb.loads, 1, "the next frame loads it")
    assertEqual(#c.NS.Shopping:List(), 0, "nothing lands in the load's frame")
    c.m.__fireTimers()
    assertEqual(c.entry(F.ore).n, 3, "the queued add lands a frame after the load")
    c.m.__fireTimers()
    assertEqual(c.entry(F.ore).n, 3, "and only once")
    c.done()
end)

test("shopping: an add in combat before ForeverDB loads lands after the fight, once", function()
    -- red under: a load in combat or in the PLAYER_REGEN_ENABLED frame, the add dropped (the chat
    -- line promises it waits), or replayed twice
    local c = setup({ load = false })
    c.m.inCombat = true
    c.NS.Shopping:Add(KIT, 1)
    c.m.__fireTimers()
    assertEqual(c.fdb.loads, 0, "no load in combat")
    assertEqual(#c.NS.Shopping:List(), 0, "nothing added in combat")
    c.m.inCombat = false
    c.m.__fireEvent("PLAYER_REGEN_ENABLED")
    assertEqual(#c.NS.Shopping:List(), 0, "nothing in the event's own frame")
    c.m.__fireTimers()
    c.m.__fireTimers()
    assertEqual(c.entry(F.ore).n, 3, "the waiting add lands once the fight ends")
    c.m.__fireEvent("PLAYER_REGEN_ENABLED")
    c.m.__fireTimers()
    assertEqual(c.entry(F.ore).n, 3, "and only once")
    c.done()
end)

test("shopping: with ForeverDB loaded, an add in combat lands at once", function()
    -- red under: the old combat refusal kept with nothing left to load
    local c = setup()
    c.m.inCombat = true
    c.NS.Shopping:Add(KIT, 1)
    assertEqual(c.entry(F.ore).n, 3)
    c.done()
end)

test("shopping: an add waiting on the load is dropped by the stand-down", function()
    -- red under: the queue surviving a disable and landing after the addon comes back
    local c = setup({ load = false })
    c.m.inCombat = true
    c.NS.Shopping:Add(KIT, 1)
    c.NS.SetByPath("enabled", false)
    c.m.inCombat = false
    c.NS.SetByPath("enabled", true)
    c.m.__fireEvent("PLAYER_REGEN_ENABLED")
    c.m.__fireTimers()
    c.m.__fireTimers()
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

test("shopping: vendor mats do not depend on tree.depth", function()
    -- red under: Add building its tree at the Recipe tree's display depth (tree.depth), so a crafted
    -- sub-reagent at the cap is capped with no children and its vendor mats silently dropped
    local counts = {}
    for _, depth in ipairs({ 1, 4 }) do
        local c = setup()
        c.learn(CASING, SHELL)
        c.NS.SetByPath("tree.depth", depth)
        c.NS.Shopping:Add(CRATE, 1)
        local e = c.entry(F.ore)
        counts[depth] = e and e.n or 0
        c.done()
    end
    assertEqual(counts[1], 2, "tree.depth 1: the casing's two ore, under the shell")
    assertEqual(counts[4], counts[1], "the same at depth 1 and 4")
end)

-- ── v0.2.0's M6: the shopping list on the shared Ka0s window chrome (NS.TreeChrome) ─────────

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

test("shopping: - down to what bank and alts cover hides the entry; turning Count the bank and alts off shows it", function()
    -- red under: SetNeed's removal on n == 0 (bags + bank + alts), which took off an entry the bags
    -- alone leave short, on the data addon's word, contrary to the bags-only removal rule
    -- (2026-12-08 TC-31)
    local c = setup()
    lootHistory(c, { Me = { bank = 3 } }, "Me")
    c.bags[I.vial] = 5
    c.bags[F.ore] = 2
    c.NS.Shopping:Add(KIT, 2)
    assertEqual(c.entry(F.ore).n, 1, "6 needed, 2 in the bags, 3 in the bank")
    assertTrue(c.NS.Shopping:SetNeed(F.ore, 5), "set")
    assertTrue(c.entry(F.ore) == nil, "need 5, 2 in the bags and 3 in the bank: out of sight")
    assertTrue(stored(c, F.ore) ~= nil, "but the bags hold 2 of 5: still stored")
    c.NS.SetByPath("list.elsewhere", false)
    c.m.__fireTimers()
    assertEqual(c.entry(F.ore).n, 3, "off: back, 3 to buy")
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
