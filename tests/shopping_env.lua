-- tests/shopping_env.lua — the shopping suites' shared fixture (tests/test_shopping.lua, the list,
-- the merchant match and the buy; tests/test_shopping_window.lua, the window's chrome, rows, tooltips,
-- placement and row controls): the invented recipes, a fake merchant and a fresh addon over both.
--
-- The merchant is a fake (C_MerchantFrame.GetItemInfo, GetMerchantNumItems, GetMerchantItemID,
-- GetMerchantItemMaxStack, a recording BuyMerchantItem and a MerchantFrame). Every id is invented
-- (990000+): the ore is the ForeverDB fake's vendor item (60c at the fixture vendor).
--
--   local E = dofile("tests/shopping_env.lua")
--   local c = E.setup({ items = { { id = F.ore, price = 60 } } })   -- E.KIT, E.BLADE_KIT, E.CASING, E.SHELL,
--                                                                    -- E.CRATE
local T = _G.TC_TEST
local Core = dofile("tests/datacore_env.lua")
local FDBK = dofile("tests/_kit/mock_foreverdb.lua")
local I, F = Core.IDS, FDBK.IDS
local E = {}

local KIT, BLADE_KIT, CASING, SHELL, CRATE = 990950, 990951, 990952, 990953, 990954
local RECIPES = {
    -- a casing from ore x2, and a shell from one casing: the casing is a crafted sub-reagent
    [CASING] = { skillLine = 164, made = 990962, madeMin = 1, madeMax = 1, name = "Fixture Casing",
        reagents = { [F.ore] = 2 } },
    [SHELL] = { skillLine = 164, made = 990963, madeMin = 1, madeMax = 1, name = "Fixture Shell",
        reagents = { [990962] = 1 } },
    -- a crate from one shell: crate -> shell -> casing -> ore, two crafted levels under the root
    [CRATE] = { skillLine = 164, made = 990964, madeMin = 1, madeMax = 1, name = "Fixture Crate",
        reagents = { [990963] = 1 } },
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

E.KIT, E.BLADE_KIT, E.CASING, E.SHELL, E.CRATE, E.RECIPES = KIT, BLADE_KIT, CASING, SHELL, CRATE, RECIPES
E.setup = setup

return E
