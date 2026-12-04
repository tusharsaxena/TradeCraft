-- tests/test_matsbar_layout.lua — the mats bar's layouts: the bar layout and its flyout
-- (modules/MatsBarBar.lua) and the grid layout (modules/MatsBarGrid.lua), out of tests/test_matsbar.lua.
-- The fixture is tests/matsbar_env.lua's. Every id is invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local E = dofile("tests/matsbar_env.lua")
local bags, HELD = E.bags, E.HELD
local HERB_A, HERB_B, HERBS = E.HERB_A, E.HERB_B, E.HERBS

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
        { "horizontal", 400, 100, "up", "BOTTOMLEFT", 1, 1 },
        { "horizontal", 400, 700, "down", "TOPLEFT", 1, -1 },
        { "vertical", 100, 400, "right", "TOPLEFT", 1, -1 },
        { "vertical", 900, 400, "left", "TOPRIGHT", -1, -1 },
    }
    for _, c in ipairs(cases) do
        NS.SetByPath("bar.orientation", c[1])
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

test("mats bar: a category label is one step wide and one line", function()
    local B = bags(HELD)
    local b = B.NS.MatsBar.Icons()[1]
    local look = B.NS.MatsBar.Look()
    assertEqual(b.label:GetWidth(), look.size + look.gap)
    assertFalse(b.label:CanWordWrap())
end)
