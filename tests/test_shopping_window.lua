-- tests/test_shopping_window.lua — the shopping window (modules/ShoppingWindow.lua): its title and
-- marks, the column header, the rows' stripe, hover and tooltip, the action bar and the Footer, its
-- height, its drag and remembered point, and each row's − + × controls. The list and the buy are
-- tests/test_shopping.lua's; the fake merchant is tests/shopping_env.lua's.
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local FDBK = dofile("tests/_kit/mock_foreverdb.lua")
local E = dofile("tests/shopping_env.lua")
local F = FDBK.IDS
local KIT, BLADE_KIT = E.KIT, E.BLADE_KIT
local setup = E.setup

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

test("shopping: titled TradeCraft - Shopping List; minimize, settings then close, the title fitted clear of them", function()
    -- red under: the v0.1.0 "Buy missing mats" title, a companion with the close alone (C06: it opens
    -- on MERCHANT_SHOW and from /tc shop and keeps its own point, so it owes the settings mark), a
    -- settings mark opening any page but Shopping and tracker, or a title bar whose height is a copy
    -- of title.height (C.SHOP_WINDOW.TITLE_H, D7)
    local c = setup({ items = { { id = F.ore } } })
    c.NS.Shopping:Add(KIT, 1)
    c.M.open()
    local SW = c.NS.ShoppingWindow
    local chrome = SW.Chrome()
    assertTrue(chrome ~= nil, "built through NS.TreeChrome")
    local title = chrome.title
    assertEqual(title:GetText(), "TradeCraft - Shopping List")
    assertEqual(title:GetText(), c.NS.TreeChrome.Title(c.NS.L["Shopping List"]))
    local hb = chrome.hb
    assertTrue(hb.companion ~= true, "not a companion")
    assertTrue(hb.settings ~= nil, "the settings mark")
    assertTrue(hb.close ~= nil, "the close mark")
    assertEqual(table.concat(hb.order, ","), "minimize,settings,close", "minimize, settings, then close (MIN-TC)")
    -- Centered, the title would run under the minimize mark at 300 px (7 px a character, as the card
    -- layout test reads text), so it is fitted: left-anchored, its right bound 4 px left of the
    -- leftmost mark, and the words still fit between the two.
    local H = c.NS.Widgets.HEADER
    local barW = c.NS.Constants.SHOP_WINDOW.WIDTH - 2 * c.NS.TreeChrome.TITLE_INSET
    local textW = #title:GetText() * 7
    local marksW = H.PAD + #hb.order * H.SIZE + (#hb.order - 1) * H.GAP
    assertTrue((barW - textW) / 2 < marksW + 4, "centered, it would not clear the three marks")
    local p1, _, rp1, x1 = title:GetPoint(1)
    assertEqual(p1 .. ">" .. rp1, "LEFT>LEFT", "left-anchored on the title bar")
    local p2, r2, rp2, x2 = title:GetPoint(2)
    assertEqual(p2 .. ">" .. rp2, "RIGHT>LEFT", "bounded on the right")
    assertTrue(r2 == hb.minimize, "by the minimize mark, the leftmost")
    assertTrue(x2 <= -4, "4 px clear of it")
    assertTrue(x1 + textW <= barW - marksW - 4, "the whole title fits left of the marks")
    local realOpen, page = c.NS.OpenOptionsPanel, nil
    c.NS.OpenOptionsPanel = function(key) page = key end
    hb.settings:__fire("OnClick", "LeftButton")
    c.NS.OpenOptionsPanel = realOpen
    assertEqual(page, "shop", "the settings mark opens the Shopping and Tracker page")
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

test("shopping window: the Footer's pixel watch stops at our window", function()
    -- red under: NS.MakeFooter without pixelStopAt (the Footer's walk post-hooks SetScale on UIParent)
    local c = setup({ items = { { id = F.ore } } })
    local NS = c.NS
    -- UIParent as no watch has seen it yet (the library hooks a frame once), counted through the
    -- kit's hook record (revision 72)
    local Core, ui = c.m.LibStub("LibKa0s-Core-1.0"), c.m.UIParent
    local function uiHooks()
        local n = 0
        for _, h in ipairs(c.m.__hooks()) do
            if h.target == ui and h.name == "SetScale" then n = n + 1 end
        end
        return n
    end
    local scale, before = Core.__pxScales[ui], uiHooks()
    Core.__pxScales[ui] = nil
    NS.Shopping:Add(KIT, 1)
    c.M.open()
    local after = uiHooks()
    Core.__pxScales[ui] = Core.__pxScales[ui] or scale
    local SW = NS.ShoppingWindow
    assertTrue(SW.Chrome().footer.line ~= nil, "the library Footer is built")
    assertTrue(Core.__pxStops[SW.Frame()] == true, "our window is a pixel stop")
    assertEqual(after, before, "no SetScale post-hook on UIParent")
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

test("shopping: the Price cell, the row's tooltip and the total are drawn in coins (SIM TS-6)", function()
    -- red under: NS.Format.Money ("1s 80c") in moneyText or the footer
    local c = setup({ items = { { id = F.ore } } })
    c.m.C_CurrencyInfo = { GetCoinTextureString = function(n) return "<coins " .. n .. ">" end }
    local L = c.NS.L
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local lines, realShow = nil, Tip.ShowLines
    Tip.ShowLines = function(el, title, got, ...) lines = got return realShow(el, title, got, ...) end
    c.NS.Shopping:Add(KIT, 1)
    c.M.open()
    local ore = c.row(F.ore)
    assertEqual(ore.price:GetText(), "<coins 180>", "3 at 60c")
    ore:__fire("OnEnter")
    local right = {}
    for _, line in ipairs(lines or {}) do if type(line) == "table" and line.left then right[line.left] = line.right end end
    assertEqual(right[L["Each"]], "<coins 60>")
    assertEqual(right[L["Price"]], "<coins 180>")
    assertEqual(c.NS.ShoppingWindow.Chrome().footer.left:GetText(), L["Total: %s"]:format("<coins 180>"))
    Tip.ShowLines = realShow
    c.done()
end)

test("shopping: the Price cell is wide enough for gold, silver and copper", function()
    -- red under: a 60px cell that cuts "12g 34s 56c" off, or an 80px one that cuts its coins off: six digits at
    -- about 6 px, three 14 px icons and two spaces, about 84 px
    local c = setup()
    local C = c.NS.Constants
    assertTrue(C.SHOP_WINDOW.COL_PRICE - C.TREE.GAP >= 88, "the Price cell's width")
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

test("shopping: SHOP_ADD (every Add to shopping list) adds the recipe and opens the list", function()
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
    c.done()
    c = setup({ load = false })       -- ForeverDB not loaded yet: the add waits on its load
    c.m.inCombat = true
    c.NS.bus:SendMessage(c.NS.MSG.SHOP_ADD, KIT, 1)
    assertFalse(c.NS.ShoppingWindow.IsShown(), "waiting on combat: no list yet")
    c.m.inCombat = false
    c.m.__fireEvent("PLAYER_REGEN_ENABLED")
    c.m.__fireTimers()
    c.m.__fireTimers()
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

test("test mode: the shopping window opens on its sample list under its strip, buys nothing, and off takes it down", function()
    -- red under: a shopping window test mode never opens (preview-mode: a window the player places), a
    -- sample that reaches char.shopping, a Buy, Later or row control that acts on the sample, or a
    -- window test mode opened left up after it ends
    local c = setup({ items = { { id = 2880, price = 2 } } })   -- a vendor that sells Weak Flux
    local NS, SW = c.NS, c.NS.ShoppingWindow
    c.M.open()
    assertFalse(SW.IsShown(), "precondition: nothing listed, no window")
    assertTrue(NS.ToggleTestMode(), "on")
    assertTrue(SW.IsShown(), "the window opens")
    local strip = SW.Frame().strip
    assertTrue(strip ~= nil and strip:IsShown(), "under its test strip")
    local rows = c.rows()
    assertEqual(#rows, 3, "the sample's three rows")
    local info = SW.Info(rows[1])
    assertEqual(info.itemID .. " x" .. info.n, "2880 x3", "Weak Flux x3, the tree sample's vendor leaf")
    assertEqual(SW.Total(), 123462, "Weak Flux at 2c each and the Rune Thread, never the row not sold here")
    c.buy()
    assertEqual(#c.M.buys, 0, "Buy buys nothing")
    rows[1].plus:__fire("OnClick")
    rows[1].remove:__fire("OnClick")
    SW.LaterButton():__fire("OnClick", "LeftButton")
    assertTrue(SW.IsShown(), "Later leaves the sample up")
    assertEqual(#NS.Shopping:List(), 0, "the player's list is untouched")
    assertEqual(#c.rows(), 3, "and the sample rows still there")
    assertFalse(NS.ToggleTestMode(), "off")
    assertFalse(SW.IsShown(), "the window test mode opened is down")
    -- a window the player had open shows the sample, then their own list again
    NS.Shopping:Add(KIT, 1)
    SW.Show(NS.Shopping:OnMerchantShow())
    local before = #c.rows()
    NS.ToggleTestMode()
    assertEqual(SW.Info(c.rows()[1]).itemID, 2880, "the sample in the player's window")
    NS.ToggleTestMode()
    assertTrue(SW.IsShown(), "the player's window stays")
    assertEqual(#c.rows(), before, "on their own list")
    assertFalse(SW.Frame().strip:IsShown(), "with no strip")
    c.done()
end)

test("test mode: the shopping sample shows a price over 10 gold and a row not sold here", function()
    -- red under: a sample of one cheap row, so neither the Price column's width at three coins (sized by
    -- rule, never measured) nor the muted row a vendor does not sell can be seen before a player meets them
    local c = setup()
    local NS, SW = c.NS, c.NS.ShoppingWindow
    NS.Format.Coins = function(n) return "<coins " .. n .. ">" end
    NS.ToggleTestMode()
    local rows = c.rows()
    assertEqual(#rows, 3, "three rows")
    local thread, coarse = rows[2], rows[3]
    assertEqual(SW.Info(thread).itemID, 14341, "Rune Thread, sold")
    assertEqual(thread.price:GetText(), "<coins 123456>", "12g 34s 56c, the width the column is sized for")
    assertTrue(SW.Info(thread).checked, "ticked")
    assertEqual(SW.Info(coarse).itemID, 2320, "Coarse Thread, last as an unsold row is")
    assertEqual(coarse.note:GetText(), NS.L["not sold here"], "it says so")
    assertEqual(coarse.price:GetText(), "", "with no price")
    assertFalse(SW.Info(coarse).checked, "and no tick")
    c.done()
end)

test("shopping: a Shift left-click on a row links (or AH-searches) its item; a plain click does nothing", function()
    -- red under: rows that take no Shift-click (the owner, 2026-12-18: Shift-click at the AH)
    local c = setup({ items = { { id = F.ore } } })
    local NS = c.NS
    local got = {}
    NS.TreeNav.LinkItem = function(id) got[#got + 1] = id return true end
    NS.Shopping:Add(KIT, 1)
    c.M.open()
    local ore = c.row(F.ore)
    ore:__fire("OnMouseUp", "LeftButton")
    assertEqual(#got, 0, "a plain click does nothing")
    c.m.IsShiftKeyDown = function() return true end
    ore:__fire("OnMouseUp", "LeftButton")
    c.m.IsShiftKeyDown = function() return false end
    assertEqual(#got, 1, "a Shift left-click links")
    assertEqual(got[1], F.ore, "the row's item")
    c.done()
end)

test("shopping: a row's item icon is game icon art, cropped 0.08 a side (skinning-§11)", function()
    -- red under: the row's icon drawn whole (IR-R-TradeCraft, the owner's R10)
    local c = setup({ items = { { id = F.ore } } })
    c.NS.Shopping:Add(KIT, 1)
    c.M.open()
    local tc = { c.row(F.ore).icon:GetTexCoord() }   -- UL, LL, UR, LR
    assertEqual(("%.2f,%.2f,%.2f,%.2f"):format(tc[1], tc[7], tc[2], tc[8]), "0.08,0.92,0.08,0.92", "cropped")
    c.done()
end)
