-- tests/test_matsbar_look.lua — the mats bar's look: the slot (modules/MatsBarSlot.lua), the bar's
-- backdrop and edge, and the drag strip, out of tests/test_matsbar.lua. The fixture is
-- tests/matsbar_env.lua's. Every id is invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local E = dofile("tests/matsbar_env.lua")
local bags, HELD = E.bags, E.HELD

test("mats bar: a slot is a square icon with a black edge, the count in the HUD face at the bottom right and a label under it", function()
    -- red under: v0.1.0's bare icon (no edge), NumberFontNormal and the body text role, or a window
    -- outline (IconBorder without hud, icon.outline) in place of the HUD's black edge
    local borders, fonts = {}, {}
    local B = bags(HELD, { spy = function(NS)
        local S = NS.Skin
        local realBorder, realFont = S.IconBorder, S.HudFont
        S.IconBorder = function(frame, opts, ...)
            borders[#borders + 1] = { frame = frame, opts = opts or {} }
            return realBorder(frame, opts, ...)
        end
        S.HudFont = function(fs, opts, ...)
            fonts[fs] = opts or {}
            return realFont(fs, opts, ...)
        end
    end })
    local b = B.NS.MatsBar.Icons()[1]
    local edged
    for _, e in ipairs(borders) do if e.frame == b.icon then edged = e end end
    assertTrue(edged ~= nil, "the icon is edged through S.IconBorder")
    assertTrue(edged.opts.hud == true, "as a HUD icon (icon.border: black under Ka0s Default)")
    assertTrue(fonts[b.count] ~= nil, "the count wears the HUD face (S.HudFont)")
    assertTrue(fonts[b.label] ~= nil, "the label wears the HUD face")
    local point, rel, relPoint = b.count:GetPoint(1)
    assertEqual(point, "BOTTOMRIGHT", "the count at the bottom right")
    assertTrue(rel == b and relPoint == "BOTTOMRIGHT", "of the slot")
    point, rel, relPoint = b.label:GetPoint(1)
    assertTrue(point == "TOP" and rel == b and relPoint == "BOTTOM", "the label under the slot")
    -- the count and the label sit on an overlay over the icon's edge (ConsumableMaster's
    -- MacroBarButton), so the edge never cuts the count's outline
    local over = b.count:GetParent()
    assertTrue(over ~= b and over:GetParent() == b, "the count sits on an overlay child of the slot")
    assertTrue(b.label:GetParent() == over, "the label too")
    local others = 0
    for _, child in ipairs({ b:GetChildren() }) do
        if child ~= over then
            others = others + 1
            assertTrue(over:GetFrameLevel() > child:GetFrameLevel(), "the overlay over the icon's edge")
        end
    end
    assertTrue(others >= 1, "the edge's holder is a child of the slot")
    local tr, tg, tb = B.NS.Skin.HudTextColor()
    local cr, cg, cb = b.count:GetTextColor()
    assertEqual(table.concat({ cr, cg, cb }, ","), table.concat({ tr, tg, tb }, ","), "the count in hud.text")
    local lr, lg, lb = B.NS.Skin.HudLabelColor()
    local gr, gg, gb = b.label:GetTextColor()
    assertEqual(table.concat({ gr, gg, gb }, ","), table.concat({ lr, lg, lb }, ","), "the label in hud.label")
    local w, h
    rawset(b, "SetSize", function(_, fw, fh) w, h = fw, fh end)
    B.NS.MatsBar.Refresh()
    rawset(b, "SetSize", nil)
    assertTrue(w ~= nil and w == h, "square: " .. tostring(w) .. " x " .. tostring(h))
end)

test("mats bar: the bar's backdrop paints bar.bg and bar.border", function()
    -- red under: v0.1.0's window panel (S.Panel) on the HUD bar
    local B = bags(HELD)
    local f = B.NS.MatsBar.Frame()
    local function same(a, b, what)
        assertEqual(table.concat(a, ","), table.concat(b, ","), what)
    end
    local r, g, b, a = B.NS.Skin.Color("bar.bg")
    assertTrue(r ~= nil, "bar.bg resolves")
    local br, bg, bb, ba = f:GetBackdropColor()
    same({ br, bg, bb, ba }, { r, g, b, a or 1 }, "the backdrop in bar.bg")
    r, g, b, a = B.NS.Skin.Color("bar.border")
    br, bg, bb, ba = f:GetBackdropBorderColor()
    same({ br, bg, bb, ba }, { r, g, b, a or 1 }, "the edge in bar.border")
    B.NS.MatsBar.Icons()[1]:__fire("OnEnter")
    local fly = B.NS.MatsBarBar.Flyout()
    br, bg, bb, ba = fly:GetBackdropBorderColor()
    same({ br, bg, bb, ba }, { r, g, b, a or 1 }, "the flyout wears the bar's edge too")
end)

test("mats bar: the grid layout draws the same slot", function()
    -- red under: a grid slot built apart from the bar's (no edge, the old fonts)
    local edged = {}
    local B = bags(HELD, { spy = function(NS)
        local real = NS.Skin.IconBorder
        NS.Skin.IconBorder = function(frame, opts, ...)
            if (opts or {}).hud == true then edged[frame] = true end
            return real(frame, opts, ...)
        end
    end })
    B.NS.SetByPath("bar.layout", "grid")
    local slots = B.NS.MatsBar.Slots()
    assertEqual(#slots, 3)
    for i, s in ipairs(slots) do
        assertTrue(edged[s.icon] == true, "grid slot " .. i .. " has the HUD edge")
        assertTrue(s.count ~= nil and s.label ~= nil, "and the count and the label")
        local point = s.count:GetPoint(1)
        assertEqual(point, "BOTTOMRIGHT")
    end
end)

test("mats bar: the drag strip reads TradeCraft - Mats bar while unlocked", function()
    -- red under: v0.1.0's bare "Mats bar" strip, or "Ka0s TradeCraft" over it (owner ruling 1)
    local B = bags(HELD)
    B.NS.SetByPath("locked", false)
    local h = B.NS.MatsBar.Frame().handle
    assertTrue(h ~= nil and h:IsShown(), "the strip shows while unlocked")
    assertEqual(h.label:GetText(), "TradeCraft - Mats bar")
    assertTrue(h.label:GetText():find("Ka0s", 1, true) == nil, "no Ka0s on a HUD strip")
    B.NS.SetByPath("locked", true)
    assertFalse(h:IsShown(), "and goes with the lock")
end)

test("mats bar: the backdrop's edge follows the skin's bar border, one flat pixel under None", function()
    -- red under: a fixed WHITE8X8 1 px edge whatever bar.borderStyle and bar.borderSize state
    local B = bags(HELD)
    local NS = B.NS
    local f = NS.MatsBar.Frame()
    NS.SetByPath("skin.skin", "ka0s")
    local bd = f:GetBackdrop()
    assertEqual(bd.edgeFile, "Interface\\Buttons\\WHITE8X8", "Ka0s Default's None: the flat edge")
    assertEqual(bd.edgeSize, 1)
    -- LibSharedMedia as the client has it: the border names it registers (the suite loads none)
    local LSM = B.m.LibStub("LibSharedMedia-3.0", true) or B.m.LibStub:NewLibrary("LibSharedMedia-3.0", 1)
    local TOOLTIP_EDGE = "Interface\\Tooltips\\UI-Tooltip-Border"
    rawset(LSM, "Fetch", function(_, kind, key) return kind == "border" and key == "Blizzard Tooltip" and TOOLTIP_EDGE or nil end)
    NS.SetByPath("skin.skin", "wow")
    bd = f:GetBackdrop()
    assertEqual(bd.edgeFile, TOOLTIP_EDGE, "WoW Default's style through LibSharedMedia")
    assertEqual(bd.edgeSize, 2, "at the skin's size")
    NS.MatsBar.Icons()[1]:__fire("OnEnter")
    assertEqual(NS.MatsBarBar.Flyout():GetBackdrop().edgeFile, bd.edgeFile, "the flyout wears it too")
    NS.SetByPath("skin.skin", NS.DEFAULT_SKIN)
end)
