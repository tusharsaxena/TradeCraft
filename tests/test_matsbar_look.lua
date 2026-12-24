-- tests/test_matsbar_look.lua — the mats bar's look: the slot (modules/MatsBarSlot.lua), the bar's
-- backdrop and edge, and the drag strip, out of tests/test_matsbar.lua. The fixture is
-- tests/matsbar_env.lua's. Every id is invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local E = dofile("tests/matsbar_env.lua")
local bags, HELD = E.bags, E.HELD
local HERB_B = E.HERB_B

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

-- ── the window redo's R5: the Look tab ──────────────────────────────────────────────────────

-- A color's components as one string, alpha 1 when the source gives none.
local function rgba(r, g, b, a)
    if r == nil then return "nil" end
    return table.concat({ r, g, b, a or 1 }, ",")
end

test("mats bar: backdrop and border on or off, their colors follow the skin through a companion, a custom color survives a skin switch, the companion returns to skin", function()
    -- red under: v0.2.0's fixed bar.bg and bar.border, a "@skin" sentinel in the color value (no
    -- <key>FromSkin companion, skinning-§6), a custom color lost to the next skin's tokens, or a way
    -- back to the skin that also wipes Never show and the order (the page's Defaults alone)
    local B = bags(HELD)
    local NS = B.NS
    local f = NS.MatsBar.Frame()
    local function skin(token) return rgba(NS.Skin.Color(token)) end
    local function bg() return rgba(f:GetBackdropColor()) end
    local function edge() return rgba(f:GetBackdropBorderColor()) end
    assertEqual(NS.GetSetting("bar.backdropColorFromSkin"), true, "the backdrop's color follows the skin")
    assertEqual(NS.GetSetting("bar.borderColorFromSkin"), true, "so does the border's")
    assertEqual(rgba(unpack(NS.GetSetting("bar.backdropColor"))), "0,0,0,0.5", "a plain stored color behind it")
    assertEqual(rgba(unpack(NS.GetSetting("bar.borderColor"))), "0,0,0,1")
    assertEqual(bg(), skin("bar.bg"), "the backdrop in bar.bg")
    assertEqual(edge(), skin("bar.border"), "the edge in bar.border")
    assertTrue(NS.SetByPath("bar.backdropColor", { 1, 0, 0, 0.8 }), "a custom backdrop color")
    assertTrue(NS.SetByPath("bar.borderColor", { 0, 1, 0, 1 }), "a custom border color")
    assertEqual(bg(), skin("bar.bg"), "the swatch is not read while the companion is on")
    NS.MatsBar.HideItem(E.HERB_A)
    NS.MatsBar.MoveCategoryTo(5, 4)
    NS.SetByPath("bar.backdropColorFromSkin", false)
    NS.SetByPath("bar.borderColorFromSkin", false)
    assertEqual(bg(), "1,0,0,0.8")
    assertEqual(edge(), "0,1,0,1")
    NS.SetByPath("skin.skin", "wow")
    assertEqual(bg(), "1,0,0,0.8", "the custom backdrop color survives a skin switch")
    assertEqual(edge(), "0,1,0,1", "the custom border color too")
    NS.MatsBar.Icons()[1]:__fire("OnEnter")
    local fly = NS.MatsBarBar.Flyout()
    assertEqual(rgba(fly:GetBackdropColor()), "1,0,0,0.8", "the flyout wears the bar's backdrop")
    NS.MatsBarBar.Close()
    NS.SetByPath("bar.backdropColorFromSkin", true)
    assertEqual(bg(), skin("bar.bg"), "the row's own companion puts it back on the new skin")
    assertEqual(NS.GetSetting("bar.hidden")[E.HERB_A], true, "Never show is untouched")
    assertEqual(NS.GetSetting("bar.order")[4], "Cloth", "and so is the order")
    NS.Helpers.RestoreDefaults("bar")
    assertEqual(NS.GetSetting("bar.borderColorFromSkin"), true, "the page's reset puts the border back on the skin")
    assertEqual(edge(), skin("bar.border"), "drawn in the new skin's bar.border")
    assertFalse(NS.SetByPath("bar.backdropColor", "red"), "a color, nothing else")
    assertFalse(NS.SetByPath("bar.backdropColor", "@skin"), "no sentinel in the color value")
    NS.SetByPath("skin.skin", "ka0s")
    NS.SetByPath("bar.backdrop", false)
    local bd = f:GetBackdrop()
    assertTrue(bd ~= nil and bd.bgFile == nil, "backdrop off: no fill")
    assertTrue(bd.edgeFile ~= nil, "the edge stays")
    NS.SetByPath("bar.borderSize", 3)
    assertEqual(f:GetBackdrop().edgeSize, 3, "a set thickness")
    NS.SetByPath("bar.border", false)
    assertEqual(f:GetBackdrop(), nil, "neither, under a skin with no border style: no backdrop at all")
    NS.SetByPath("skin.skin", NS.DEFAULT_SKIN)
end)

test("mats bar: Use class color draws the backdrop and border in the player's class, ahead of the skin, the stored alpha kept (LibKa0s#135 S-2)", function()
    -- red under: no class companion beside the swatches (options-ui-§17), the skin's color ahead of a
    -- resolved class, a class color that drops the swatch's opacity, or an unresolved class that skips
    -- the skin for the swatch (the precedence bullet, v2.119.0)
    local B = bags(HELD)
    local NS, m = B.NS, B.m
    m.RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 } }
    local f = NS.MatsBar.Frame()
    local function skin(token) return rgba(NS.Skin.Color(token)) end
    local function bg() return rgba(f:GetBackdropColor()) end
    local function edge() return rgba(f:GetBackdropBorderColor()) end
    for _, path in ipairs({ "bar.backdropColorClassColor", "bar.borderColorClassColor" }) do
        local row = NS.FindSchemaRow(path)
        assertTrue(row ~= nil and row.type == "bool" and row.default == false, path .. ": a bool row, off by default")
        assertEqual(row.classColorSource, "player", path .. ": the bar is no unit's, so the player's class")
        assertEqual(NS.GetSetting(path), false, path .. " reads its default")
    end
    assertEqual(NS.FindSchemaRow("bar.backdropColor").classColorSource, "player", "the swatch declares it too")
    assertEqual(bg(), skin("bar.bg"), "off: the skin's color, as before")
    NS.SetByPath("bar.backdropColor", { 1, 0, 0, 0.8 })
    NS.SetByPath("bar.borderColor", { 0, 1, 0, 0.6 })
    assertTrue(NS.SetByPath("bar.backdropColorClassColor", true), "the backdrop's class companion")
    assertTrue(NS.SetByPath("bar.borderColorClassColor", true), "the border's")
    assertEqual(bg(), "0.25,0.78,0.92,0.8", "the class color comes ahead of the skin, with the swatch's opacity")
    assertEqual(edge(), "0.25,0.78,0.92,0.6", "so does the border's")
    NS.SetByPath("bar.backdropColorFromSkin", false)
    assertEqual(bg(), "0.25,0.78,0.92,0.8", "and ahead of the swatch")
    NS.SetByPath("bar.backdropColorClassColor", false)
    assertEqual(bg(), "1,0,0,0.8", "off again: the swatch")
    assertTrue(not NS.FindSchemaRow("bar.borderColor").disabledIf(NS.FindSchemaRow("bar.borderColor")),
        "the swatch stays live while Use class color is on (anti-pattern #74)")
end)

test("mats bar: Use class color with a class that does not resolve falls through to the skin, then the swatch", function()
    -- red under: an unresolved class drawing white or the swatch while Use the skin's color is on
    local B = bags(HELD)
    local NS, m = B.NS, B.m
    m.RAID_CLASS_COLORS = {}
    local f = NS.MatsBar.Frame()
    NS.SetByPath("bar.borderColor", { 0, 1, 0, 0.6 })
    NS.SetByPath("bar.borderColorClassColor", true)
    assertEqual(rgba(f:GetBackdropBorderColor()), rgba(NS.Skin.Color("bar.border")), "the skin's color")
    NS.SetByPath("bar.borderColorFromSkin", false)
    assertEqual(rgba(f:GetBackdropBorderColor()), "0,1,0,0.6", "then the stored swatch")
end)

test("mats bar: a skin's real border style wins over Bar border, read through S.BarBorder", function()
    -- red under: the stored toggle checked ahead of S.BarBorder (skinning-§6), so a real style is
    -- lost while Bar border is off
    local B = bags(HELD)
    local NS = B.NS
    local f = NS.MatsBar.Frame()
    local LSM = B.m.LibStub("LibSharedMedia-3.0", true) or B.m.LibStub:NewLibrary("LibSharedMedia-3.0", 1)
    local TOOLTIP_EDGE = "Interface\\Tooltips\\UI-Tooltip-Border"
    rawset(LSM, "Fetch", function(_, kind, key) return kind == "border" and key == "Blizzard Tooltip" and TOOLTIP_EDGE or nil end)
    NS.SetByPath("skin.skin", "wow")
    NS.SetByPath("bar.border", false)
    local bd = f:GetBackdrop()
    assertTrue(bd ~= nil and bd.edgeFile == TOOLTIP_EDGE, "WoW Default's style still draws")
    local row = NS.FindSchemaRow("bar.border")
    assertTrue(row.disabledIf(row) == true, "Bar border is dimmed while the skin's style wins")
    assertEqual(row.skinValue(row), true, "and reads ticked")
    NS.SetByPath("bar.borderSize", 2)
    assertEqual(f:GetBackdrop().edgeFile, nil, "a set thickness is the player's: off is off")
    assertTrue(row.disabledIf(row) == false, "and the toggle is live again")
    NS.SetByPath("skin.skin", NS.DEFAULT_SKIN)
end)

test("mats bar: the category accents keep their hue under every skin (skinning-§9 meaning colors)", function()
    -- red under: accents that follow sem.neutral and sem.unknown, two near-identical grays elsewhere
    local B = bags(HELD)
    local NS = B.NS
    for _, token in ipairs({ "tc.catHerb", "tc.catMetal", "tc.catHide", "tc.catFood", "tc.catMagic", "tc.catOther" }) do
        assertEqual(NS.SKIN_TOKENS[token].follow, nil, token .. " follows no library token")
    end
    NS.SetByPath("skin.skin", "wow")
    assertTrue(rgba(NS.Skin.Color("tc.catMetal")) ~= rgba(NS.Skin.Color("tc.catOther")), "metal and other stay apart")
    NS.SetByPath("skin.skin", NS.DEFAULT_SKIN)
end)

test("mats bar: an item's quality falls back to GetItemInfo's third answer", function()
    -- red under: GetItemQualityByID alone, unverified on WoW Forever (no quality edge, no quality sort)
    local B = bags(HELD)
    B.m.C_Item.GetItemQualityByID = nil
    B.m.C_Item.GetItemInfo = function(id) if id == HERB_B then return "Amberweed", "link", 3 end end
    assertEqual(B.NS.Compat.ItemQuality(HERB_B), 3, "the item info's quality")
    assertEqual(B.NS.Compat.ItemQuality(E.HERB_A), nil, "nil while uncached")
end)

test("mats bar: a repaint re-styles a slot only when its look changed; a skin switch re-styles every slot", function()
    -- red under: two S.HudFont calls and a SetBackdrop per slot on every bag update
    local calls = 0
    local B = bags(HELD, { spy = function(NS)
        local real = NS.Skin.HudFont
        NS.Skin.HudFont = function(...)
            calls = calls + 1
            return real(...)
        end
    end })
    local NS = B.NS
    local f = NS.MatsBar.Frame()
    local sets = 0
    local realSet = f.SetBackdrop
    rawset(f, "SetBackdrop", function(...) sets = sets + 1 return realSet(...) end)
    calls = 0
    NS.MatsBar.Refresh()
    assertEqual(calls, 0, "a plain repaint sets no font")
    assertEqual(sets, 0, "nor the bar's backdrop")
    NS.SkinRepaint()
    assertTrue(calls > 0, "a skin switch re-styles the slots")
    calls = 0
    NS.SetByPath("bar.labelSize", 14)
    assertTrue(calls > 0, "a new label size re-styles them")
    rawset(f, "SetBackdrop", nil)
end)

test("mats bar: slot border by quality, category or skin; icon zoom trims the texcoords; count and label positions and size", function()
    -- red under: the one black HUD edge whatever bar.slotBorder says, the library's 0.08 crop (ICON_CROP)
    -- (which only tightens), a count fixed at the bottom right, a label fixed under the slot at
    -- C.MATS_BAR.LABEL_SIZE, or a category edge that keeps the old skin's color after a switch
    local fonts = {}
    local B = bags(HELD, { spy = function(NS)
        local real = NS.Skin.HudFont
        NS.Skin.HudFont = function(fs, opts, ...)
            fonts[fs] = opts or {}
            return real(fs, opts, ...)
        end
    end })
    local NS, SL, L = B.NS, B.NS.MatsBarSlot, B.NS.L
    B.m.C_Item.GetItemQualityByID = function(id) return id == HERB_B and 3 or 1 end
    B.m.C_Item.GetItemQualityColor = function(q)
        if q == 3 then return 0, 0.5, 1 end
        return 1, 1, 1
    end
    local function herb() return NS.MatsBar.Icons()[1] end
    assertEqual(NS.GetSetting("bar.slotBorder"), "skin", "the HUD's black edge by default")
    assertEqual(SL.EdgeColor(herb()), nil, "skin: the library's edge alone")
    NS.SetByPath("bar.slotBorder", "quality")
    assertEqual(rgba(SL.EdgeColor(herb())), "0,0.5,1,1", "quality: the top item's quality color")
    NS.SetByPath("bar.slotBorder", "category")
    local token = SL.AccentToken("Herb")
    assertEqual(rgba(SL.EdgeColor(herb())), rgba(NS.Skin.Color(token)), "category: the category's accent")
    NS.SetByPath("skin.skin", "wow")
    assertEqual(rgba(SL.EdgeColor(herb())), rgba(NS.Skin.Color(token)), "a skin switch repaints the category edge")
    NS.SetByPath("skin.skin", NS.DEFAULT_SKIN)
    NS.SetByPath("bar.iconZoom", 10)
    local l, t = herb().icon:GetTexCoord()
    assertEqual(l .. "," .. t, "0.1,0.1", "zoom 10%: a tenth off each side")
    NS.db.profile.bar.iconZoom = 0   -- a value saved before the slider's 8% floor (R11)
    NS.MatsBar.Refresh()
    l, t = herb().icon:GetTexCoord()
    assertEqual(l .. "," .. t, "0.08,0.08", "zoom 0: floored at the library's crop at draw time (R11)")
    assertEqual(NS.db.profile.bar.iconZoom, 0, "the stored value is left alone")
    NS.SetByPath("bar.iconZoom", NS.Constants.MATS_BAR.ZOOM)
    NS.SetByPath("bar.countPoint", "TOPLEFT")
    local point, rel, relPoint = herb().count:GetPoint(1)
    assertTrue(point == "TOPLEFT" and rel == herb() and relPoint == "TOPLEFT", "the count at the top left")
    NS.SetByPath("bar.labelPoint", "above")
    point, rel, relPoint = herb().label:GetPoint(1)
    assertTrue(point == "BOTTOM" and rel == herb() and relPoint == "TOP", "the label above the slot")
    NS.SetByPath("bar.labelSize", 14)
    assertEqual(fonts[herb().label].size, NS.Skin.HudFontSize(14, true), "the label at the set size")
    assertEqual(SL.CategoryLabel("Elemental"), L["Elemental"], "the category name by default")
    NS.SetByPath("bar.labelText", "short")
    assertEqual(SL.CategoryLabel("Elemental"), L["Elem."], "the short name")
    assertEqual(SL.CategoryLabel("Herb"), L["Herb"], "a short name is the name")
    NS.SetByPath("bar.accents", true)
    assertEqual(rgba(herb().label:GetTextColor()), rgba(NS.Skin.Color(token)), "accents: the label in its category's color")
    NS.SetByPath("bar.accents", false)
    local lr, lg, lb = NS.Skin.HudLabelColor()
    assertEqual(rgba(herb().label:GetTextColor()), rgba(lr, lg, lb), "accents off: hud.label")
end)

test("mats bar: show always, out of combat only or on hover; fade alpha when not hovered; combat alpha", function()
    -- red under: an always-opaque bar, a fade that ignores the pointer, a hover-only bar that hides
    -- (so nothing can be pointed at), or out of combat only read after PLAYER_REGEN_DISABLED
    local B = bags(HELD)
    local NS, m = B.NS, B.m
    local MB = NS.MatsBar
    local f = MB.Frame()
    local over = false
    rawset(f, "IsMouseOver", function() return over end)
    local function point(on)
        over = on
        f:__fire(on and "OnEnter" or "OnLeave")
    end
    assertEqual(f:GetAlpha(), 1, "always, no fade: opaque")
    NS.SetByPath("bar.fadeAlpha", 0.4)
    assertEqual(f:GetAlpha(), 0.4, "not hovered: the fade alpha")
    point(true)
    assertEqual(f:GetAlpha(), 1, "hovered: full")
    point(false)
    assertEqual(f:GetAlpha(), 0.4, "left: faded again")
    over = true
    MB.Icons()[1]:__fire("OnEnter")
    assertEqual(f:GetAlpha(), 1, "a slot under the pointer counts as the bar")
    NS.MatsBarBar.Close()
    point(false)
    NS.SetByPath("alpha", 0.5)
    assertEqual(f:GetAlpha(), 0.2, "the fade times the Master controls' opacity")
    NS.SetByPath("alpha", 1)
    NS.SetByPath("bar.fadeAlpha", 1)
    NS.SetByPath("bar.show", "hover")
    assertEqual(f:GetAlpha(), 0, "on hover: unseen until pointed at")
    assertTrue(MB.IsShown(), "but on screen, to be pointed at")
    point(true)
    assertEqual(f:GetAlpha(), 1)
    point(false)
    NS.SetByPath("locked", false)
    assertEqual(f:GetAlpha(), 1, "unlocked it stays seen, to be placed")
    NS.SetByPath("locked", true)
    NS.SetByPath("bar.show", "always")
    NS.SetByPath("bar.combatAlpha", 0.3)
    m.inCombat = true
    m.__fireEvent("PLAYER_REGEN_DISABLED")
    assertEqual(f:GetAlpha(), 0.3, "in combat: the combat alpha")
    m.inCombat = false
    m.__fireEvent("PLAYER_REGEN_ENABLED")
    assertEqual(f:GetAlpha(), 1, "after combat: opaque again")
    NS.SetByPath("bar.show", "nocombat")
    assertTrue(MB.IsShown(), "out of combat only: shown out of combat")
    m.__fireEvent("PLAYER_REGEN_DISABLED")
    assertFalse(MB.IsShown(), "hidden at the combat-start edge")
    m.__fireEvent("PLAYER_REGEN_ENABLED")
    assertTrue(MB.IsShown(), "back after combat")
    for _, e in ipairs(B.made) do
        assertTrue(not tostring(e.template or ""):find("Secure", 1, true), "no secure template: " .. tostring(e.template))
    end
end)

test("mats bar: an open flyout holds the bar's fade until it closes", function()
    -- red under: a fade that reads only the pointer's geometry, so the bar and its open flyout drop
    -- out on the gap between button and flyout and through the whole close delay
    local B = bags(HELD)
    local NS = B.NS
    local MB = NS.MatsBar
    local f = MB.Frame()
    rawset(f, "IsMouseOver", function() return false end)
    for _, mode in ipairs({ "fade", "hover" }) do
        if mode == "fade" then NS.SetByPath("bar.fadeAlpha", 0.4) else NS.SetByPath("bar.show", "hover") end
        local herb = MB.Icons()[1]
        herb:__fire("OnEnter")
        assertTrue(NS.MatsBarBar.OpenKey() ~= nil, mode .. ": the flyout is open")
        herb:__fire("OnLeave")
        assertTrue(NS.MatsBarBar.OpenKey() ~= nil, mode .. ": still open through the close delay")
        assertEqual(f:GetAlpha(), 1, mode .. ": the bar stays seen while its flyout is open")
        NS.MatsBarBar.Close()
        assertTrue(f:GetAlpha() < 1, mode .. ": and fades once it closes")
    end
end)

-- ── the account total and the away look (MA-04, docs/superpowers/specs/2026-12-24-matsbar-account-design.md) ──

-- A bar over E.HELD (Herb: Bitterleaf 15, Amberweed 30; Cloth 8) with Loot History holding `byItem`,
-- settled so the account mode is on.
local function account(byItem)
    local B = bags(HELD)
    E.lootHistory(B, byItem)
    B.holdingsChanged()
    B.NS.MatsBar.Refresh()
    return B
end

test("mats bar: the account total sits in the corner mirrored from the count, gold, hidden with counts off or no total (Review Focus 5)", function()
    -- red under: no second number, a total at a fixed corner (over a TOPLEFT count), or a total drawn
    -- with Show counts off or without a data source
    local B = account({ [E.HERB_A] = { Alt = { bank = 20 } } })
    local NS = B.NS
    NS.SetByPath("bar.layout", "grid")
    local s = B.slotFor(E.HERB_A)
    assertEqual(s.count:GetText(), "15", "the bags count, as before")
    assertEqual(s.total:GetText(), "35", "the account total: bags 15 + the alt's bank 20")
    assertTrue(s.total:GetParent() == s.count:GetParent(), "on the count's overlay, over the edge")
    assertEqual(rgba(s.total:GetTextColor()), rgba(NS.Skin.Color(NS.Constants.MATS_BAR.TOTAL_COLOR)), "in the total's gold token")
    local mirror = { BOTTOMRIGHT = "TOPRIGHT", BOTTOMLEFT = "TOPLEFT", TOPRIGHT = "BOTTOMRIGHT", TOPLEFT = "BOTTOMLEFT" }
    for count, total in pairs(mirror) do
        NS.SetByPath("bar.countPoint", count)
        s = B.slotFor(E.HERB_A)
        local cp = s.count:GetPoint(1)
        local tp, rel, relPoint = s.total:GetPoint(1)
        assertEqual(cp, count, "the count at " .. count)
        assertTrue(tp == total and rel == s and relPoint == total, count .. ": the total at " .. total .. ", not " .. tostring(tp))
    end
    NS.SetByPath("bar.countPoint", "CENTER")
    s = B.slotFor(E.HERB_A)
    assertEqual((s.total:GetPoint(1)), "TOP", "a centered count: the total along the top edge")
    -- TOP is the total's place, never a count point: a stray one falls back to BOTTOMRIGHT, as before
    local look = {}
    for k, v in pairs(NS.MatsBar.Look()) do look[k] = v end
    look.countPoint = "TOP"
    NS.MatsBarSlot.Paint(s, E.HERB_A, 15, look, NS.MatsBarSlot.Info(s), 35)
    assertEqual((s.count:GetPoint(1)), "BOTTOMRIGHT", "a stray TOP count point falls back")
    assertEqual((s.total:GetPoint(1)), "TOPRIGHT", "and the total mirrors it")
    NS.SetByPath("bar.countPoint", "BOTTOMRIGHT")
    NS.SetByPath("bar.counts", false)
    s = B.slotFor(E.HERB_A)
    assertEqual(s.count:GetText(), "")
    assertEqual(s.total:GetText(), "", "Show counts off hides the total too")
    NS.SetByPath("bar.counts", true)
    NS.SetByPath("bar.account", false)
    s = B.slotFor(E.HERB_A)
    assertEqual(s.count:GetText(), "15")
    assertEqual(s.total:GetText(), "", "Count the whole account off: one number, as before (Review Focus 1)")
end)

test("mats bar: a mat held only elsewhere is dimmed, not desaturated, its 0 gray; one held nowhere is desaturated with no total", function()
    -- red under: an away mat desaturated as if none were held, drawn at full brightness, or its 0 in
    -- the count's color; a grayed mat given a total
    local B = account({ [E.HERB_A] = { Alt = { bank = 20 } }, [E.HERBS[1]] = { Alt = { mail = 4 } } })
    local NS, BAR = B.NS, B.NS.Constants.MATS_BAR
    NS.SetByPath("bar.layout", "grid")
    assertTrue(NS.MatsBarItems.SetAlways(E.STONE, true))
    local away, held, none = B.slotFor(E.HERBS[1]), B.slotFor(E.HERB_A), B.slotFor(E.STONE)
    assertEqual(away.count:GetText(), "0")
    assertEqual(away.total:GetText(), "4")
    assertFalse(away.icon:IsDesaturated(), "away: not desaturated (that means none held)")
    local shade = BAR.AWAY_SHADE
    assertEqual(rgba(away.icon:GetVertexColor()), rgba(shade, shade, shade), "away: the icon darkened")
    local gray = rgba(NS.Skin.Color(BAR.AWAY_TEXT))
    assertEqual(rgba(away.count:GetTextColor()), gray, "away: its 0 gray")
    assertFalse(held.icon:IsDesaturated())
    assertEqual(rgba(held.icon:GetVertexColor()), rgba(1, 1, 1), "a mat in the bags at full brightness")
    local tr, tg, tb = NS.Skin.HudTextColor()
    assertEqual(rgba(held.count:GetTextColor()), rgba(tr, tg, tb), "its count in hud.text")
    assertTrue(none.icon:IsDesaturated(), "an Always show mat held nowhere: desaturated, as before")
    assertEqual(none.total:GetText(), "", "with no total")
    NS.SkinRepaint()
    away = B.slotFor(E.HERBS[1])
    assertEqual(rgba(away.count:GetTextColor()), gray, "a skin switch keeps the away 0 gray")
    assertEqual(rgba(away.total:GetTextColor()), rgba(NS.Skin.Color(BAR.TOTAL_COLOR)), "and the total gold")
    assertEqual(rgba(B.slotFor(E.HERB_A).count:GetTextColor()), rgba(NS.Skin.HudTextColor()), "and a held count in hud.text")
end)
