-- tests/test_minimize.lua — the stock minimize mark and its fold on TradeCraft's titled windows (MIN-TC,
-- the M6 minimize rollout of Ka0sAddonsCommonTasks docs/2026-12-13-ISSUE_BATCH, standalone-windows'
-- STD-31): the Shopping List, the Tracker (ruling D8: a HUD with a permanent title band) and the Recipe
-- tree while it floats (D2; its details fold keeps its own mark, D6).
--
-- The first cases characterize the windows as they stand before the fold (what each shows, how tall
-- it is and what it saves), so the fold cases below can say what a fold changes and what it leaves.
-- Every id is invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue
local Core = dofile("tests/datacore_env.lua")
local Env = dofile("tests/tree_env.lua")
local SE = dofile("tests/shopping_env.lua")
local FDBK = dofile("tests/_kit/mock_foreverdb.lua")
local F = FDBK.IDS
local I = Core.IDS

-- Record every height a frame is given (SetHeight, and SetSize's second number) while the real
-- setters keep running; `rec.last` is the newest.
local function spyHeight(f)
    local rec = { all = {} }
    local setH, setS = f.SetHeight, f.SetSize
    rawset(f, "SetHeight", function(self, h)
        rec.last = h
        rec.all[#rec.all + 1] = h
        if setH then return setH(self, h) end
    end)
    rawset(f, "SetSize", function(self, w, h)
        rec.last = h
        rec.all[#rec.all + 1] = h
        if setS then return setS(self, w, h) end
    end)
    return rec
end

local function samePoint(a, b)
    if a == nil or b == nil then return a == b end
    for i = 1, 4 do if a[i] ~= b[i] then return false end end
    return true
end

-- ── the tracker's own fixture (tests/test_tracker.lua's, trimmed) ───────────────────────────

local function trackerSetup()
    local c = Core.new(T, { mock = function(m)
        m.C_Item = m.C_Item or {}
        m.C_Item.GetItemNameByID = function(id) return "Fixture " .. tostring(id) end
    end })
    function c.done() c.fake.restore() end
    return c
end

-- ── characterization: the windows before the fold ───────────────────────────────────────────

test("minimize (before): the shopping list shows its header, body, action bar and Footer, its height from its rows", function()
    local c = SE.setup({ items = { { id = F.ore } } })
    local NS = c.NS
    NS.Shopping:Add(SE.KIT, 1)
    c.M.open()
    local SW, W = NS.ShoppingWindow, NS.Constants.SHOP_WINDOW
    local chrome, f = SW.Chrome(), SW.Frame()
    assertTrue(SW.IsShown(), "open at the vendor")
    for _, key in ipairs({ "header", "body", "actionBar", "footer" }) do
        assertTrue(chrome[key]:IsShown(), key .. " shown")
    end
    local h = spyHeight(f)
    SW.Refresh()
    assertEqual(h.last, chrome:HeightFor(#SW.Rows() * W.ROW_H + W.GAP), "the height follows the rows")
    c.done()
end)

test("minimize (before): opening and repainting the shopping list writes no saved point", function()
    local c = SE.setup()
    local NS = c.NS
    NS.db.char.shopPoint = { "TOPLEFT", "BOTTOMLEFT", 300, 500 }
    NS.ShoppingWindow.Show({})
    NS.ShoppingWindow.Refresh()
    assertTrue(samePoint(NS.db.char.shopPoint, { "TOPLEFT", "BOTTOMLEFT", 300, 500 }), "the drop untouched")
    c.done()
end)

test("minimize (before): the tracker lays a band per recipe and a row per mat, its height from them", function()
    local c = trackerSetup()
    local NS = c.NS
    NS.Tracker:Add(I.dagger, 1)
    local f = NS.Tracker.Frame()
    local h = spyHeight(f)
    NS.Tracker.Refresh()
    local TRK = NS.Constants.TRACKER
    local leaves = #NS.Tracker:Progress(I.dagger)
    assertEqual(#NS.Tracker.Rows(), 1 + leaves, "one band and a row per mat")
    assertEqual(h.last, f.chrome:HeightFor(TRK.BAND_H + leaves * TRK.LEAF_H + TRK.INSET), "the height follows them")
    assertEqual(NS.db.char.trackerPoint, nil, "a repaint saves no point")
    c.done()
end)

test("minimize (before): a floating Recipe tree is FLOAT_H tall with its body shown; docked it spans the host", function()
    local c, P = Env.setup(T)
    local NS = c.NS
    local RT, WIN = NS.RecipeTree, NS.Constants.RECIPE_TREE
    NS.SetByPath("tree.dock", false)
    RT.Show()
    local f, chrome = RT.Frame(), RT.Chrome()
    local h = spyHeight(f)
    RT.ApplySettings()
    assertEqual(RT.Placement(), "floating")
    assertEqual(h.last, WIN.FLOAT_H, "floating: the fixed height")
    assertTrue(chrome.body:IsShown() and chrome.footer:IsShown(), "the body and the Footer show")
    assertEqual(NS.db.profile.tree.point, nil, "a re-place saves no point")
    NS.SetByPath("tree.dock", true)
    P.pf:Show()
    c.m.__fireTimers()
    assertEqual(RT.Placement(), "docked")
    assertEqual(f:GetNumPoints(), 2, "docked: top and bottom on the host")
    c.done()
end)
