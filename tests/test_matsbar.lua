-- tests/test_matsbar.lua — the mats bar (the plan's M6): NS.MatsBar (modules/MatsBar.lua: the model
-- from a bag scan, the host frame, its switch and verb, the Master controls' visibility, scale,
-- opacity and lock, the reset position, the slot clicks and the hidden list), the bar + flyout
-- layout (modules/MatsBarBar.lua) and the grid layout (modules/MatsBarGrid.lua). Review Focus 2's
-- "uncached item" for the bar is here.
--
-- The bags are a fake C_Container on the fresh mock (bag 0 only), and each item's class answers
-- through C_Item.GetItemInfoInstant, so the category comes from the seed's subclass map. Every id
-- is invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

-- Invented items: two herbs, a cloth, a stone that is never held and a sword (not a trade good).
local HERB_A, HERB_B, CLOTH, STONE, SWORD = 990501, 990502, 990503, 990505, 990504
local CLASSES = {
    [HERB_A] = { 7, 9 }, [HERB_B] = { 7, 9 }, [CLOTH] = { 7, 5 }, [STONE] = { 7, 7 }, [SWORD] = { 2, 7 },
}
local NAMES = { [HERB_A] = "Bitterleaf", [HERB_B] = "Amberweed", [CLOTH] = "Coarse Cloth", [STONE] = "Grit",
                [SWORD] = "Blade" }

-- A fresh enabled addon over a fake bag. `B.slots` is bag 0's slots ({ itemID, stackCount } each),
-- `B.names` / `B.icons` what the client has cached, `B.requested` every item load asked for.
local function bags(slots, opts)
    opts = opts or {}
    local NS, _, m = T.enableAddon{ inCombat = opts.inCombat }
    local B = { NS = NS, m = m, slots = slots or {}, names = {}, icons = {}, requested = {}, links = {} }
    for id, name in pairs(NAMES) do B.names[id] = name end
    for id in pairs(CLASSES) do B.icons[id] = 5000 + (id % 1000) end
    m.C_Container = {
        GetContainerNumSlots = function(bag) return bag == 0 and #B.slots or 0 end,
        GetContainerItemInfo = function(bag, slot)
            local s = bag == 0 and B.slots[slot]
            if not s then return nil end
            return { itemID = s[1], stackCount = s[2] }
        end,
    }
    m.C_Item = m.C_Item or {}
    m.C_Item.GetItemInfoInstant = function(id)
        local c = CLASSES[id]
        if c then return id, nil, nil, nil, 134400, c[1], c[2] end
    end
    m.C_Item.GetItemNameByID = function(id) return B.names[id] end
    m.C_Item.GetItemIconByID = function(id) return B.icons[id] end
    m.C_Item.RequestLoadItemDataByID = function(id) B.requested[#B.requested + 1] = id end
    m.C_Item.GetItemInfo = function(id)
        local name = B.names[id]
        if name then return name, "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. name .. "]|h|r" end
    end
    m.ChatEdit_InsertLink = function(link) B.links[#B.links + 1] = link return true end
    m.IsAltKeyDown = function() return B.alt == true end
    m.IsShiftKeyDown = function() return B.shift == true end
    m.IsControlKeyDown = function() return false end
    -- The bags changed: one BAG_UPDATE_DELAYED, the debounce fires, BAGS_CHANGED refreshes the bar.
    function B.bump()
        m.__fireEvent("BAG_UPDATE_DELAYED")
        m.__fireTimers()
    end
    function B.model() return NS.MatsBar.Model() end
    function B.cat(key)
        for _, c in ipairs(B.model()) do if c.key == key then return c end end
    end
    -- The bags were filled after login: the client's BAG_UPDATE_DELAYED says so.
    B.bump()
    return B
end

local HELD = { { HERB_A, 10 }, { HERB_B, 30 }, { CLOTH, 8 }, { HERB_A, 5 }, { SWORD, 1 } }

local function keys(model)
    local out = {}
    for _, c in ipairs(model) do out[#out + 1] = c.key end
    return table.concat(out, ",")
end

-- ── the scaffold's cases: the switch, the Master controls ───────────────────────────────────

test("mats bar: the model is empty with empty bags, so a locked bar hides", function()
    local NS = T.enableAddon()
    assertEqual(#NS.MatsBar.Model(), 0)
    assertFalse(NS.MatsBar.IsShown())
end)

test("mats bar: unlocked, it stays on screen to be placed, its drag strip shown", function()
    local NS = T.enableAddon()
    NS.SetByPath("locked", false)
    assertTrue(NS.MatsBar.IsShown())
    local h = NS.MatsBar.Frame().handle
    assertTrue(h == nil or h:IsShown(), "the drag strip shows")
    NS.SetByPath("locked", true)
    assertFalse(NS.MatsBar.IsShown())
end)

test("mats bar: `/tc bar` flips bar.enabled through the seam", function()
    local NS = T.enableAddon()
    NS.Slash:OnSlash("bar")
    assertEqual(NS.GetSetting("bar.enabled"), false)
    NS.Slash:OnSlash("bar")
    assertEqual(NS.GetSetting("bar.enabled"), true)
end)

test("mats bar: visibility follows combat", function()
    local NS, _, m = T.enableAddon()
    NS.SetByPath("locked", false)
    NS.SetByPath("visibility", "inCombat")
    assertFalse(NS.MatsBar.IsShown(), "out of combat")
    m.inCombat = true
    NS.addon:OnMatsBarCombat("PLAYER_REGEN_DISABLED")
    assertTrue(NS.MatsBar.IsShown(), "in combat")
    NS.SetByPath("visibility", "never")
    assertFalse(NS.MatsBar.IsShown(), "never")
end)

test("mats bar: the combat-start edge counts before lockdown begins (events-frames-taint-§2)", function()
    -- red under: InCombatLockdown() read inside PLAYER_REGEN_DISABLED, where it is still false
    local NS, _, m = T.enableAddon()
    NS.SetByPath("locked", false)
    NS.SetByPath("visibility", "inCombat")
    m.inCombat = false
    m.__fireEvent("PLAYER_REGEN_DISABLED")
    assertTrue(NS.MatsBar.IsShown(), "inCombat: shown at the combat-start edge")
    m.__fireEvent("PLAYER_REGEN_ENABLED")
    assertFalse(NS.MatsBar.IsShown(), "inCombat: hidden once combat ends")
    NS.SetByPath("visibility", "outOfCombat")
    assertTrue(NS.MatsBar.IsShown(), "outOfCombat: shown out of combat")
    m.__fireEvent("PLAYER_REGEN_DISABLED")
    assertFalse(NS.MatsBar.IsShown(), "outOfCombat: hidden at the combat-start edge")
    m.__fireEvent("PLAYER_REGEN_ENABLED")
    assertTrue(NS.MatsBar.IsShown(), "outOfCombat: back after combat")
end)

test("mats bar: scale and opacity from the Master controls", function()
    local NS = T.enableAddon()
    NS.SetByPath("locked", false)
    local f = NS.MatsBar.Frame()
    local scale, alpha
    f.SetScale = function(_, v) scale = v end
    f.SetAlpha = function(_, v) alpha = v end
    NS.SetByPath("scale", 1.5)
    NS.SetByPath("alpha", 0.5)
    assertEqual(scale, 1.5)
    assertEqual(alpha, 0.5)
end)

test("mats bar: reset position forgets the drop point", function()
    local NS = T.enableAddon()
    NS.SetByPath("locked", false)
    NS.db.profile.bar.point = { "TOPLEFT", "TOPLEFT", 10, -10 }
    NS.MatsBar.ResetPosition()
    assertEqual(NS.db.profile.bar.point, nil)
end)

test("mats bar: SetLayout writes bar.layout and refuses a bad value", function()
    local NS = T.enableAddon()
    assertTrue(NS.MatsBar.SetLayout("grid"))
    assertEqual(NS.GetSetting("bar.layout"), "grid")
    assertFalse(NS.MatsBar.SetLayout("ring"))
    assertTrue(NS.MatsBar:SetLayout("bar"), "the plan's colon form works too")
    assertEqual(NS.GetSetting("bar.layout"), "bar")
end)

-- ── the model (the plan's M6 Step 1) ────────────────────────────────────────────────────────

test("mats bar: held-only model, stacks summed, non-mats and empty categories left out", function()
    local B = bags(HELD)
    local model = B.model()
    assertEqual(keys(model), "Herb,Cloth", "held categories only, in the default order")
    local herb = B.cat("Herb")
    assertEqual(herb.total, 45, "two stacks of one herb are summed")
    assertEqual(#herb.items, 2)
    assertEqual(B.cat("Cloth").total, 8)
    assertEqual(B.cat("Stone"), nil, "a category with nothing held is dropped")
    for _, c in ipairs(model) do
        for _, it in ipairs(c.items) do assertTrue(it.itemID ~= SWORD, "a weapon is not a mat") end
    end
end)

test("mats bar: category order from profile", function()
    local B = bags(HELD)
    local order = {}
    for i, k in ipairs(B.NS.Constants.CATEGORIES) do order[i] = k end
    table.remove(order, 5)                -- Cloth
    table.insert(order, 1, "Cloth")
    assertTrue(B.NS.SetByPath("bar.order", order), "a full permutation is accepted")
    assertEqual(keys(B.model()), "Cloth,Herb")
    assertFalse(B.NS.SetByPath("bar.order", { "Herb", "Herb" }), "a list that is not a permutation is refused")
    assertFalse(B.NS.SetByPath("bar.order", { "Herb", "Nope" }), "an unknown key is refused")
    B.NS.MatsBar.MoveCategory("Herb", -1)
    assertEqual(keys(B.model()), "Herb,Cloth", "MoveCategory moves one place up through the seam")
    assertEqual(B.NS.GetSetting("bar.order")[1], "Herb")
    assertFalse(B.NS.MatsBar.MoveCategory("Herb", -1), "the first cannot move up")
end)

test("mats bar: a stored order missing categories still lists every held one", function()
    local B = bags(HELD)
    B.NS.db.profile.bar.order = { "Cloth" }   -- an older or hand-edited list
    B.bump()
    assertEqual(keys(B.model()), "Cloth,Herb", "the missing keys follow in the default order")
end)

test("mats bar: top item is most-held, items listed most-held first", function()
    local B = bags(HELD)
    local herb = B.cat("Herb")
    assertEqual(herb.top.itemID, HERB_B)
    assertEqual(herb.top.n, 30)
    assertEqual(herb.items[1].itemID, HERB_B)
    assertEqual(herb.items[2].itemID, HERB_A)
    assertEqual(herb.items[2].n, 15)
end)

test("mats bar: hidden items excluded, and unhiding brings them back", function()
    local B = bags(HELD)
    assertTrue(B.NS.MatsBar.HideItem(HERB_B))
    assertEqual(B.NS.GetSetting("bar.hidden")[HERB_B], true, "written to bar.hidden through the seam")
    local herb = B.cat("Herb")
    assertEqual(herb.total, 15)
    assertEqual(herb.top.itemID, HERB_A)
    B.NS.MatsBar.HideItem(HERB_A)
    assertEqual(B.cat("Herb"), nil, "a category whose every item is hidden is dropped")
    B.NS.MatsBar.UnhideItem(HERB_A)
    B.NS.MatsBar.UnhideItem(HERB_B)
    assertEqual(B.cat("Herb").total, 45)
    assertFalse(B.NS.SetByPath("bar.hidden", { [HERB_A] = "yes" }), "a hidden list keyed by id to true only")
end)

test("mats bar: the model re-reads the bags after BAGS_CHANGED", function()
    local B = bags({ { CLOTH, 8 } })
    assertEqual(keys(B.model()), "Cloth")
    B.slots[#B.slots + 1] = { HERB_A, 3 }
    assertEqual(keys(B.model()), "Cloth", "cached for the bag generation")
    B.bump()
    assertEqual(keys(B.model()), "Herb,Cloth", "a new generation scans again")
end)

-- ── the layouts ─────────────────────────────────────────────────────────────────────────────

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

test("mats bar: the flyout lists the category's items under its header and hint", function()
    local B = bags(HELD)
    B.NS.MatsBar.Refresh()
    local herb = B.NS.MatsBar.Icons()[1]
    herb:__fire("OnEnter")
    local fly = B.NS.MatsBarBar.Flyout()
    assertTrue(fly ~= nil and fly:IsShown(), "hover opens the flyout")
    assertEqual(fly.header:GetText(), "Herb · 2 items · 45 total")
    assertEqual(fly.hint:GetText(), "Click: Mats tree · Shift-click: link · Alt-click: hide")
    assertEqual(#B.NS.MatsBarBar.FlyoutSlots(), 2)
    herb:__fire("OnLeave")
    B.m.__fireTimers()
    assertFalse(fly:IsShown(), "leaving closes it after the grace delay")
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

test("mats bar: a slot's tooltip opens beside the whole bar, a flyout slot's beside bar and flyout", function()
    -- red under: the chrome placement (attached above the slot, over its neighbors; standalone-
    -- windows Tooltip placement, anti-pattern #119), or a group of the slot alone
    local B = bags(HELD)
    local Tip = B.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, seen = Tip.ShowLines, nil
    Tip.ShowLines = function(el, _, _, kind, opts) seen = { el = el, kind = kind, opts = opts or {} } end
    local MB = B.NS.MatsBar
    MB.SetLayout("grid")
    local slot = MB.Slots()[1]
    slot:__fire("OnEnter")
    assertTrue(seen ~= nil and seen.el == slot, "shown for the slot")
    assertEqual(seen.kind, "body", "a bar slot is a body element")
    assertEqual(seen.opts.group, MB.Frame(), "beside the whole bar")
    slot:__fire("OnLeave")
    MB.SetLayout("bar")
    MB.Icons()[1]:__fire("OnEnter")
    seen = nil
    local fslot = B.NS.MatsBarBar.FlyoutSlots()[1]
    fslot:__fire("OnEnter")
    Tip.ShowLines = real
    assertTrue(seen ~= nil and seen.el == fslot, "shown for the flyout slot")
    assertEqual(seen.kind, "body")
    local g = seen.opts.group
    assertTrue(type(g) == "table" and g[1] == MB.Frame() and g[2] == B.NS.MatsBarBar.Flyout(),
        "beside the bar and its open flyout, the bar first")
end)

test("mats bar: the flyout grows to fit its header and a wrapped hint at the smallest icons", function()
    -- red under: the flyout sized from the slot grid alone, the header past its edge
    local B = bags(HELD)
    B.NS.SetByPath("bar.iconSize", 24)
    B.NS.SetByPath("bar.spacing", 0)
    local herb = B.NS.MatsBar.Icons()[1]
    herb:__fire("OnEnter")
    local fly = B.NS.MatsBarBar.Flyout()
    local C = B.NS.Constants.MATS_BAR
    rawset(fly.header, "GetStringWidth", function() return 200 end)
    rawset(fly.hint, "GetStringHeight", function() return 36 end)
    local w, h
    rawset(fly, "SetSize", function(_, fw, fh) w, h = fw, fh end)
    B.NS.MatsBarBar.Close()
    herb:__fire("OnEnter")
    assertTrue(w >= 200 + 2 * C.FLY_PAD, "as wide as the header: " .. tostring(w))
    local slots = 24   -- one row of 24-px slots, no spacing
    assertTrue(h >= 2 * C.FLY_PAD + C.FLY_HEADER_H + slots + 36 + 4, "tall enough for the hint: " .. tostring(h))
    assertEqual(fly.hint:GetWidth(), 200, "the hint wraps at the header's width")
end)

test("mats bar: a category label is one step wide and one line", function()
    local B = bags(HELD)
    local b = B.NS.MatsBar.Icons()[1]
    local look = B.NS.MatsBar.Look()
    assertEqual(b.label:GetWidth(), look.size + look.gap)
    assertFalse(b.label:CanWordWrap())
end)

-- ── the clicks ──────────────────────────────────────────────────────────────────────────────

test("mats bar: a slot click opens the Mats Tree in used-in mode", function()
    -- red under: the slot opening the Recipe tree (v0.1.0's one window, until v0.2.0's M4)
    local B = bags(HELD)
    B.NS.SetByPath("bar.layout", "grid")
    local slot = B.NS.MatsBar.Slots()[1]
    slot:__fire("OnClick", "LeftButton")
    assertTrue(B.NS.MatsTree.IsShown(), "the Mats tree opened")
    assertFalse(B.NS.RecipeTree.IsShown(), "not the Recipe tree")
    local root = B.NS.MatsTree.View():Root()
    assertEqual(root.itemID, HERB_B)
    assertTrue(root.usedIn == true, "in used-in mode")
end)

test("mats bar: Shift+click links the item, Alt+click hides it", function()
    local B = bags(HELD)
    B.NS.SetByPath("bar.layout", "grid")
    B.shift = true
    B.NS.MatsBar.Slots()[1]:__fire("OnClick", "LeftButton")
    B.shift = false
    assertEqual(#B.links, 1)
    assertTrue(B.links[1]:find("|Hitem:" .. HERB_B, 1, true) ~= nil, "the item's link")
    assertFalse(B.NS.MatsTree.IsShown(), "a link opens nothing")
    B.alt = true
    B.NS.MatsBar.Slots()[1]:__fire("OnClick", "LeftButton")
    B.alt = false
    assertEqual(B.NS.GetSetting("bar.hidden")[HERB_B], true)
    assertEqual(#B.NS.MatsBar.Slots(), 2, "the bar rebuilt without it")
end)

test("mats bar: a right or middle click does nothing", function()
    -- red under: any button acting as a plain left click
    local B = bags(HELD)
    B.NS.SetByPath("bar.layout", "grid")
    B.NS.MatsBar.Slots()[1]:__fire("OnClick", "RightButton")
    B.NS.MatsBar.Slots()[1]:__fire("OnClick", "MiddleButton")
    assertFalse(B.NS.MatsTree.IsShown(), "no tree opened")
    B.NS.SetByPath("bar.layout", "bar")
    B.NS.SetByPath("bar.flyout", "click")
    B.NS.MatsBar.Icons()[1]:__fire("OnClick", "RightButton")
    local fly = B.NS.MatsBarBar.Flyout()
    assertTrue(fly == nil or not fly:IsShown(), "no flyout toggled")
end)

test("mats bar: Shift+click says why it cannot link (no chat box, or the item still loading)", function()
    -- red under: a silent Shift+click
    local B = bags(HELD)
    B.NS.SetByPath("bar.layout", "grid")
    B.m.ChatEdit_InsertLink = function() return false end
    local printed = #B.m.__printed()
    B.shift = true
    B.NS.MatsBar.Slots()[1]:__fire("OnClick", "LeftButton")
    local out = B.m.__printed()
    assertEqual(#out, printed + 1, "one line printed")
    assertTrue(tostring(out[#out]):find("chat box", 1, true) ~= nil, "it says to open the chat box")
    B.names[HERB_B] = nil
    local asked = #B.requested
    B.NS.MatsBar.Slots()[1]:__fire("OnClick", "LeftButton")
    B.shift = false
    out = B.m.__printed()
    assertEqual(#out, printed + 2)
    assertTrue(tostring(out[#out]):find("still loading", 1, true) ~= nil, "it says the item is loading")
    assertEqual(#B.requested, asked + 1, "and asks for the item")
end)

test("mats bar: a click in combat still works (no secure template, nothing protected)", function()
    local B = bags(HELD)
    B.NS.SetByPath("bar.layout", "grid")
    B.m.inCombat = true
    B.NS.MatsBar.Slots()[1]:__fire("OnClick", "LeftButton")
    assertTrue(B.NS.MatsTree.IsShown())
    B.m.inCombat = false
end)

-- ── Review Focus 2: an uncached item ────────────────────────────────────────────────────────

test("mats bar: uncached item renders a placeholder, asks once and refreshes on ITEM_DATA_LOAD_RESULT", function()
    local B = bags({ { HERB_A, 4 } })
    B.names[HERB_A], B.icons[HERB_A] = nil, nil
    B.NS.SetByPath("bar.layout", "grid")
    local slot = B.NS.MatsBar.Slots()[1]
    assertEqual(slot.icon:GetTexture(), B.NS.TreeModel.PLACEHOLDER_ICON, "a placeholder icon")
    B.NS.MatsBar.Refresh()
    assertEqual(#B.requested, 1, "the item's data is asked for once")
    assertEqual(B.requested[1], HERB_A)
    B.names[HERB_A], B.icons[HERB_A] = "Bitterleaf", 777
    B.m.__fireEvent("ITEM_DATA_LOAD_RESULT", HERB_A, true)
    B.m.__fireTimers()
    assertEqual(B.NS.MatsBar.Slots()[1].icon:GetTexture(), 777, "repainted once the data arrived")
    local ok = pcall(function() B.m.__fireEvent("ITEM_DATA_LOAD_RESULT", 990999, false) end)
    assertTrue(ok, "an unrelated or failed load raises nothing")
end)

-- ── test mode ───────────────────────────────────────────────────────────────────────────────

test("mats bar: test mode sample data replaces the bags and shows the strip", function()
    local B = bags(HELD)
    B.NS.ToggleTestMode()
    local model = B.model()
    assertEqual(#model, #B.NS.TestMode.BarModel(), "the sample")
    assertEqual(model[1].key, B.NS.TestMode.BarModel()[1].key)
    assertEqual(#B.NS.MatsBar.Icons(), #model)
    local strip = B.NS.MatsBar.Frame().strip
    assertTrue(strip == nil or strip:IsShown())
    B.NS.ToggleTestMode()
    assertEqual(keys(B.model()), "Herb,Cloth", "back to the bags")
end)

test("mats bar: stand-down hides the bar and its flyout", function()
    local B = bags(HELD)
    B.NS.MatsBar.Icons()[1]:__fire("OnEnter")
    B.NS.SetByPath("enabled", false)
    assertFalse(B.NS.MatsBar.IsShown())
    local fly = B.NS.MatsBarBar.Flyout()
    assertTrue(fly == nil or not fly:IsShown(), "the flyout is down too")
end)


-- ── the settings page's own tab: the category order and the hidden mats ─────────────────────

-- Render the Mats bar page on its "Order and hidden mats" tab, recording every AceGUI widget made.
local function renderListsTab(B)
    local AceGUI = B.m.LibStub("AceGUI-3.0")
    local made, create = {}, AceGUI.Create
    AceGUI.Create = function(self, kind, ...)
        local w = create(self, kind, ...)
        made[#made + 1] = w
        return w
    end
    local H = B.NS.Helpers
    local ctx = H.__panelFor("bar")
    ctx.panel.IsShown = function() return true end
    ctx.activeTab = B.NS.L["Order and hidden mats"]
    H.RefreshPanel(ctx, true)
    AceGUI.Create = create
    local view = { made = made }
    function view.button(text, n)
        local seen = 0
        for _, w in ipairs(made) do
            if w.type == "Button" and w.text == text then
                seen = seen + 1
                if seen == (n or 1) then return w end
            end
        end
    end
    function view.has(text)
        for _, w in ipairs(made) do
            if type(w.text) == "string" and w.text:find(text, 1, true) then return true end
        end
        return false
    end
    return view
end

test("mats bar: MoveCategoryTo moves one category to a new place and writes the whole order", function()
    -- characterization of the order list's write (the up/down buttons' result, now any distance):
    -- red under: a swap instead of a move, or a write that skips the seam
    local B = bags(HELD)
    local MB = B.NS.MatsBar
    assertTrue(MB.MoveCategoryTo(5, 4), "Cloth one place up")
    local order = B.NS.GetSetting("bar.order")
    assertEqual(order[4], "Cloth")
    assertEqual(order[5], "Stone", "the one it passed moves down a place")
    assertTrue(MB.MoveCategoryTo(4, 1), "Cloth to the top in one move")
    order = B.NS.GetSetting("bar.order")
    assertEqual(table.concat({ order[1], order[2], order[3], order[4], order[5] }, ","), "Cloth,Herb,Ore,Bar,Stone")
    assertEqual(table.concat({ order[13], order[14] }, ","), "Parts,Other", "nothing else moved")
    assertFalse(MB.MoveCategoryTo(1, 1), "a drop where it started writes nothing")
    assertFalse(MB.MoveCategoryTo(0, 3), "an index outside the list writes nothing")
    assertEqual(MB.Order()[1], "Cloth")
end)

test("mats bar page: the category order is a drag list (options-ui-§18), a drop writes through the seam", function()
    -- red under: paired Move up / Move down buttons (anti-pattern #75), a drop that skips the seam,
    -- or a controller not canceled before the next render (its handles left on recycled widgets)
    local B = bags(HELD)
    local L = B.NS.L
    local W = B.NS.Widgets
    local real, made = W.ReorderList, {}
    W.ReorderList = function(opts)
        local list = real(opts)
        made[#made + 1] = { list = list, opts = opts }
        return list
    end
    local view = renderListsTab(B)
    assertEqual(view.button(L["Move up"], 1), nil, "no up/down buttons")
    assertEqual(#made, 1, "one controller for the render")
    local first = made[1]
    assertEqual(#first.list.rows, #B.NS.Constants.CATEGORIES, "one row per category")
    assertEqual(#first.list.handles, #B.NS.Constants.CATEGORIES, "each with the library's handle")
    first.opts.onMove(5, 4)
    B.m.__fireTimers()
    local order = B.NS.GetSetting("bar.order")
    assertEqual(order[4], "Cloth", "the drop moved Cloth one place up")
    assertEqual(order[5], "Stone")
    renderListsTab(B)
    W.ReorderList = real
    assertTrue(first.list.dead, "the next render canceled the old controller")
    assertEqual(#first.list.handles, 0, "and took its handles back")
end)

test("mats bar page: the Hidden mats list shows each hidden mat and Remove brings it back", function()
    local B = bags(HELD)
    B.NS.MatsBar.HideItem(HERB_B)
    local view = renderListsTab(B)
    assertTrue(view.has("Amberweed"), "the hidden mat is listed by name")
    local remove
    for _, w in ipairs(view.made) do
        if w.type == "Button" and w.callbacks.OnClick and type(w.text) == "string" and w.text:find("Remove", 1, true) then
            remove = w
        end
    end
    assertTrue(remove ~= nil, "it has a Remove button")
    remove:__fire("OnClick")
    assertEqual(B.NS.GetSetting("bar.hidden")[HERB_B], nil, "Remove unhid it through the seam")
    assertEqual(B.cat("Herb").total, 45, "and the bar lists it again")
end)
