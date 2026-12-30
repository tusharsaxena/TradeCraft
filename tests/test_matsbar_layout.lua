-- tests/test_matsbar_layout.lua — the mats bar's layouts: the bar layout and its flyout
-- (modules/MatsBarBar.lua) and the grid layout (modules/MatsBarGrid.lua), out of tests/test_matsbar.lua.
-- The fixture is tests/matsbar_env.lua's. Every id is invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local E = dofile("tests/matsbar_env.lua")
local bags, HELD = E.bags, E.HELD
local HERB_A, HERB_B, CLOTH, STONE, HERBS = E.HERB_A, E.HERB_B, E.CLOTH, E.STONE, E.HERBS

test("mats bar: bar layout, one button per held category with its top icon, total and label", function()
    local B = bags(HELD)
    B.NS.MatsBar.Refresh()
    assertTrue(B.NS.MatsBar.IsShown(), "a locked bar with mats shows")
    local icons = B.NS.MatsBar.Icons()
    assertEqual(#icons, 2)
    assertEqual(icons[1].icon:GetTexture(), 5000 + (HERB_B % 1000), "the most-held herb's icon")
    assertEqual(icons[1].count:GetText(), "45")
    assertEqual(icons[1].label:GetText(), "Herb")
    B.NS.SetByPath("bar.labels", false)
    B.NS.SetByPath("bar.counts", false)
    icons = B.NS.MatsBar.Icons()
    assertEqual(icons[1].label:GetText(), "")
    assertEqual(icons[1].count:GetText(), "")
end)

test("mats bar: layout switch rebuilds without leaking frames (Pool)", function()
    local B = bags(HELD)
    B.NS.MatsBar.Refresh()
    local MB = B.NS.MatsBar
    MB.SetLayout("grid")
    assertEqual(#MB.Icons(), 0, "no category button is left on screen in the grid")
    assertEqual(#MB.Slots(), 3, "one slot per held item")
    MB.SetLayout("bar")
    local before = MB.PoolSizes()
    for _ = 1, 5 do
        MB.SetLayout("grid")
        MB.SetLayout("bar")
    end
    local after = MB.PoolSizes()
    for name, n in pairs(before) do
        assertEqual(after[name], n, "the " .. name .. " pool made no new frames")
    end
    assertEqual(#MB.Icons(), 2)
    assertEqual(#MB.Slots(), 0, "no grid slot is left on screen on the bar")
end)

test("mats bar: grid layout, one row per category, sorted by count or by name", function()
    local B = bags(HELD)
    B.NS.SetByPath("bar.layout", "grid")
    local rows = B.NS.MatsBar.GridRows()
    assertEqual(#rows, 2)
    assertEqual(rows[1].label:GetText(), "Herb")
    assertEqual(rows[1].items[1], HERB_B, "most held first")
    assertEqual(rows[1].items[2], HERB_A)
    B.NS.SetByPath("bar.gridSort", "name")
    rows = B.NS.MatsBar.GridRows()
    assertEqual(rows[1].items[1], HERB_B, "Amberweed before Bitterleaf")
    B.names[HERB_B] = "Zestroot"
    B.NS.MatsBar.Refresh()
    rows = B.NS.MatsBar.GridRows()
    assertEqual(rows[1].items[1], HERB_A, "by name: Bitterleaf before Zestroot")
end)

test("mats bar: the flyout has no header and no hint line", function()
    -- red under: v0.1.0's flyout, "Herb · 2 items · 45 total" over the slots and the hint under them
    local B = bags(HELD)
    local herb = B.NS.MatsBar.Icons()[1]
    herb:__fire("OnEnter")
    local fly = B.NS.MatsBarBar.Flyout()
    assertTrue(fly ~= nil and fly:IsShown(), "hover opens the flyout")
    assertEqual(fly.header, nil, "no header")
    assertEqual(fly.hint, nil, "no hint line")
    assertEqual(#B.NS.MatsBarBar.FlyoutSlots(), 2, "the category's items")
    herb:__fire("OnLeave")
    B.m.__fireTimers()
    assertFalse(fly:IsShown(), "leaving closes it after the grace delay")
end)

-- Review Focus 5.
test("mats bar: six mats are one column, seven are rows of four, thirty clamp to the screen; the biggest stack is nearest the bar", function()
    -- red under: v0.1.0's five-to-a-row grid, a flyout in bag order, or one that can run off the screen
    local B = bags({ { HERBS[1], 5 }, { HERBS[2], 20 }, { HERBS[3], 10 } })
    local BL = B.NS.MatsBarBar
    local function shape(n)
        local s = BL.FlyoutLayout(n)
        return s.cols .. "x" .. s.rows
    end
    assertEqual(shape(6), "1x6", "six: one column")
    assertEqual(shape(7), "4x2", "seven: rows of four")
    assertEqual(shape(30), "4x8", "thirty: eight rows of four")
    assertEqual(shape(1), "1x1")
    local herb = B.NS.MatsBar.Icons()[1]
    rawset(herb, "GetCenter", function() return 400, 100 end)
    rawset(B.m.UIParent, "GetHeight", function() return 768 end)
    herb:__fire("OnEnter")
    assertEqual(BL.Direction(), "up", "low on the screen it opens upward")
    local nearest, best
    for _, s in ipairs(BL.FlyoutSlots()) do
        local off = BL.SlotOffset(s)
        if best == nil or off < best then nearest, best = s, off end
    end
    assertEqual(B.NS.MatsBarSlot.Info(nearest).itemID, HERBS[2], "the stack of 20 sits next to the button")
    assertEqual(best, 0, "with no offset from it")
    local fly = BL.Flyout()
    assertTrue(fly:IsClampedToScreen(), "the flyout is clamped to the screen")
    -- thirty held herbs: eight rows of four, every one laid, still clamped
    BL.Close()
    local thirty = {}
    for i, id in ipairs(HERBS) do thirty[i] = { id, i } end
    B.slots = thirty
    B.bump()
    herb = B.NS.MatsBar.Icons()[1]
    rawset(herb, "GetCenter", function() return 400, 100 end)
    herb:__fire("OnEnter")
    assertEqual(#BL.FlyoutSlots(), 30)
    nearest, best = nil, nil
    for _, s in ipairs(BL.FlyoutSlots()) do
        local off = BL.SlotOffset(s)
        if best == nil or off < best then nearest, best = s, off end
    end
    assertEqual(B.NS.MatsBarSlot.Info(nearest).n, 30, "the biggest of thirty is in the row by the button")
    assertTrue(BL.Flyout():IsClampedToScreen())
    rawset(B.m.UIParent, "GetHeight", nil)
end)

test("mats bar: the flyout opens on hover out of combat only and builds no secure frame", function()
    -- red under: a hover opening the flyout in combat, or any secure template on the bar
    local B = bags(HELD)
    local herb = B.NS.MatsBar.Icons()[1]
    B.m.inCombat = true
    herb:__fire("OnEnter")
    local fly = B.NS.MatsBarBar.Flyout()
    assertTrue(fly == nil or not fly:IsShown(), "no flyout on a hover in combat")
    herb:__fire("OnLeave")
    B.m.inCombat = false
    herb:__fire("OnEnter")
    fly = B.NS.MatsBarBar.Flyout()
    assertTrue(fly:IsShown(), "out of combat it opens")
    B.NS.SetByPath("bar.layout", "grid")
    assertTrue(#B.made > 0, "frames were recorded")
    for _, e in ipairs(B.made) do
        assertTrue(not tostring(e.template or ""):find("Secure", 1, true), "no secure template: " .. tostring(e.template))
    end
end)

test("mats bar: in combat a hover on another category lets the open flyout close after its grace", function()
    -- red under: the other category's hover canceling the close, so the first category's flyout
    -- stays up under a button it does not belong to
    local B = bags(HELD)
    local icons = B.NS.MatsBar.Icons()
    local herb, cloth = icons[1], icons[2]
    assertTrue(B.NS.MatsBarSlot.Info(herb).cat.key ~= B.NS.MatsBarSlot.Info(cloth).cat.key, "two categories")
    herb:__fire("OnEnter")
    local fly = B.NS.MatsBarBar.Flyout()
    assertTrue(fly:IsShown(), "open out of combat")
    B.m.inCombat = true
    herb:__fire("OnLeave")
    herb:__fire("OnEnter")
    B.m.__fireTimers()
    assertTrue(fly:IsShown(), "back on its own category it stays")
    herb:__fire("OnLeave")
    cloth:__fire("OnEnter")
    B.m.__fireTimers()
    assertFalse(fly:IsShown(), "on another category it closes after the grace")
    B.m.inCombat = false
end)

test("mats bar: the flyout lays its slots from the corner by the button in all four directions, sideways on a vertical bar", function()
    -- red under: a wrong corner or sign in placeSlot (the biggest stack on the far side, slots laid
    -- outside the flyout), or a vertical flyout's width and height left unswapped
    local held = {}
    for i = 1, 7 do held[i] = { HERBS[i], i == 2 and 50 or i } end
    local B = bags(held)
    local NS = B.NS
    local BL = NS.MatsBarBar
    rawset(B.m.UIParent, "GetHeight", function() return 768 end)
    rawset(B.m.UIParent, "GetWidth", function() return 1024 end)
    local function openAt(x, y)
        BL.Close()
        local herb = NS.MatsBar.Icons()[1]
        rawset(herb, "GetCenter", function() return x, y end)
        herb:__fire("OnEnter")
        local fly, w, h = BL.Flyout(), nil, nil
        rawset(fly, "SetSize", function(_, fw, fh) w, h = fw, fh end)
        BL.Close()
        herb:__fire("OnEnter")
        rawset(fly, "SetSize", nil)
        local biggest
        for _, s in ipairs(BL.FlyoutSlots()) do
            if NS.MatsBarSlot.Info(s).n == 50 then biggest = s end
        end
        return BL.Direction(), biggest, w, h
    end
    local cases = {
        { "right", 400, 100, "up", "BOTTOMLEFT", 1, 1 },
        { "right", 400, 700, "down", "TOPLEFT", 1, -1 },
        { "down", 100, 400, "right", "TOPLEFT", 1, -1 },
        { "down", 900, 400, "left", "TOPRIGHT", -1, -1 },
    }
    for _, c in ipairs(cases) do
        NS.SetByPath("bar.grow", c[1])
        local dir, biggest, w, h = openAt(c[2], c[3])
        assertEqual(dir, c[4], c[1] .. " at " .. c[2] .. "," .. c[3])
        assertTrue(biggest ~= nil, dir .. ": the stack of 50 is laid")
        local corner, x, y = BL.SlotPlace(biggest)
        assertEqual(corner, c[5], dir .. ": laid from the flyout's corner by the button")
        assertEqual(BL.SlotOffset(biggest), 0, dir .. ": the stack of 50 next to the button")
        assertTrue(x * c[6] > 0 and y * c[7] > 0, dir .. ": inside the flyout, x " .. x .. " y " .. y)
        if dir == "up" or dir == "down" then
            assertTrue(w > h, dir .. ": rows of four run along the bar, " .. w .. " x " .. h)
        else
            assertTrue(h > w, dir .. ": turned sideways, four along the bar and two out, " .. w .. " x " .. h)
        end
    end
    -- six on a vertical bar: one row of six running away from the button
    local six = {}
    for i = 1, 6 do six[i] = { HERBS[i], i } end
    B.slots = six
    B.bump()
    local look = NS.MatsBar.Look()
    local step, pad = look.size + look.gap, NS.Constants.MATS_BAR.FLY_PAD
    local dir, _, w, h = openAt(100, 400)
    assertEqual(dir, "right")
    assertEqual(w, 6 * step - look.gap + 2 * pad, "six steps out")
    assertEqual(h, step - look.gap + 2 * pad, "one step along the bar")
    rawset(B.m.UIParent, "GetHeight", nil)
    rawset(B.m.UIParent, "GetWidth", nil)
end)

test("mats bar: the flyout opens upward low on the screen and downward high on it", function()
    local B = bags(HELD)
    B.NS.MatsBar.Refresh()
    local herb = B.NS.MatsBar.Icons()[1]
    local MBB = B.NS.MatsBarBar
    rawset(herb, "GetCenter", function() return 400, 100 end)
    rawset(B.m.UIParent, "GetHeight", function() return 768 end)
    herb:__fire("OnEnter")
    assertEqual(MBB.Direction(), "up", "a button in the screen's lower half opens upward")
    MBB.Close()
    rawset(herb, "GetCenter", function() return 400, 700 end)
    herb:__fire("OnEnter")
    assertEqual(MBB.Direction(), "down", "a button in the upper half opens downward")
    rawset(B.m.UIParent, "GetHeight", nil)
end)

test("mats bar: with bar.flyout on click, hover does nothing and a click toggles", function()
    local B = bags(HELD)
    B.NS.SetByPath("bar.flyout", "click")
    local herb = B.NS.MatsBar.Icons()[1]
    herb:__fire("OnEnter")
    local fly = B.NS.MatsBarBar.Flyout()
    assertTrue(fly == nil or not fly:IsShown(), "hover opens nothing")
    herb:__fire("OnClick", "LeftButton")
    fly = B.NS.MatsBarBar.Flyout()
    assertTrue(fly:IsShown(), "a click opens it")
    herb:__fire("OnClick", "LeftButton")
    assertFalse(fly:IsShown(), "a second click closes it")
    herb:__fire("OnClick", "LeftButton")
    assertTrue(fly:IsShown())
    B.NS.MatsBar.Frame():__fire("OnMouseDown", "LeftButton")
    assertFalse(fly:IsShown(), "a click on the bar's body closes it")
end)

test("mats bar: the flyout is a popup one strata above the bar (frame-layering-§1)", function()
    -- red under: the flyout drawn at the bar's own HUD strata
    local B = bags(HELD)
    B.NS.MatsBar.Icons()[1]:__fire("OnEnter")
    local fly = B.NS.MatsBarBar.Flyout()
    assertEqual(fly:GetFrameStrata(), B.NS.Constants.LAYERS.STRATA.HUD_POPUP)
    assertEqual(B.NS.Constants.LAYERS.STRATA.HUD_POPUP, "HIGH")
    assertEqual(B.NS.MatsBar.Frame():GetFrameStrata(), B.NS.Constants.LAYERS.STRATA.HUD)
end)

test("mats bar: in click mode a press outside the flyout closes it, a press on it does not", function()
    -- red under: only a re-click or the bar's body closing it (frame-layering-§4), or a listener
    -- held while the flyout is closed
    local B = bags(HELD)
    B.NS.SetByPath("bar.flyout", "click")
    local herb = B.NS.MatsBar.Icons()[1]
    herb:__fire("OnClick", "LeftButton")
    local fly = B.NS.MatsBarBar.Flyout()
    assertTrue(fly:IsShown())
    assertTrue(fly:IsEventRegistered("GLOBAL_MOUSE_DOWN"), "listening while open")
    local overFly, overHerb = true, false
    rawset(fly, "IsMouseOver", function() return overFly end)
    rawset(herb, "IsMouseOver", function() return overHerb end)
    fly:__fire("OnEvent", "GLOBAL_MOUSE_DOWN", "LeftButton")
    assertTrue(fly:IsShown(), "a press on the flyout keeps it open")
    overFly, overHerb = false, true
    fly:__fire("OnEvent", "GLOBAL_MOUSE_DOWN", "LeftButton")
    assertTrue(fly:IsShown(), "a press on its own category button is the toggle's, not a dismissal")
    overHerb = false
    fly:__fire("OnEvent", "GLOBAL_MOUSE_DOWN", "LeftButton")
    assertFalse(fly:IsShown(), "a press anywhere else closes it")
    assertFalse(fly:IsEventRegistered("GLOBAL_MOUSE_DOWN"), "and stops listening")
end)

test("mats bar: a refused flyout listener is recorded, not raised, and the flyout still opens", function()
    -- red under: a raw fly:RegisterEvent(GLOBAL_MOUSE_DOWN) in BL.Open, its refusal raising out of
    -- the open and never reaching NS.rejectedEvents (/debug, Diagnostics)
    local B = bags(HELD)
    B.NS.SetByPath("bar.flyout", "click")
    local herb = B.NS.MatsBar.Icons()[1]
    herb:__fire("OnClick", "LeftButton")
    local fly = B.NS.MatsBarBar.Flyout()
    herb:__fire("OnClick", "LeftButton")
    assertFalse(fly:IsShown(), "closed again before the refusal is staged")
    local calls = 0
    rawset(fly, "RegisterEvent", function(_, event)
        calls = calls + 1
        error("refused " .. tostring(event))
    end)
    local ok = pcall(herb.__fire, herb, "OnClick", "LeftButton")
    assertTrue(ok, "the open does not raise")
    assertEqual(calls, 1, "the registration is still attempted")
    assertTrue(fly:IsShown(), "the flyout opens")
    local seen = false
    for _, e in ipairs(B.NS.rejectedEvents) do if e == "GLOBAL_MOUSE_DOWN" then seen = true end end
    assertTrue(seen, "the refusal is recorded in NS.rejectedEvents")
end)

test("mats bar: a category label is one step wide and one line", function()
    local B = bags(HELD)
    local b = B.NS.MatsBar.Icons()[1]
    local look = B.NS.MatsBar.Look()
    assertEqual(b.label:GetWidth(), look.size + look.gap)
    assertFalse(b.label:CanWordWrap())
end)

-- ── the window redo's R5: the Layout tab ────────────────────────────────────────────────────

-- Three held categories: a herb, a cloth and a stone.
local THREE = { { HERB_A, 10 }, { CLOTH, 8 }, { STONE, 3 } }

test("mats bar: bar grows right, left, up or down and wraps after N in the wrap direction", function()
    -- red under: v0.2.0's one row or one column (bar.orientation), a wrap that ignores its
    -- direction, or a padding that is not bar.padding
    local B = bags(THREE)
    local NS = B.NS
    local MB = NS.MatsBar
    assertEqual(#B.model(), 3, "three categories")
    local look = MB.Look()
    local sx, sy = look.size + look.gap, look.size + look.labelH + look.gap
    local function places()
        local out = {}
        for i, b in ipairs(MB.Icons()) do
            local x, y = MB.PlaceOf(b)
            out[i] = ("%d,%d"):format(math.floor(x / sx + 0.5), math.floor(y / sy + 0.5))
        end
        return table.concat(out, " ")
    end
    local function grow(dir, after, wrap)
        NS.SetByPath("bar.grow", dir)
        NS.SetByPath("bar.wrapAfter", after)
        if wrap then NS.SetByPath("bar.wrapGrow", wrap) end
        return places()
    end
    assertEqual(grow("right", 0), "0,0 1,0 2,0", "right: one row")
    assertEqual(grow("left", 0), "2,0 1,0 0,0", "left: the first category on the right")
    assertEqual(grow("down", 0), "0,0 0,1 0,2", "down: one column")
    assertEqual(grow("up", 0), "0,2 0,1 0,0", "up: the first category at the bottom")
    assertEqual(grow("right", 2, "down"), "0,0 1,0 0,1", "right, two a row, wrapping down")
    assertEqual(grow("right", 2, "up"), "0,1 1,1 0,0", "right, two a row, wrapping up")
    assertEqual(grow("left", 2, "down"), "1,0 0,0 1,1", "left, two a row, wrapping down")
    assertEqual(grow("down", 2, "right"), "0,0 0,1 1,0", "down, two a column, wrapping right")
    assertEqual(grow("down", 2, "left"), "1,0 1,1 0,0", "down, two a column, wrapping left")
    assertEqual(grow("up", 2, "right"), "0,1 0,0 1,1", "up, two a column, wrapping right")
    assertEqual(grow("right", 2, "left"), "0,0 1,0 0,1", "a wrap along the bar reads as the default across it")
    local f, w, h = MB.Frame(), nil, nil
    rawset(f, "SetSize", function(_, fw, fh) w, h = fw, fh end)
    NS.SetByPath("bar.padding", 10)
    grow("right", 2, "down")
    rawset(f, "SetSize", nil)
    assertEqual(w, 2 * sx - look.gap + 20, "two cells wide plus the padding on each side")
    local head = NS.MatsBarHeader.Height()   -- MH-01: the header over the slots
    assertEqual(h, 2 * sy - look.gap + 20 + head, "two rows high plus the padding and the header")
    local x, y = MB.PlaceOf(MB.Icons()[1])
    assertEqual(x .. "," .. y, "0," .. head, "the first cell at the padding's corner, under the header")
    NS.SetByPath("bar.labelSize", 14)
    assertEqual(MB.Look().labelLine, NS.Skin.HudFontSize(14, true) + NS.Constants.MATS_BAR.LABEL_PAD,
        "the label's line is the label's drawn size, the skin's HUD size taken in")
end)

test("mats bar: the flyout grows auto (away from the edge) or in the chosen direction; column max and rows-of follow the settings; sort by count, name or quality", function()
    -- red under: the fixed FLY_COLUMN_MAX and FLY_COLS, a direction that ignores bar.flyGrow, a
    -- flyout sorted by count whatever bar.flySort says, or a fixed scale, gap and grace
    local held = {}
    for i = 1, 4 do held[i] = { HERBS[i], 10 * i } end   -- Herb 0 x10 .. Herb 3 x40
    local B = bags(held)
    local NS = B.NS
    local BL = NS.MatsBarBar
    B.m.C_Item.GetItemQualityByID = function(id) return id == HERBS[2] and 4 or 1 end
    rawset(B.m.UIParent, "GetHeight", function() return 768 end)
    rawset(B.m.UIParent, "GetWidth", function() return 1024 end)
    local function open()
        BL.Close()
        local herb = NS.MatsBar.Icons()[1]
        rawset(herb, "GetCenter", function() return 400, 100 end)
        herb:__fire("OnEnter")
        return herb
    end
    local function first() return NS.MatsBarSlot.Info(BL.FlyoutSlots()[1]).itemID end
    local function shape(n)
        local s = BL.FlyoutLayout(n)
        return s.cols .. "x" .. s.rows
    end
    open()
    assertEqual(BL.Direction(), "up", "auto: low on the screen it opens upward")
    for _, dir in ipairs({ "down", "left", "right", "up" }) do
        NS.SetByPath("bar.flyGrow", dir)
        open()
        assertEqual(BL.Direction(), dir, "flyGrow " .. dir)
    end
    NS.SetByPath("bar.flyGrow", "auto")
    assertEqual(shape(4), "1x4", "four fit the default column of six")
    NS.SetByPath("bar.flyColumnMax", 3)
    NS.SetByPath("bar.flyCols", 2)
    assertEqual(shape(3), "1x3", "a column holds up to three")
    assertEqual(shape(4), "2x2", "then rows of two")
    assertEqual(shape(7), "2x4")
    open()
    assertEqual(first(), HERBS[4], "count: the stack of 40 nearest the button")
    NS.SetByPath("bar.flySort", "name")
    open()
    assertEqual(first(), HERBS[1], "name: Herb 0 first")
    NS.SetByPath("bar.flySort", "quality")
    open()
    assertEqual(first(), HERBS[2], "quality: the epic herb first")
    NS.SetByPath("bar.header", false)   -- the bare gap: tests/test_matsbar_header.lua holds the one over the header
    local scale, rel, gap
    rawset(BL.Flyout(), "SetScale", function(_, v) scale = v end)
    rawset(BL.Flyout(), "SetPoint", function(_, _, r, _, _, y) rel, gap = r, y end)
    NS.SetByPath("bar.flyScale", 1.5)
    NS.SetByPath("bar.flyGap", 9)
    local herb = open()
    rawset(BL.Flyout(), "SetScale", nil)
    rawset(BL.Flyout(), "SetPoint", nil)
    assertEqual(scale, 1.5, "the flyout's own scale")
    assertTrue(rel == herb, "anchored on its button")
    assertEqual(gap, 6, "the gap stays in the bar's pixels: 9 over the flyout's scale of 1.5")
    local delays = {}
    local real = NS.addon.ScheduleTimer
    NS.addon.ScheduleTimer = function(self, fn, delay)
        delays[#delays + 1] = delay
        return real(self, fn, delay)
    end
    NS.SetByPath("bar.flyCloseDelay", 1.2)
    herb = open()
    herb:__fire("OnLeave")
    NS.addon.ScheduleTimer = real
    assertEqual(delays[#delays], 1.2, "the close waits the set delay")
    rawset(B.m.UIParent, "GetHeight", nil)
    rawset(B.m.UIParent, "GetWidth", nil)
end)

-- ── a bag change that keeps the bar's shape (2026-12-10 perf capture, PF-TC-01) ─────────────

-- A fresh copy of HELD: these cases change stacks in place, and HELD is shared by every case.
local function held()
    local out = {}
    for i, s in ipairs(HELD) do out[i] = { s[1], s[2] } end
    return out
end

-- Count the lays of one layout module across `fn`.
local function lays(NS, module, fn)
    local real, n = NS[module].Lay, 0
    NS[module].Lay = function(...)
        n = n + 1
        return real(...)
    end
    fn()
    NS[module].Lay = real
    return n
end

test("mats bar: a bag change that keeps the bar's shape does not lay it again, and new counts land in place", function()
    -- red under: every BAGS_CHANGED releasing every pool and laying the bar out again
    local B = bags(held())
    local NS, MB = B.NS, B.NS.MatsBar
    MB.Refresh()
    local herb = MB.Icons()[1]
    assertEqual(lays(NS, "MatsBarBar", function() B.bump() end), 0, "the same bags: no lay")
    assertEqual(herb.count:GetText(), "45")
    B.slots[1][2] = 12   -- the first Bitterleaf stack, 10 to 12: the top item stays Amberweed
    assertEqual(lays(NS, "MatsBarBar", function() B.bump() end), 0, "new counts, same shape: no lay")
    assertTrue(MB.Icons()[1] == herb, "the same button stays on screen")
    assertEqual(herb.count:GetText(), "47", "the button takes the category's new total")
    local info = NS.MatsBarSlot.Info(herb)
    assertEqual(info.n, 47, "a click acts on the new total")
    assertEqual(info.cat.total, 47, "and its flyout opens on the new model")
    B.slots[1][2] = 40   -- Bitterleaf now outnumbers Amberweed: the button's icon changes
    assertEqual(lays(NS, "MatsBarBar", function() B.bump() end), 1, "a new top item lays the bar again")
    assertEqual(MB.Icons()[1].icon:GetTexture(), 5000 + (HERB_A % 1000))
    B.slots[#B.slots + 1] = { STONE, 2 }
    assertEqual(lays(NS, "MatsBarBar", function() B.bump() end), 1, "a new category lays the bar again")
    assertEqual(#MB.Icons(), 3)
end)

test("mats bar: an open flyout takes a bag change's new stacks without the bar being laid again", function()
    local B = bags(held())
    local NS, MB = B.NS, B.NS.MatsBar
    MB.Refresh()
    local herb = MB.Icons()[1]
    herb:__fire("OnEnter")
    assertEqual(B.slotFor(HERB_A).count:GetText(), "15")
    B.slots[1][2] = 11
    assertEqual(lays(NS, "MatsBarBar", function() B.bump() end), 0)
    assertEqual(NS.MatsBarBar.OpenKey(), "Herb", "the flyout stays open")
    assertEqual(B.slotFor(HERB_A).count:GetText(), "16", "and shows the new stack")
end)

test("mats bar: the grid keeps its slots through a bag change of counts alone", function()
    local B = bags(held())
    local NS, MB = B.NS, B.NS.MatsBar
    MB.SetLayout("grid")
    local cloth = B.slotFor(CLOTH)
    B.slots[3][2] = 9
    assertEqual(lays(NS, "MatsBarGrid", function() B.bump() end), 0, "new counts, same rows: no lay")
    assertTrue(B.slotFor(CLOTH) == cloth, "the same slot")
    assertEqual(cloth.count:GetText(), "9")
    assertEqual(NS.MatsBarSlot.Info(cloth).n, 9)
    B.slots[3][2] = 0   -- the cloth is gone: its row goes
    assertEqual(lays(NS, "MatsBarGrid", function() B.bump() end), 1, "a row gone lays the grid again")
    assertEqual(B.slotFor(CLOTH), nil)
end)

-- ── the account total on the bar layout (MA-04, docs/superpowers/specs/2026-12-24-matsbar-account-design.md) ──

test("mats bar: a category button shows the category's bags total and its account total; a category held only elsewhere is dimmed", function()
    -- red under: a category button with one number, or its account total missing from a recount
    local acct = { [HERB_A] = { Alt = { bank = 20 } }, [STONE] = { Alt = { mail = 4 } } }
    local B = bags(HELD)
    E.lootHistory(B, acct)
    B.holdingsChanged()
    local NS, MB = B.NS, B.NS.MatsBar
    MB.Refresh()
    local icons = MB.Icons()
    local herb, stone
    for _, b in ipairs(icons) do
        local info = NS.MatsBarSlot.Info(b)
        if info.cat.key == "Herb" then herb = b elseif info.cat.key == "Stone" then stone = b end
    end
    assertEqual(herb.count:GetText(), "45", "the category's bags total, as before")
    assertEqual(herb.total:GetText(), "/65", "and its account total: 35 + 30")
    assertFalse(herb.icon:IsDesaturated())
    assertTrue(stone ~= nil, "a category held only on an alt has its button")
    assertEqual(stone.count:GetText(), "0")
    assertEqual(stone.total:GetText(), "/4")
    assertFalse(stone.icon:IsDesaturated(), "dimmed, not desaturated")
    local shade = NS.Constants.MATS_BAR.AWAY_SHADE
    local vr, vg, vb = stone.icon:GetVertexColor()
    assertEqual(table.concat({ vr, vg, vb }, ","), table.concat({ shade, shade, shade }, ","), "the icon darkened")
    acct[HERB_A].Alt.bank = 25
    assertEqual(lays(NS, "MatsBarBar", function() B.holdingsChanged() end), 0, "a new total, same shape: no lay")
    assertTrue(MB.Icons()[1] == herb, "the same button")
    assertEqual(herb.total:GetText(), "/70", "the recount rewrites the account total")
    assertEqual(herb.count:GetText(), "45", "and keeps the bags total")
    herb:__fire("OnEnter")
    local slot = B.slotFor(HERB_A)
    assertEqual(slot.count:GetText(), "15", "the flyout slot's bags count")
    assertEqual(slot.total:GetText(), "/40", "and its account total")
    B.slots[1][2] = 11
    assertEqual(lays(NS, "MatsBarBar", function() B.bump() end), 0)
    assertEqual(herb.count:GetText(), "46", "a bag change recounts the bags total")
    assertEqual(herb.total:GetText(), "/71", "and the account total")
    assertEqual(B.slotFor(HERB_A).total:GetText(), "/41", "the open flyout too")
end)
