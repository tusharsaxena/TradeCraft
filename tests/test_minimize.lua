-- tests/test_minimize.lua — the stock minimize mark and its fold on TradeCraft's titled windows (MIN-TC,
-- the M6 minimize rollout of Ka0sAddonsCommonTasks docs/2026-12-13-ISSUE_BATCH, standalone-windows'
-- STD-31): the Shopping List, the Tracker (ruling D8: a HUD with a permanent title band) and the Recipe
-- tree while it floats (D2; its details fold keeps its own mark, D6).
--
-- The first cases characterize the windows as they stand before the fold (what each shows, how tall
-- it is and what it saves), so the fold cases below can say what a fold changes and what it leaves.
-- Every id is invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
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

-- ── the fold ────────────────────────────────────────────────────────────────────────────────

local TITLE_H = 30   -- the title bar's height the cases arm (the kit answers geometry only when armed)

local function click(btn) btn:__fire("OnClick", "LeftButton") end

-- Count the mark's face turns (SetMinimized) while the real one keeps running.
local function spyFace(mark)
    local rec = { turns = 0 }
    local real = mark.SetMinimized
    mark.SetMinimized = function(self, down)
        rec.turns = rec.turns + 1
        return real(self, down)
    end
    return rec
end

-- An open shopping list at the vendor with one sold item, its title bar armed.
local function openShop()
    local c = SE.setup({ items = { { id = F.ore } } })
    c.NS.Shopping:Add(SE.KIT, 1)
    c.M.open()
    local SW = c.NS.ShoppingWindow
    SW.Chrome().titleBar:__setGeom(c.NS.Constants.SHOP_WINDOW.WIDTH, TITLE_H)
    return c, SW
end

test("minimize: the shopping list's mark folds it to its title bar and back, the saved point untouched", function()
    -- red under: no minimize mark, a fold that leaves the rows, the action bar or the Footer up, a
    -- height left at the rows', a face that does not turn, or a fold that writes a point
    local c, SW = openShop()
    local NS = c.NS
    local chrome, f = SW.Chrome(), SW.Frame()
    local mark = chrome.hb.minimize
    assertTrue(mark ~= nil, "the stock minimize mark")
    assertTrue(chrome.fold ~= nil, "one Fold")
    assertEqual(mark:GetArt(), "minimise", "expanded: the minimize face")
    assertFalse(SW.IsMinimized(), "a fresh profile starts expanded")
    local h = spyHeight(f)
    local face = spyFace(mark)
    click(mark)
    assertTrue(NS.GetSetting("shop.minimized"), "the mark writes shop.minimized")
    assertEqual(NS.db.profile.shop.minimized, true, "in the profile, like a lock")
    for _, key in ipairs({ "header", "body", "actionBar", "footer" }) do
        assertFalse(chrome[key]:IsShown(), key .. " hidden folded")
    end
    assertEqual(h.last, 2 + TITLE_H, "the title bar and its two insets")
    assertEqual(chrome:FoldedHeight(), 2 + TITLE_H)
    assertTrue(mark:GetMinimized(), "the mark reads folded")
    assertEqual(mark:GetArt(), "expand", "and shows the expand face")
    assertEqual(face.turns, 1, "turned once")
    assertEqual(NS.db.char.shopPoint, nil, "no point saved by the fold")
    click(mark)
    assertFalse(NS.GetSetting("shop.minimized"))
    for _, key in ipairs({ "header", "body", "actionBar", "footer" }) do
        assertTrue(chrome[key]:IsShown(), key .. " back expanded")
    end
    local W = NS.Constants.SHOP_WINDOW
    assertEqual(h.last, chrome:HeightFor(#SW.Rows() * W.ROW_H + W.GAP), "the rows' height again")
    assertEqual(mark:GetArt(), "minimise")
    assertEqual(face.turns, 2, "turned once more")
    assertEqual(NS.db.char.shopPoint, nil, "and none by the expand")
    c.done()
end)

test("minimize: a folded shopping list stays folded through a repaint, a list change and a reopen; its face turns only on a change", function()
    -- red under: a repaint that sizes the window from its rows over the fold, a reopen that expands
    -- it, or a mark repainted on every pass (MultiMeters' lesson)
    local c, SW = openShop()
    local NS = c.NS
    local chrome, f = SW.Chrome(), SW.Frame()
    click(chrome.hb.minimize)
    local face = spyFace(chrome.hb.minimize)
    local h = spyHeight(f)
    SW.Refresh()
    assertEqual(h.last, 2 + TITLE_H, "a repaint keeps the fold")
    NS.Shopping:Add(SE.KIT, 1)
    assertEqual(h.last, 2 + TITLE_H, "a list change keeps it")
    assertFalse(chrome.body:IsShown(), "the rows stay under it")
    SW.Hide()
    c.M.open()
    assertTrue(SW.IsShown(), "open again at the vendor")
    assertEqual(h.last, 2 + TITLE_H, "and still folded")
    assertFalse(chrome.footer:IsShown())
    assertEqual(face.turns, 0, "no face turn without a change")
    c.done()
end)

test("minimize: the folded state is the profile's: a switch expands a list the other profile never folded, and back", function()
    -- red under: a fold kept per character or per session, or a profile switch the window ignores
    local c, SW = openShop()
    local NS = c.NS
    local chrome = SW.Chrome()
    click(chrome.hb.minimize)
    local db = NS.db
    db:SetProfile("Other")
    assertFalse(NS.GetSetting("shop.minimized"), "the new profile's default: expanded")
    assertTrue(chrome.body:IsShown(), "the window expands with it")
    assertFalse(chrome.hb.minimize:GetMinimized())
    db:SetProfile("Default")
    assertTrue(NS.GetSetting("shop.minimized"), "the first profile kept it")
    assertFalse(chrome.body:IsShown(), "folded again")
    c.done()
end)

test("minimize: a folded shopping list opening away from a vendor stands by the top its rows would give it", function()
    -- red under: a folded window anchored by its saved CENTER (its title bar would sit mid-window), or a
    -- fold that rewrites char.shopPoint
    local c = SE.setup({ items = { { id = F.ore } } })
    local NS = c.NS
    NS.Shopping:Add(SE.KIT, 1)
    NS.SetByPath("shop.minimized", true)
    NS.db.char.shopPoint = { "CENTER", "CENTER", 10, 20 }
    NS.ShoppingWindow.Show({})
    local f, chrome = NS.ShoppingWindow.Frame(), NS.ShoppingWindow.Chrome()
    local pts = {}
    rawset(f, "SetPoint", function(_, ...) pts[#pts + 1] = { ... } end)
    NS.ShoppingWindow.Hide()
    NS.ShoppingWindow.Show({})
    local W = NS.Constants.SHOP_WINDOW
    local expanded = chrome:HeightFor(#NS.ShoppingWindow.Rows() * W.ROW_H + W.GAP)
    local p = pts[#pts]
    assertEqual(p[1], "TOP", "a CENTER drop stands by its top")
    assertEqual(p[3], "CENTER")
    assertEqual(p[4], 10)
    assertEqual(p[5], 20 + expanded / 2, "where the expanded window's top would be")
    assertTrue(samePoint(NS.db.char.shopPoint, { "CENTER", "CENTER", 10, 20 }), "the saved point untouched")
    c.done()
end)

test("minimize: the shopping list folds in combat (nothing on it is secure)", function()
    -- red under: a window passed `secure` with no secure child, refusing the fold in combat
    local c, SW = openShop()
    local chrome = SW.Chrome()
    c.m.InCombatLockdown = function() return true end   -- the pull starts with the list open
    assertTrue(c.NS.Compat.InCombatLockdown(), "in combat")
    click(chrome.hb.minimize)
    assertTrue(SW.IsMinimized(), "folded")
    assertFalse(chrome.body:IsShown())
    c.done()
end)

-- The fold's mode word (FF-3: LibKa0s WidgetsHeader 6's marker): shown, its text, and the title
-- fitted after it (the word leads, so a short bar cuts the name, not the word).
local function markerOf(chrome)
    local fs = chrome.fold:Marker()
    return chrome.fold:MarkerShown(), fs and fs:GetText()
end

local function titleAfterMarker(chrome)
    local _, rel = chrome.title:GetPoint(1)
    return rel ~= nil and rel == chrome.fold:Marker()
end

test("minimize: test mode's strip hides with a folded shopping list and comes back on the expand", function()
    -- red under: a test strip left over a folded window's title bar; a folded window in test mode with
    -- no marker (no TEST on its title bar, preview-mode, anti-pattern #97: the test-sim re-look's TS-1,
    -- the fold's own marker since FF-3); or the word left on the bar once the strip is back or test
    -- mode has ended
    local c, SW = openShop()
    local NS, L = c.NS, c.NS.L
    NS.ToggleTestMode()
    local chrome = SW.Chrome()
    local plain = NS.TreeChrome.Title(L["Shopping List"])
    assertTrue(chrome.strip == nil or chrome.strip:IsShown(), "the strip shows in test mode")
    assertFalse((markerOf(chrome)), "expanded: the strip is the marker, no word")
    assertEqual(chrome.title:GetText(), plain, "and the title plain")
    click(chrome.hb.minimize)
    if chrome.strip then assertFalse(chrome.strip:IsShown(), "hidden folded") end
    local shown, word = markerOf(chrome)
    assertTrue(shown, "folded: the mode word on the title bar")
    assertEqual(word, L["TEST"], "TEST")
    assertTrue(titleAfterMarker(chrome), "the word leads, the title fitted after it")
    assertEqual(chrome.title:GetText(), plain, "the title itself stays plain")
    click(chrome.hb.minimize)
    if chrome.strip then assertTrue(chrome.strip:IsShown(), "back expanded") end
    assertFalse((markerOf(chrome)), "expanded again: no word")
    click(chrome.hb.minimize)
    NS.ToggleTestMode()
    assertTrue(SW.IsMinimized(), "test mode's end leaves the fold")
    assertFalse((markerOf(chrome)), "and takes the word away")
    assertEqual(chrome.title:GetText(), plain)
    c.done()
end)

test("minimize: a floating Recipe tree already folded when test mode starts reads TEST on its title bar; the end takes it away, still folded", function()
    -- red under: a folded window test mode leaves on screen with no marker (its strip hidden and no
    -- word, preview-mode, anti-pattern #97: the test-sim re-look's TS-1, the fold's own marker since
    -- FF-3), or a word that stays once test mode ends
    local c = Env.setup(T)
    local NS, L = c.NS, c.NS.L
    local RT, WIN = NS.RecipeTree, NS.Constants.RECIPE_TREE
    NS.SetByPath("tree.dock", false)
    RT.Show()
    local chrome = RT.Chrome()
    chrome.titleBar:__setGeom(WIN.W, TITLE_H)
    click(chrome.hb.minimize)
    assertTrue(RT.IsMinimized(), "the player's tree, folded")
    local plain = NS.TreeChrome.Title(L["Recipe Tree"])
    assertEqual(chrome.title:GetText(), plain, "folded, test mode off: plain")
    assertFalse((markerOf(chrome)), "and no word")
    NS.ToggleTestMode()
    assertTrue(RT.IsMinimized(), "test mode keeps the player's fold")
    if chrome.strip then assertFalse(chrome.strip:IsShown(), "no strip on a folded window") end
    local shown, word = markerOf(chrome)
    assertTrue(shown and word == L["TEST"], "the title bar carries the marker")
    assertEqual(chrome.title:GetText(), plain, "the title itself stays plain")
    NS.ToggleTestMode()
    assertTrue(RT.IsMinimized(), "still folded")
    assertFalse((markerOf(chrome)), "the word goes with test mode")
    assertEqual(chrome.title:GetText(), plain, "plain")
    c.done()
end)

-- ── the tracker (D8) ────────────────────────────────────────────────────────────────────────

test("minimize: the tracker's mark folds it to its title band; no band or row is laid, a Track keeps it folded", function()
    -- red under: a fold that leaves the bands up, a Track or a bag change that lays them again over the
    -- fold, or a fold that saves a point
    local c = trackerSetup()
    local NS = c.NS
    NS.Tracker:Add(I.dagger, 1)
    local f = NS.Tracker.Frame()
    local chrome = f.chrome
    chrome.titleBar:__setGeom(NS.Constants.TRACKER.WIDTH, TITLE_H)
    local mark = f.headerButtons.minimize
    assertTrue(mark ~= nil, "the stock minimize mark on the title band (D8)")
    local h = spyHeight(f)
    click(mark)
    assertTrue(NS.GetSetting("tracker.minimized"), "the mark writes tracker.minimized")
    assertEqual(NS.db.profile.tracker.minimized, true, "in the profile, like its lock")
    assertEqual(#NS.Tracker.Rows(), 0, "no band and no row")
    assertEqual(h.last, 2 + TITLE_H, "the title band's height")
    assertEqual(mark:GetArt(), "expand")
    NS.Tracker:Add(I.potion, 1)
    assertEqual(#NS.Tracker.Rows(), 0, "a Track keeps it folded")
    assertEqual(h.last, 2 + TITLE_H)
    assertTrue(NS.Tracker.IsShown(), "still on screen, folded")
    assertEqual(NS.db.char.trackerPoint, nil, "no point saved")
    click(mark)
    assertFalse(NS.GetSetting("tracker.minimized"))
    local TRK = NS.Constants.TRACKER
    local leaves = #NS.Tracker:Progress(I.dagger) + #NS.Tracker:Progress(I.potion)
    assertEqual(#NS.Tracker.Rows(), 2 + leaves, "both bands and their rows back")
    assertEqual(h.last, chrome:HeightFor(2 * TRK.BAND_H + leaves * TRK.LEAF_H + TRK.INSET))
    assertEqual(mark:GetArt(), "minimise")
    c.done()
end)

test("minimize: a folded tracker opens at its saved point by its top edge, the point untouched", function()
    -- red under: a folded list anchored by its saved RIGHT point (its band would sit mid-list)
    local c = Env.setup(T)
    local NS = c.NS
    NS.SetByPath("tracker.minimized", true)
    NS.db.char.trackerPoint = { "RIGHT", "RIGHT", -80, 80 }
    NS.Tracker:Add(I.dagger, 1)
    local f = NS.Tracker.Frame()
    local TRK = NS.Constants.TRACKER
    local expanded = f.chrome:HeightFor(TRK.BAND_H + #NS.Tracker:Progress(I.dagger) * TRK.LEAF_H + TRK.INSET)
    local p, rel, rp, x, y = f:GetPoint(1)
    assertEqual(p, "TOPRIGHT", "a RIGHT drop stands by its top right")
    assertTrue(rel == c.m.UIParent)
    assertEqual(rp, "RIGHT")
    assertEqual(x, -80)
    assertEqual(y, 80 + expanded / 2, "where the expanded list's top would be")
    assertTrue(samePoint(NS.db.char.trackerPoint, { "RIGHT", "RIGHT", -80, 80 }), "the saved point untouched")
    c.done()
end)

test("minimize: a folded tracker in test mode keeps its HUD strip on its top edge, and its title stays plain", function()
    -- red under: the tracker's strip folded away with the list, as the chrome folds its own (a folded
    -- tracker in test mode would carry no marker), or the chrome's TEST word put on a HUD whose strip
    -- still shows (two markers; the 2026-12-14 test-sim re-look's TS-3, beside TS-1)
    local c = Env.setup(T)
    local NS, L = c.NS, c.NS.L
    NS.SetByPath("tracker.minimized", true)
    NS.Tracker:Add(I.dagger, 1)
    local f = NS.Tracker.Frame()
    local plain = NS.TreeChrome.Title(L["Tracker"])
    NS.ToggleTestMode()
    assertTrue(f.chrome:IsFolded(), "folded in test mode")
    assertTrue(f.strip ~= nil, "the tracker has its HUD strip")
    assertTrue(f.strip:IsShown(), "the strip stays on its top edge, folded")
    assertEqual(f.title:GetText(), plain, "the title stays plain: the strip is the marker")
    NS.ToggleTestMode()
    assertTrue(f.chrome:IsFolded(), "still folded")
    assertFalse(f.strip:IsShown(), "the strip goes with test mode")
    assertEqual(f.title:GetText(), plain)
    c.done()
end)

-- ── the Recipe tree (D2, D6) ────────────────────────────────────────────────────────────────

test("minimize: the Recipe tree's mark shows only while it floats, inward of settings", function()
    -- red under: a mark on a docked tree (D2), or a mark that stays hidden once the tree floats
    local c, P = Env.setup(T)
    local NS = c.NS
    local RT = NS.RecipeTree
    P.pf:Show()
    c.m.__fireTimers()
    assertEqual(RT.Placement(), "docked")
    local hb = RT.Chrome().hb
    assertEqual(table.concat(hb.order, ","), "shop,track,fold,dock,lock,minimize,settings,close")
    assertFalse(hb.minimize:GetShownState(), "docked: no minimize mark")
    assertTrue(hb.offsets.minimize == nil, "and no slot for it")
    RT.Float()
    assertTrue(hb.minimize:GetShownState(), "floating: the mark")
    assertTrue(hb.offsets.minimize ~= nil, "in its slot")
    RT.Dock()
    assertFalse(hb.minimize:GetShownState(), "docked again: gone")
    c.done()
end)

test("minimize: a floating Recipe tree folds to its title bar by its top edge, writing no point; the details fold stays", function()
    -- red under: a fold that keeps FLOAT_H, a CENTER anchor kept (the title bar would drop to the
    -- middle), a fold written into tree.point, or the details fold mark gone or retitled
    local c = Env.setup(T)
    local NS, L = c.NS, c.NS.L
    local RT, WIN = NS.RecipeTree, NS.Constants.RECIPE_TREE
    NS.SetByPath("tree.dock", false)
    RT.Show()
    local f, chrome = RT.Frame(), RT.Chrome()
    chrome.titleBar:__setGeom(WIN.W, TITLE_H)
    local h = spyHeight(f)
    click(chrome.hb.minimize)
    assertTrue(NS.GetSetting("tree.minimized"), "the mark writes tree.minimized")
    assertTrue(RT.IsMinimized())
    assertEqual(h.last, 2 + TITLE_H, "the title bar's height")
    for _, key in ipairs({ "header", "body", "actionBar", "footer" }) do
        assertFalse(chrome[key]:IsShown(), key .. " hidden folded")
    end
    local p, _, rp, x, y = f:GetPoint(1)
    assertEqual(p .. ">" .. rp, "TOP>CENTER", "the center drop stands by its top")
    assertEqual(x, 0)
    assertEqual(y, WIN.FLOAT_H / 2, "where the expanded window's top is")
    assertEqual(NS.db.profile.tree.point, nil, "no point saved")
    local fold = chrome.hb.extras.fold
    assertTrue(fold ~= nil and fold:GetShownState(), "the details fold keeps its own mark (D6)")
    assertEqual(fold.__tip, L["Hide details"], "its tooltip (D6)")
    click(chrome.hb.minimize)
    assertFalse(RT.IsMinimized())
    assertEqual(h.last, WIN.FLOAT_H, "FLOAT_H again")
    assertEqual((f:GetPoint(1)), "CENTER", "at its saved center")
    assertTrue(chrome.body:IsShown())
    c.done()
end)

test("minimize: a docked Recipe tree lays out expanded with tree.minimized on, and folds when it floats", function()
    -- red under: a docked window folded by a stored minimize (D2: the mark is not there to undo it)
    local c, P = Env.setup(T)
    local NS = c.NS
    local RT = NS.RecipeTree
    NS.SetByPath("tree.minimized", true)
    P.pf:Show()
    c.m.__fireTimers()
    assertEqual(RT.Placement(), "docked")
    local f, chrome = RT.Frame(), RT.Chrome()
    assertFalse(RT.IsMinimized(), "docked: expanded")
    assertTrue(chrome.body:IsShown() and chrome.footer:IsShown(), "its panes and Footer up")
    assertEqual(f:GetNumPoints(), 2, "on the host's top and bottom")
    RT.Float()
    assertTrue(RT.IsMinimized(), "floating: folded again")
    assertFalse(chrome.body:IsShown())
    c.done()
end)

test("minimize: test mode's sample Recipe tree lays out expanded and its mark moves nothing", function()
    -- red under: the skin preview's sample folded away, or test mode writing tree.minimized
    local c = Env.setup(T)
    local NS = c.NS
    local RT = NS.RecipeTree
    NS.SetByPath("tree.dock", false)
    NS.SetByPath("tree.minimized", true)
    RT.Show({ quiet = true })
    assertFalse(RT.IsMinimized(), "the sample is laid out expanded")
    click(RT.Chrome().hb.minimize)
    assertTrue(NS.GetSetting("tree.minimized"), "the mark wrote nothing")
    assertFalse(RT.IsMinimized())
    c.done()
end)

-- ── a drop while folded (TC-M6REV) ──────────────────────────────────────────────────────────

-- The client re-anchors a dropped frame by its nearest point: arm a folded window's drop in the
-- screen's lower half (BOTTOMLEFT, its top `FOLDED_TOP` up) and fire the title bar's drag stop.
local FOLDED_TOP = 400 + 2 + TITLE_H
local function dropFoldedLow(c, f)
    local real = rawget(f, "GetPoint")
    rawset(f, "GetPoint", function() return "BOTTOMLEFT", c.m.UIParent, "BOTTOMLEFT", 300, 400 end)
    rawset(f, "GetLeft", function() return 300 end)
    rawset(f, "GetTop", function() return FOLDED_TOP end)
    f.titleBar:__fire("OnDragStop")
    return function() rawset(f, "GetPoint", real) end   -- the real anchors again
end

local function byTop(pt)
    return type(pt) == "table" and table.concat({ pt[1], pt[2], pt[3], pt[4] }, ",") or tostring(pt)
end

test("minimize: a window dropped while folded saves its top-left, so the title bar stays put expanded and after a reload", function()
    -- red under: the folded frame's BOTTOMLEFT (or CENTER) saved as is: TC.FoldPoint then lifts the
    -- folded window by the expanded height on the next open, and the expanded one grows up from it
    local want = "TOPLEFT,BOTTOMLEFT,300," .. FOLDED_TOP
    local c, SW = openShop()
    local f = SW.Frame()
    SW.Chrome().titleBar:__setGeom(c.NS.Constants.SHOP_WINDOW.WIDTH, TITLE_H)
    click(SW.Chrome().hb.minimize)
    dropFoldedLow(c, f)
    assertEqual(byTop(c.NS.db.char.shopPoint), want, "the shopping list: by its top-left")
    c.done()

    c = Env.setup(T)
    c.NS.SetByPath("tracker.minimized", true)
    c.NS.Tracker:Add(I.dagger, 1)
    f = c.NS.Tracker.Frame()
    f.titleBar:__setGeom(200, TITLE_H)
    dropFoldedLow(c, f)
    assertEqual(byTop(c.NS.db.char.trackerPoint), want, "the tracker: by its top-left")
    c.done()

    c = Env.setup(T)
    local RT = c.NS.RecipeTree
    c.NS.SetByPath("tree.dock", false)
    RT.Show()
    RT.Chrome().titleBar:__setGeom(c.NS.Constants.RECIPE_TREE.W, TITLE_H)
    click(RT.Chrome().hb.minimize)
    local restore = dropFoldedLow(c, RT.Frame())
    assertEqual(byTop(c.NS.db.profile.tree.point), want, "the Recipe tree: by its top-left")
    restore()
    RT.Minimize(false)
    local p, _, rp, x, y = RT.Frame():GetPoint(1)
    assertEqual(table.concat({ p, rp, x, y }, ","), want, "expanded, its top stays where the folded bar was")
    c.done()
end)

test("minimize: a window dropped expanded still saves the point the client gave it", function()
    -- red under: every drop saved by its top-left, rewriting the expanded windows' existing behavior
    local c, SW = openShop()
    local f = SW.Frame()
    rawset(f, "GetPoint", function() return "BOTTOMLEFT", c.m.UIParent, "BOTTOMLEFT", 300, 400 end)
    f.titleBar:__fire("OnDragStop")
    assertEqual(byTop(c.NS.db.char.shopPoint), "BOTTOMLEFT,BOTTOMLEFT,300,400")
    c.done()
end)

test("minimize: every minimized row is a profile bool drawn by no control, default false", function()
    -- red under: a row missing from the schema (the CLI and the page's Defaults could not reach it),
    -- a drawn control, or a default that folds an existing profile's windows
    local c = SE.setup()
    local NS = c.NS
    for _, path in ipairs({ "shop.minimized", "tracker.minimized", "tree.minimized" }) do
        local row = NS.FindSchemaRow(path)
        assertTrue(row ~= nil, path .. " is a schema row")
        assertEqual(row.type, "bool", path .. " a bool")
        assertTrue(row.skipRender == true, path .. " drawn by no control")
        assertEqual(row.default, false, path .. " defaults expanded")
    end
    c.done()
end)
