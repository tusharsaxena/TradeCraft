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

test("mats bar: a skin's real border style wins over Show bar border, read through S.BarBorder", function()
    -- red under: the stored toggle checked ahead of S.BarBorder (skinning-§6), so a real style is
    -- lost while Show bar border is off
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
    assertTrue(row.disabledIf(row) == true, "Show bar border is dimmed while the skin's style wins")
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

test("mats bar: the account total sits in the corner mirrored from the count, in the count's color, hidden with counts off or no total (Review Focus 5)", function()
    -- red under: no second number, a total at a fixed corner (over a TOPLEFT count), or a total drawn
    -- with Show counts off or without a data source
    local B = account({ [E.HERB_A] = { Alt = { bank = 20 } } })
    local NS = B.NS
    NS.SetByPath("bar.layout", "grid")
    local s = B.slotFor(E.HERB_A)
    assertEqual(s.count:GetText(), "15", "the bags count, as before")
    assertEqual(s.total:GetText(), "/35", "the account total: bags 15 + the alt's bank 20")
    assertTrue(s.total:GetParent() == s.count:GetParent(), "on the count's overlay, over the edge")
    assertEqual(rgba(s.total:GetTextColor()), rgba(s.count:GetTextColor()), "in the count's color (ML-01: no gold)")
    NS.SetByPath("bar.totalPoint", "auto")   -- MS-01: the stack is the default; this checks Opposite the count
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
    assertEqual(away.total:GetText(), "/4")
    assertFalse(away.icon:IsDesaturated(), "away: not desaturated (that means none held)")
    local shade = BAR.AWAY_SHADE
    assertEqual(rgba(away.icon:GetVertexColor()), rgba(shade, shade, shade), "away: the icon darkened")
    local gray = rgba(NS.Skin.Color(BAR.AWAY_TEXT))
    local tr, tg, tb = NS.Skin.HudTextColor()
    assertEqual(rgba(away.count:GetTextColor()), rgba(tr, tg, tb), "away: its 0 in the count's color by default (MS-01)")
    NS.SetByPath("bar.awayGray", true)
    away = B.slotFor(E.HERBS[1])
    assertEqual(rgba(away.count:GetTextColor()), gray, "Gray a 0 held only elsewhere: its 0 gray")
    assertEqual(rgba(away.icon:GetVertexColor()), rgba(shade, shade, shade), "the icon's shade either way")
    assertFalse(held.icon:IsDesaturated())
    assertEqual(rgba(held.icon:GetVertexColor()), rgba(1, 1, 1), "a mat in the bags at full brightness")
    assertEqual(rgba(held.count:GetTextColor()), rgba(tr, tg, tb), "its count in hud.text")
    assertTrue(none.icon:IsDesaturated(), "an Always show mat held nowhere: desaturated, as before")
    assertEqual(none.total:GetText(), "", "with no total")
    NS.SkinRepaint()
    away = B.slotFor(E.HERBS[1])
    assertEqual(rgba(away.count:GetTextColor()), gray, "a skin switch keeps the away 0 gray")
    assertEqual(rgba(away.total:GetTextColor()), rgba(NS.Skin.HudTextColor()), "and the total in hud.text")
    assertEqual(rgba(B.slotFor(E.HERB_A).count:GetTextColor()), rgba(NS.Skin.HudTextColor()), "and a held count in hud.text")
end)

-- ── the counters' Font blocks and places (ML-01, docs/superpowers/specs/2026-12-24-matsbar-look-design.md) ──

-- A bar like account()'s, with S.HudFont spied: `fonts[fs]` is the opts it last set on `fs`, and
-- `fonts.n` counts every call.
local function spied(byItem)
    local fonts = { n = 0 }
    local B = bags(HELD, { spy = function(NS)
        local real = NS.Skin.HudFont
        NS.Skin.HudFont = function(fs, opts, ...)
            fonts[fs] = opts or {}
            fonts.n = fonts.n + 1
            return real(fs, opts, ...)
        end
    end })
    E.lootHistory(B, byItem or { [E.HERB_A] = { Alt = { bank = 20 } } })
    B.holdingsChanged()
    B.NS.MatsBar.Refresh()
    B.NS.SetByPath("bar.layout", "grid")
    return B, fonts
end

test("mats bar: the counters start on the skin, the count at 12 and the total at 10, both in hud.text (ML-01, Review Focus 1)", function()
    -- red under: the total still drawn in the retired gold token, a counter Font block whose color
    -- does not follow the skin, or defaults off today's sizes
    local B, fonts = spied()
    local NS = B.NS
    for _, who in ipairs({ "count", "total" }) do
        for _, leaf in ipairs({ "FontFromSkin", "FontColorFromSkin", "FontShadowFromSkin" }) do
            assertEqual(NS.GetSetting("bar." .. who .. leaf), true, "bar." .. who .. leaf .. " is on")
        end
        assertEqual(NS.GetSetting("bar." .. who .. "UseClassColorFont"), false, who .. ": no class color")
        assertEqual(NS.GetSetting("bar." .. who .. "FontFlags"), "@skin", who .. ": flags from the skin")
    end
    assertEqual(NS.GetSetting("bar.countFontSize"), 12, "the count at today's 12")
    assertEqual(NS.GetSetting("bar.totalFontSize"), 10, "the total at today's 10")
    assertEqual(NS.GetSetting("bar.totalPoint"), "stack", "the total stacks under the count (MS-01)")
    assertEqual(NS.GetSetting("bar.awayGray"), false, "and a 0 held only elsewhere is not grayed (MS-01)")
    assertEqual(NS.SKIN_TOKENS["tc.matsTotal"], nil, "the gold token is retired")
    local s = B.slotFor(E.HERB_A)
    local hud = rgba(NS.Skin.HudTextColor())
    assertEqual(rgba(s.count:GetTextColor()), hud, "the count in hud.text")
    assertEqual(rgba(s.total:GetTextColor()), hud, "the total in hud.text too: the count's color")
    assertEqual(fonts[s.count].size, NS.Skin.HudFontSize(12, true), "the count at 12, scaled by the skin")
    assertEqual(fonts[s.total].size, NS.Skin.HudFontSize(10, true), "the total at 10, scaled by the skin")
    assertEqual(fonts[s.count].face, nil, "the skin's face")
    assertEqual(fonts[s.count].flags, "@skin", "the skin's flags")
    assertTrue(fonts[s.count].shadowFromSkin == true, "the skin's shadow")
    NS.SetByPath("skin.skin", "wow")
    s = B.slotFor(E.HERB_A)
    hud = rgba(NS.Skin.HudTextColor())
    assertEqual(rgba(s.count:GetTextColor()), hud, "a skin switch: the count in the new hud.text")
    assertEqual(rgba(s.total:GetTextColor()), hud, "and the total")
    NS.SetByPath("skin.skin", NS.DEFAULT_SKIN)
end)

test("mats bar: a picked font, size, color, flags or shadow styles its own counter only (ML-01)", function()
    -- red under: one look for both numbers, a picked face ignored, a size still scaled by the skin
    -- under the player's own face, or the swatch drawn while its Use the skin's color is on
    local B, fonts = spied()
    local NS, m = B.NS, B.m
    local LSM = m.LibStub("LibSharedMedia-3.0", true) or m.LibStub:NewLibrary("LibSharedMedia-3.0", 1)
    rawset(LSM, "Fetch", function(_, kind, key) if kind == "font" and key == "Friz" then return "Fonts\\FRIZ.TTF" end end)
    local function slot() return B.slotFor(E.HERB_A) end
    local hud = rgba(NS.Skin.HudTextColor())
    NS.SetByPath("bar.totalFontColor", { 1, 0, 0, 1 })
    assertEqual(rgba(slot().total:GetTextColor()), hud, "the swatch is not read while Use the skin's color is on")
    NS.SetByPath("bar.totalFontColorFromSkin", false)
    assertEqual(rgba(slot().total:GetTextColor()), "1,0,0,1", "off: the total in its swatch")
    assertEqual(rgba(slot().count:GetTextColor()), hud, "the count keeps hud.text")
    m.RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 } }
    NS.SetByPath("bar.countUseClassColorFont", true)
    assertEqual(rgba(slot().count:GetTextColor()), "0.25,0.78,0.92,1", "Use class color: the count in the class's color")
    assertEqual(rgba(slot().total:GetTextColor()), "1,0,0,1", "the total keeps its swatch")
    NS.SetByPath("bar.countFont", "Friz")
    assertEqual(fonts[slot().count].face, nil, "a picked face waits while Use the skin's font is on")
    NS.SetByPath("bar.countFontFromSkin", false)
    assertEqual(fonts[slot().count].face, "Fonts\\FRIZ.TTF", "off: the picked face through LibSharedMedia")
    assertEqual(fonts[slot().total].face, nil, "the total keeps the skin's")
    NS.SetByPath("bar.countFontSize", 16)
    assertEqual(fonts[slot().count].size, 16, "its own face: the size as set, unscaled")
    NS.SetByPath("bar.totalFontSize", 14)
    assertEqual(fonts[slot().total].size, NS.Skin.HudFontSize(14, true), "the skin's face: scaled")
    NS.SetByPath("bar.totalFontFlags", "THICKOUTLINE")
    assertEqual(fonts[slot().total].flags, "THICKOUTLINE", "the total's flags")
    assertEqual(fonts[slot().count].flags, "@skin", "the count's stay the skin's")
    NS.SetByPath("bar.countFontShadow", true)
    NS.SetByPath("bar.countFontShadowFromSkin", false)
    assertTrue(fonts[slot().count].shadow == true and fonts[slot().count].shadowFromSkin == false, "the count's own shadow")
    assertTrue(fonts[slot().total].shadowFromSkin == true, "the total's from the skin")
    NS.SetByPath("skin.skin", "wow")
    assertEqual(rgba(slot().total:GetTextColor()), "1,0,0,1", "a custom color survives a skin switch")
    assertEqual(fonts[slot().count].face, "Fonts\\FRIZ.TTF", "and so does a picked face")
    NS.SetByPath("skin.skin", NS.DEFAULT_SKIN)
end)

test("mats bar: the count's X and Y nudge it; the total mirrors on auto, or sits at a fixed point with its own nudge (ML-01)", function()
    -- red under: a count fixed at its 2 px inset, a total that ignores bar.totalPoint, or offsets
    -- applied to the wrong string
    local B = spied()
    local NS = B.NS
    local function at(fs)
        local p, rel, rp, x, y = fs:GetPoint(1)
        return table.concat({ p, rel == B.slotFor(E.HERB_A) and "slot" or "other", rp, x, y }, ",")
    end
    NS.SetByPath("bar.totalPoint", "auto")   -- MS-01: the stack is the default; this checks Opposite the count
    local s = B.slotFor(E.HERB_A)
    assertEqual(at(s.count), "BOTTOMRIGHT,slot,BOTTOMRIGHT,-2,2", "today's place")
    assertEqual(at(s.total), "TOPRIGHT,slot,TOPRIGHT,-2,-2", "auto: the mirrored corner")
    NS.SetByPath("bar.countX", 5)
    NS.SetByPath("bar.countY", -3)
    s = B.slotFor(E.HERB_A)
    assertEqual(at(s.count), "BOTTOMRIGHT,slot,BOTTOMRIGHT,3,-1", "the nudge adds to the inset")
    assertEqual(at(s.total), "TOPRIGHT,slot,TOPRIGHT,-2,-2", "the total stays")
    NS.SetByPath("bar.countPoint", "TOPLEFT")
    s = B.slotFor(E.HERB_A)
    assertEqual(at(s.total), "BOTTOMLEFT,slot,BOTTOMLEFT,2,2", "auto follows the count's corner")
    NS.SetByPath("bar.totalPoint", "BOTTOM")
    NS.SetByPath("bar.totalX", -4)
    NS.SetByPath("bar.totalY", 6)
    s = B.slotFor(E.HERB_A)
    assertEqual(at(s.total), "BOTTOM,slot,BOTTOM,-4,8", "a fixed point plus its nudge")
    assertEqual(at(s.count), "TOPLEFT,slot,TOPLEFT,7,-5", "the count keeps its own")
    assertFalse(NS.SetByPath("bar.totalPoint", "LEFT"), "the total's points only")
    assertFalse(NS.SetByPath("bar.countX", 21), "a nudge within 20 px")
    assertFalse(NS.SetByPath("bar.countX", 1.5), "in whole pixels")
end)

test("mats bar: by default the count stacks over \"/total\" in the count's corner; the nudges move the pair and the second line (MS-01)", function()
    -- red under: the total left in the mirrored corner by default, a stack anchored to the slot instead
    -- of the other line, the "/" missing (or drawn under Opposite the count), or a nudge on the wrong line
    local B = account({ [E.HERB_A] = { Alt = { bank = 20 } } })
    local NS = B.NS
    NS.SetByPath("bar.layout", "grid")
    local s = B.slotFor(E.HERB_A)
    local function at(fs)
        local p, rel, rp, x, y = fs:GetPoint(1)
        local who = rel == s and "slot" or rel == s.count and "count" or rel == s.total and "total" or "other"
        return table.concat({ p, who, rp, x, y }, ",")
    end
    assertEqual(s.count:GetText(), "15", "the bags count")
    assertEqual(s.total:GetText(), "/35", "the total, after a slash")
    assertEqual(at(s.total), "BOTTOMRIGHT,slot,BOTTOMRIGHT,-2,2", "the total in the corner")
    assertEqual(at(s.count), "BOTTOMRIGHT,total,TOPRIGHT,0,0", "the count sits on it")
    assertEqual(s.total:GetNumPoints(), 1, "one point each")
    assertEqual(s.count:GetNumPoints(), 1)
    assertTrue(NS.GetSetting("bar.countFontSize") > NS.GetSetting("bar.totalFontSize"), "the count the larger")
    NS.SetByPath("bar.countX", 3)
    NS.SetByPath("bar.countY", 1)
    NS.SetByPath("bar.totalX", -2)
    NS.SetByPath("bar.totalY", -1)
    s = B.slotFor(E.HERB_A)
    assertEqual(at(s.total), "BOTTOMRIGHT,slot,BOTTOMRIGHT,-1,2", "the pair moved by the count's nudge, the total by its own")
    assertEqual(at(s.count), "BOTTOMRIGHT,total,TOPRIGHT,2,1", "so the count stays where the count's nudge put it")
    for _, k in ipairs({ "bar.countX", "bar.countY", "bar.totalX", "bar.totalY" }) do NS.SetByPath(k, 0) end
    NS.SetByPath("bar.countPoint", "TOPLEFT")
    s = B.slotFor(E.HERB_A)
    assertEqual(at(s.count), "TOPLEFT,slot,TOPLEFT,2,-2", "a top corner: the count in it")
    assertEqual(at(s.total), "TOPLEFT,count,BOTTOMLEFT,0,0", "the total hangs under it")
    NS.SetByPath("bar.countPoint", "CENTER")
    s = B.slotFor(E.HERB_A)
    assertEqual(at(s.count), "CENTER,slot,CENTER,0,0", "centered")
    assertEqual(at(s.total), "TOP,count,BOTTOM,0,0", "the total under it")
    NS.SetByPath("bar.countPoint", "BOTTOMRIGHT")
    NS.SetByPath("bar.totalPoint", "auto")
    s = B.slotFor(E.HERB_A)
    assertEqual(s.total:GetText(), "35", "Opposite the count: the bare number, as before")
    assertEqual(at(s.total), "TOPRIGHT,slot,TOPRIGHT,-2,-2")
    assertEqual(at(s.count), "BOTTOMRIGHT,slot,BOTTOMRIGHT,-2,2")
    NS.SetByPath("bar.totalPoint", "stack")
    s = B.slotFor(E.HERB_A)
    assertEqual(at(s.count), "BOTTOMRIGHT,total,TOPRIGHT,0,0", "back to the stack")
end)

test("mats bar: a stacked count with no total sits in its corner alone, and stacks again when a total comes back (MS-01)", function()
    -- red under: a lone count floating a line up over an empty total, or a recount that brings a total
    -- back leaving the two strings overlapped in the corner
    local B = account({ [E.HERB_A] = { Alt = { bank = 20 } } })
    local NS = B.NS
    NS.SetByPath("bar.layout", "grid")
    local s = B.slotFor(E.HERB_A)
    local function at(fs)
        local p, rel, rp, x, y = fs:GetPoint(1)
        local who = rel == s and "slot" or rel == s.count and "count" or rel == s.total and "total" or "other"
        return table.concat({ p, who, rp, x, y }, ",")
    end
    local look, info = NS.MatsBar.Look(), NS.MatsBarSlot.Info(s)
    NS.MatsBarSlot.Recount(s, 15, look, info, nil)
    assertEqual(s.total:GetText(), "", "no total")
    assertEqual(at(s.count), "BOTTOMRIGHT,slot,BOTTOMRIGHT,-2,2", "the count alone in its corner")
    NS.MatsBarSlot.Recount(s, 15, look, info, 35)
    assertEqual(s.total:GetText(), "/35")
    assertEqual(at(s.count), "BOTTOMRIGHT,total,TOPRIGHT,0,0", "a recount with a total stacks again")
    NS.SetByPath("bar.account", false)
    s = B.slotFor(E.HERB_A)
    assertEqual(s.total:GetText(), "", "Count the whole account off: no total")
    assertEqual(at(s.count), "BOTTOMRIGHT,slot,BOTTOMRIGHT,-2,2", "and the count in its corner, as before")
end)

test("mats bar: the Account total rows are dimmed while the account mode is off, the Bags count rows while counts are off (ML-01, Review Focus 3)", function()
    -- red under: total rows live with nothing to draw, a composed row's own dimming (its picker under
    -- Use the skin's font) lost to ours, or ours lost to it
    local B = bags(HELD)
    local NS, L = B.NS, B.NS.L
    local function dim(path) local row = NS.FindSchemaRow(path) return row.disabledIf(row) == true end
    assertFalse(NS.MatsBar.AccountActive(), "no data source: the account mode is off")
    assertTrue(dim("bar.totalFontSize"), "the total's size dimmed")
    assertTrue(dim("bar.totalPoint"), "and its place")
    assertTrue(dim("bar.totalFontColor"), "and its swatch")
    assertFalse(dim("bar.countFontSize"), "the count's rows are live")
    assertTrue(dim("bar.countFont"), "the count's picker follows Use the skin's font")
    NS.SetByPath("bar.countFontFromSkin", false)
    assertFalse(dim("bar.countFont"), "off: live")
    E.lootHistory(B, { [E.HERB_A] = { Alt = { bank = 20 } } })
    B.holdingsChanged()
    assertTrue(NS.MatsBar.AccountActive(), "a source answers")
    assertFalse(dim("bar.totalFontSize"), "the total's rows come alive")
    assertTrue(dim("bar.totalFont"), "but its picker still follows its companion")
    NS.SetByPath("bar.counts", false)
    assertTrue(dim("bar.countFontSize") and dim("bar.totalFontSize"), "Show counts off dims both blocks")
    NS.SetByPath("bar.counts", true)
    NS.SetByPath("bar.enabled", false)
    assertTrue(dim("bar.countFontSize"), "and the bar off dims them all")
    NS.SetByPath("bar.enabled", true)
    assertEqual(NS.FindSchemaRow("bar.countFontSize").subgroup, L["Bags count"], "under Bags count")
    assertEqual(NS.FindSchemaRow("bar.totalFontSize").subgroup, L["Account total"], "under Account total")
end)

test("mats bar: a counter's face is set only when its look changed (ML-01, PF-TC-01)", function()
    -- red under: a counter's font set on every repaint or recount, or a setting change that sets the
    -- other counter's face again
    local B, fonts = spied()
    local NS = B.NS
    NS.SetByPath("bar.layout", "bar")   -- the grid's row names are re-styled on each lay, the bar's are not
    local s = NS.MatsBar.Icons()[1]
    assertTrue((s.total:GetText() or "") ~= "", "the category button shows a total")
    local before = fonts.n
    NS.MatsBar.Refresh()
    NS.MatsBar.ApplySettings()
    assertEqual(fonts.n, before, "a repaint, and an unchanged settings pass, set no face")
    local countOpts = fonts[s.count]
    NS.SetByPath("bar.totalFontSize", 13)
    assertTrue(fonts.n > before, "a new total size sets faces")
    assertTrue(fonts[s.count] == countOpts, "but not the count's")
    before = fonts.n
    NS.SetByPath("bar.countX", 2)
    assertEqual(fonts.n, before, "a nudge sets no face")
end)

-- ── the shared slot look (ML-02, docs/superpowers/specs/2026-12-24-matsbar-look-design.md) ────────

-- A bar with its first category's flyout open: every slot kind on screen but the grid's.
local function slotLookBar()
    local B = bags(HELD)
    B.NS.MatsBar.Icons()[1]:__fire("OnEnter")
    return B
end

-- The three kinds of slot the shared look styles: the first category button, the first flyout
-- slot, and (after a switch to the grid) the first grid slot, each with its kind's name.
local function eachSlot(B, fn)
    local NS = B.NS
    NS.MatsBar.Icons()[1]:__fire("OnEnter")
    fn(NS.MatsBar.Icons()[1], "the category button")
    fn(NS.MatsBarBar.FlyoutSlots()[1], "a flyout slot")
    NS.SetByPath("bar.layout", "grid")
    fn(NS.MatsBar.Slots()[1], "a grid slot")
    NS.SetByPath("bar.layout", "bar")
end

local TOOLTIP_EDGE = "Interface\\Tooltips\\UI-Tooltip-Border"

-- LibSharedMedia as the client has it, answering one border name (the suite loads none).
local function lsmBorder(B)
    local LSM = B.m.LibStub("LibSharedMedia-3.0", true) or B.m.LibStub:NewLibrary("LibSharedMedia-3.0", 1)
    rawset(LSM, "Fetch", function(_, kind, key) return kind == "border" and key == "Blizzard Tooltip" and TOOLTIP_EDGE or nil end)
end

test("schema: the slot look is a composed Border block and a composed background color pair, defaults from the tree (ML-02)", function()
    -- red under: a hand-written border block (options-ui-§16, anti-pattern #73), a leaf under the
    -- composer's lower-case name (bar.slotborderSize), a companion missing, or the old Slot border label
    local B = bags(HELD)
    local NS, L = B.NS, B.NS.L
    local P = NS.defaults.profile.bar
    for _, leaf in ipairs({ "slotBorderStyle", "slotBorderSize", "slotBorderColor", "slotUseClassColorBorder",
        "slotBorderStyleFromSkin", "slotBorderColorFromSkin", "slotBg", "slotBgClassColor", "slotBgFromSkin" }) do
        local row = NS.FindSchemaRow("bar." .. leaf)
        assertTrue(row ~= nil, "bar." .. leaf .. " is a schema row")
        assertTrue(NS.__schemaLib.SameValue(row.default, P[leaf]), "bar." .. leaf .. ": its default is the tree's")
        assertTrue(type(row.validate) == "function", "bar." .. leaf .. " carries a check")
        assertEqual(row.subgroup, L["Slots"], "bar." .. leaf .. " under Slots")
    end
    assertEqual(NS.FindSchemaRow("bar.slotBorderStyle").dialogControl, "Ka0sMedia_Border", "the composer's border picker")
    assertEqual(NS.FindSchemaRow("bar.slotBorderColor").classColorSource, "player", "the bar is no unit's: the player's class")
    assertEqual(NS.FindSchemaRow("bar.slotBg").classColorSource, "player", "the background's too")
    assertEqual(NS.FindSchemaRow("bar.slotBorder").label, L["Slot border color"], "the old pick is the color source now")
    assertEqual(P.slotBorder, "skin", "and keeps its key and default")
    assertEqual(P.slotBorderSize, 0, "thickness 0: the skin's 1 px HUD edge")
    assertEqual(P.slotBorderStyle, "Solid", "unticking Use the skin's border keeps the flat edge")
    assertTrue(P.slotBorderStyleFromSkin == true and P.slotBorderColorFromSkin == true and P.slotBgFromSkin == true,
        "every companion on the skin")
    assertFalse(NS.SetByPath("bar.slotBorderSize", 17), "a thickness within the composer's 16")
end)

test("mats bar settings: the slot look's rows dim with what they govern (ML-02)", function()
    -- red under: the composer's own dimming lost to the page's (Border style live under Use the skin's
    -- border), the color rows live while Item quality or Category wins the color, or the bar-off dimming lost
    local B = bags(HELD)
    local NS = B.NS
    local function dim(path) local row = NS.FindSchemaRow(path) return row.disabledIf(row) == true end
    assertTrue(dim("bar.slotBorderStyle"), "Border style follows Use the skin's border")
    assertTrue(dim("bar.slotBorderSize"), "and so does the thickness (the icon family)")
    assertFalse(dim("bar.slotBorderColor") or dim("bar.slotUseClassColorBorder") or dim("bar.slotBorderColorFromSkin"),
        "the color rows are live under The border color below")
    assertFalse(dim("bar.slotBg"), "the background swatch stays live (options-ui-§17)")
    NS.SetByPath("bar.slotBorderStyleFromSkin", false)
    assertFalse(dim("bar.slotBorderStyle") or dim("bar.slotBorderSize"), "unticked: style and thickness live")
    NS.SetByPath("bar.slotBorder", "quality")
    assertTrue(dim("bar.slotBorderColor") and dim("bar.slotUseClassColorBorder") and dim("bar.slotBorderColorFromSkin"),
        "Item quality wins the color: the color rows dim")
    assertFalse(dim("bar.slotBorderSize"), "the thickness still applies")
    NS.SetByPath("bar.slotBorder", "skin")
    NS.SetByPath("bar.enabled", false)
    assertTrue(dim("bar.slotBorderSize") and dim("bar.slotBg"), "the bar off dims them all")
    NS.SetByPath("bar.enabled", true)
end)

test("mats bar: at defaults every slot wears today's edge and no background (ML-02, Review Focus 1)", function()
    -- red under: an edge of ours drawn over the library's HUD edge at defaults, or a background
    -- painted behind the icons where today shows none
    local B = slotLookBar()
    local NS, SL = B.NS, B.NS.MatsBarSlot
    for _, skin in ipairs({ NS.DEFAULT_SKIN, "midnight" }) do
        NS.SetByPath("skin.skin", skin)
        eachSlot(B, function(s, what)
            assertEqual(SL.EdgeColor(s), nil, what .. " (" .. skin .. "): the library's HUD edge alone")
            assertFalse(s.edge:IsShown(), what .. ": no edge of ours")
            assertEqual(SL.BgColor(s), nil, what .. ": no background")
        end)
    end
    NS.SetByPath("skin.skin", NS.DEFAULT_SKIN)
end)

test("mats bar: the slot border's style, thickness and color apply to category, flyout and grid slots (ML-02)", function()
    -- red under: the group read by one kind of slot only, a thickness ignored, a real style not
    -- fetched through LibSharedMedia, or None still drawing an edge of ours
    local B = slotLookBar()
    local NS, SL = B.NS, B.NS.MatsBarSlot
    lsmBorder(B)
    NS.SetByPath("bar.slotBorderStyleFromSkin", false)
    eachSlot(B, function(s, what)
        assertEqual(SL.EdgeColor(s), nil, what .. ": unticked, Solid at thickness 0 is still today's edge")
    end)
    NS.SetByPath("bar.slotBorderSize", 3)
    local border = rgba(NS.Skin.Color("icon.border"))
    eachSlot(B, function(s, what)
        assertTrue(s.edge:IsShown(), what .. ": an edge of ours at 3 px")
        local bd = s.edge:GetBackdrop()
        assertEqual(bd.edgeFile, "Interface\\Buttons\\WHITE8X8", what .. ": Solid is the flat edge")
        assertEqual(bd.edgeSize, 3, what .. ": at the thickness")
        assertEqual(rgba(SL.EdgeColor(s)), border, what .. ": in the skin's icon.border")
    end)
    NS.SetByPath("bar.slotBorderStyle", "Blizzard Tooltip")
    eachSlot(B, function(s, what)
        assertEqual(s.edge:GetBackdrop().edgeFile, TOOLTIP_EDGE, what .. ": a real style through LibSharedMedia")
        assertEqual(s.edge:GetBackdrop().edgeSize, 3, what .. ": at the thickness")
    end)
    NS.SetByPath("bar.slotBorderColorFromSkin", false)
    NS.SetByPath("bar.slotBorderColor", { 1, 0, 0, 1 })
    eachSlot(B, function(s, what)
        assertEqual(rgba(SL.EdgeColor(s)), "1,0,0,1", what .. ": the swatch")
    end)
    NS.SetByPath("bar.slotBorderStyle", "None")
    eachSlot(B, function(s, what)
        assertFalse(s.edge:IsShown(), what .. ": None draws no edge of ours")
    end)
    NS.SetByPath("bar.slotBorderStyle", "Solid")
    NS.SetByPath("bar.slotBorderSize", 0)
    eachSlot(B, function(s, what)
        assertEqual(rgba(SL.EdgeColor(s)), "1,0,0,1", what .. ": a color of its own draws our 1 px edge")
        assertEqual(s.edge:GetBackdrop().edgeSize, 1, what .. ": thickness 0 is the skin's 1 px")
    end)
    NS.SetByPath("bar.slotBorderStyleFromSkin", true)
    NS.SetByPath("bar.slotBorderSize", 5)
    assertEqual(NS.MatsBar.Icons()[1].edge:GetBackdrop().edgeSize, 1,
        "Use the skin's border governs the thickness too (the skin's icon.borderSize)")
end)

test("mats bar: the slot's own edge sits over the library's HUD edge and under the counters (ML-REV)", function()
    -- red under: the edge a child of the strings' overlay (one level over it), so a thick or styled
    -- edge draws over the count's and the total's outline in the corners
    local B = slotLookBar()
    eachSlot(B, function(s, what)
        local over = s.count:GetParent()
        assertTrue(s.edge:GetParent() ~= over, what .. ": the edge is not a child of the strings' overlay")
        assertTrue(s.edge:GetFrameLevel() < over:GetFrameLevel(), what .. ": the counters draw over the edge")
        for _, child in ipairs({ s:GetChildren() }) do
            if child ~= over and child ~= s.edge then
                assertTrue(s.edge:GetFrameLevel() > child:GetFrameLevel(), what .. ": the edge over the library's holder")
            end
        end
    end)
end)

test("mats bar: Item quality and Category still win the edge's color, the style and thickness the group's (ML-02, Review Focus 4)", function()
    -- red under: quality or category drawing the old fixed 1 px flat edge, or the swatch winning over them
    local B = slotLookBar()
    local NS, SL = B.NS, B.NS.MatsBarSlot
    B.m.C_Item.GetItemQualityByID = function(id) return id == HERB_B and 3 or 1 end
    B.m.C_Item.GetItemQualityColor = function(q)
        if q == 3 then return 0, 0.5, 1 end
        return 1, 1, 1
    end
    NS.SetByPath("bar.slotBorderStyleFromSkin", false)
    NS.SetByPath("bar.slotBorderSize", 4)
    NS.SetByPath("bar.slotBorderColorFromSkin", false)
    NS.SetByPath("bar.slotBorderColor", { 1, 0, 0, 1 })
    NS.SetByPath("bar.slotBorder", "quality")
    local herb = NS.MatsBar.Icons()[1]
    assertEqual(rgba(SL.EdgeColor(herb)), "0,0.5,1,1", "quality: the top item's quality color")
    assertEqual(herb.edge:GetBackdrop().edgeSize, 4, "at the group's thickness")
    NS.SetByPath("bar.slotBorder", "category")
    local token = SL.AccentToken("Herb")
    assertEqual(rgba(SL.EdgeColor(herb)), rgba(NS.Skin.Color(token)), "category: the accent")
    assertEqual(herb.edge:GetBackdrop().edgeSize, 4, "at the group's thickness")
    NS.SetByPath("bar.slotBorderStyle", "None")
    assertFalse(herb.edge:IsShown(), "None: no edge of ours under any color source")
end)

test("mats bar: the slot border's and background's colors resolve class, then the skin, then the swatch (ML-02)", function()
    -- red under: the skin ahead of the class color, the swatch read while Use the skin's color is
    -- on, or the swatch's opacity dropped under the class color (LibKa0s#135 S-2)
    local B = slotLookBar()
    local NS, SL, m = B.NS, B.NS.MatsBarSlot, B.m
    m.RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 } }
    local function herb() return NS.MatsBar.Icons()[1] end
    -- the default swatch is never clear, so Use class color alone shows a fill (red under alpha 0)
    NS.SetByPath("bar.slotBgClassColor", true)
    assertEqual(rgba(SL.BgColor(herb())), "0.25,0.78,0.92,0.5", "class color on the default swatch draws a fill")
    NS.SetByPath("bar.slotBgClassColor", false)
    assertEqual(SL.BgColor(herb()), nil, "and the skin's clear rung draws none")
    NS.SetByPath("bar.slotBorderColor", { 1, 0, 0, 0.5 })
    NS.SetByPath("bar.slotUseClassColorBorder", true)
    assertEqual(rgba(SL.EdgeColor(herb())), "0.25,0.78,0.92,0.5", "class color first, the swatch's opacity kept")
    NS.SetByPath("bar.slotUseClassColorBorder", false)
    assertEqual(SL.EdgeColor(herb()), nil, "then the skin's: today's edge")
    NS.SetByPath("bar.slotBorderColorFromSkin", false)
    assertEqual(rgba(SL.EdgeColor(herb())), "1,0,0,0.5", "then the swatch")
    NS.SetByPath("bar.slotBg", { 0.2, 0.3, 0.4, 0.8 })
    assertEqual(SL.BgColor(herb()), nil, "the background's swatch waits while Use the skin's color is on")
    NS.SetByPath("bar.slotBgClassColor", true)
    assertEqual(rgba(SL.BgColor(herb())), "0.25,0.78,0.92,0.8", "class color first, the swatch's opacity kept")
    NS.SetByPath("bar.slotBgClassColor", false)
    NS.SetByPath("bar.slotBgFromSkin", false)
    eachSlot(B, function(s, what)
        assertEqual(rgba(SL.BgColor(s)), "0.2,0.3,0.4,0.8", what .. ": the background in its swatch")
        assertEqual(s.bg:GetDrawLayer(), "BACKGROUND", what .. ": behind the icon")
    end)
    NS.SetByPath("bar.slotBg", { 0.2, 0.3, 0.4, 0 })
    assertEqual(SL.BgColor(herb()), nil, "a clear swatch draws nothing")
end)

test("mats bar: a slot background insets the icon so it shows as a frame, past our own edge (ML-05)", function()
    -- red under: the icon kept on all points while a fill shows (the fill hidden behind an opaque
    -- icon), the inset ignoring a drawn edge of ours (the frame covered), or the inset kept once the
    -- fill is cleared
    local B = slotLookBar()
    local NS = B.NS
    local INSET = NS.Constants.MATS_BAR.BG_INSET
    local function inset(s)
        local p, rel, rp, x, y = s.icon:GetPoint(1)
        local p2, _, rp2, x2, y2 = s.icon:GetPoint(2)
        assertEqual(p .. rp .. p2 .. rp2, "TOPLEFTTOPLEFTBOTTOMRIGHTBOTTOMRIGHT", "anchored corner to corner")
        assertTrue(rel == s, "on its own slot")
        assertEqual(x, -y, "square on top and left")
        assertEqual(x2, -x, "and bottom and right")
        assertEqual(y2, x, "the same on all four sides")
        return x
    end
    eachSlot(B, function(s, what)
        assertEqual(s.icon:GetNumPoints(), 0, what .. ": no fill, the icon fills its slot")
    end)
    NS.SetByPath("bar.slotBgFromSkin", false)
    NS.SetByPath("bar.slotBg", { 0.2, 0.3, 0.4, 0.8 })
    eachSlot(B, function(s, what)
        assertEqual(inset(s), INSET, what .. ": a fill insets the icon")
    end)
    NS.SetByPath("bar.slotBorderStyleFromSkin", false)
    NS.SetByPath("bar.slotBorderSize", 3)
    eachSlot(B, function(s, what)
        assertEqual(inset(s), INSET + 3, what .. ": past our own edge's thickness")
    end)
    NS.SetByPath("bar.iconSize", 24)
    NS.SetByPath("bar.slotBorderSize", 16)
    local herb = NS.MatsBar.Icons()[1]
    assertEqual(inset(herb), 6, "never more than a quarter of the slot")
    NS.SetByPath("bar.slotBg", { 0.2, 0.3, 0.4, 0 })
    eachSlot(B, function(s, what)
        assertEqual(s.icon:GetNumPoints(), 0, what .. ": a cleared fill gives the icon its slot back")
    end)
end)

test("mats bar: a skin switch repaints the slot edge and background; a repaint sets neither again (ML-02)", function()
    -- red under: an edge kept in the old skin's icon.border after a switch, or SetBackdrop on every repaint
    local B = slotLookBar()
    local NS, SL = B.NS, B.NS.MatsBarSlot
    NS.SetByPath("bar.slotBorderStyleFromSkin", false)
    NS.SetByPath("bar.slotBorderSize", 2)
    NS.SetByPath("bar.slotBgFromSkin", false)
    NS.SetByPath("bar.slotBg", { 0.2, 0.3, 0.4, 0.8 })
    local herb = NS.MatsBar.Icons()[1]
    local sets = 0
    local real = herb.edge.SetBackdrop
    rawset(herb.edge, "SetBackdrop", function(...) sets = sets + 1 return real(...) end)
    NS.MatsBar.Refresh()
    NS.MatsBar.ApplySettings()
    assertEqual(sets, 0, "a repaint and an unchanged settings pass set no edge")
    NS.SetByPath("skin.skin", "midnight")
    herb = NS.MatsBar.Icons()[1]
    assertEqual(rgba(SL.EdgeColor(herb)), rgba(NS.Skin.Color("icon.border")), "the new skin's icon.border")
    assertTrue(sets > 0, "the switch sets the edge again")
    assertEqual(rgba(SL.BgColor(herb)), "0.2,0.3,0.4,0.8", "a custom background survives it")
    rawset(herb.edge, "SetBackdrop", nil)
    NS.SetByPath("skin.skin", NS.DEFAULT_SKIN)
end)

-- ── the flyout's own backdrop and border (ML-03, docs/superpowers/specs/2026-12-24-matsbar-look-design.md) ──

-- The flyout's own rows, each beside the bar's row it mirrors (its default is that row's).
local FLY_MIRRORS = {
    flyBackdrop = "backdrop", flyBackdropColor = "backdropColor",
    flyBackdropColorClassColor = "backdropColorClassColor", flyBackdropColorFromSkin = "backdropColorFromSkin",
    flyBorder = "border", flyBorderColor = "borderColor", flyBorderColorClassColor = "borderColorClassColor",
    flyBorderColorFromSkin = "borderColorFromSkin", flyBorderSize = "borderSize",
}

-- A frame's backdrop as one string: the shape SetBackdrop took, then the fill and edge colors.
local function backdropOf(f)
    local bd = f:GetBackdrop()
    local shape = bd and table.concat({ tostring(bd.bgFile), tostring(bd.edgeFile), tostring(bd.edgeSize) }, "|")
        or "none"
    return shape .. " fill " .. rgba(f:GetBackdropColor()) .. " edge " .. rgba(f:GetBackdropBorderColor())
end

-- The bar with its first category's flyout opened again, so the flyout paints from the rows as they are.
local function reopen(NS)
    NS.MatsBarBar.Close()
    NS.MatsBar.Icons()[1]:__fire("OnEnter")
    return NS.MatsBarBar.Flyout()
end

test("schema: the flyout's own look is a switch and a backdrop and border block mirroring the bar's, under Look > Flyout (ML-03)", function()
    -- red under: no rows, a default that is not the bar's (the flyout would change the moment the
    -- player opts in), the rows under the Layout tab's Flyout, or the bar's own player class lost
    local B = bags(HELD)
    local NS, L = B.NS, B.NS.L
    local P = NS.defaults.profile.bar
    local own = NS.FindSchemaRow("bar.flyOwnLook")
    assertTrue(own ~= nil and own.type == "bool" and own.default == false, "Give the flyout its own look: a bool, off")
    assertEqual(P.flyOwnLook, false, "off in the tree")
    for leaf, barLeaf in pairs(FLY_MIRRORS) do
        local row = NS.FindSchemaRow("bar." .. leaf)
        assertTrue(row ~= nil, "bar." .. leaf .. " is a schema row")
        assertTrue(NS.__schemaLib.SameValue(row.default, P[barLeaf]), "bar." .. leaf .. ": the bar's default")
        assertTrue(NS.__schemaLib.SameValue(P[leaf], P[barLeaf]), "bar." .. leaf .. ": in the tree too")
        assertEqual(row.group, L["Look"], "bar." .. leaf .. " on the Look tab")
        assertEqual(row.subgroup, L["Flyout"], "bar." .. leaf .. " under Flyout")
    end
    assertEqual(own.group, L["Look"], "the switch on the Look tab too")
    assertEqual(NS.FindSchemaRow("bar.flyBackdropColor").classColorSource, "player", "the player's class")
    assertEqual(NS.FindSchemaRow("bar.flyBorderColor").classColorSource, "player", "the edge's too")
    assertFalse(NS.SetByPath("bar.flyBorderSize", 9), "a thickness within the bar's 8")
    assertFalse(NS.SetByPath("bar.flyBackdropColor", "red"), "a color, nothing else")
    assertEqual(NS.FindSchemaRow("bar.flyGap").group, L["Layout"], "the Layout tab's flyout rows stay where they were")
end)

test("mats bar: with its own look off the flyout wears the bar's backdrop and border byte for byte (ML-03, Review Focus 5)", function()
    -- red under: the flyout reading its own rows while the switch is off, or a shape or color of its own
    local B = bags(HELD)
    local NS = B.NS
    local bar = NS.MatsBar.Frame()
    local fly = reopen(NS)
    assertEqual(backdropOf(fly), backdropOf(bar), "at defaults")
    NS.SetByPath("bar.flyBackdropColorFromSkin", false)
    NS.SetByPath("bar.flyBackdropColor", { 1, 0, 0, 1 })
    NS.SetByPath("bar.flyBorderSize", 5)
    NS.SetByPath("bar.flyBorder", false)
    fly = reopen(NS)
    assertEqual(backdropOf(fly), backdropOf(bar), "its own rows are not read while the switch is off")
    NS.SetByPath("bar.backdropColorFromSkin", false)
    NS.SetByPath("bar.backdropColor", { 0, 0.5, 0, 0.7 })
    NS.SetByPath("bar.borderSize", 3)
    NS.SetByPath("bar.borderColorClassColor", true)
    fly = reopen(NS)
    assertEqual(backdropOf(fly), backdropOf(bar), "the bar's custom rows reach it")
    NS.SetByPath("bar.backdrop", false)
    fly = reopen(NS)
    assertEqual(backdropOf(fly), backdropOf(bar), "and the bar's backdrop off")
end)

test("mats bar: with its own look on the flyout draws its own fill, edge, thickness, class color and skin companions, the bar unchanged (ML-03)", function()
    -- red under: the switch moving nothing, the bar repainted in the flyout's rows, a class color
    -- that drops the swatch's opacity, or a companion that reads the swatch
    local B = bags(HELD)
    local NS, m = B.NS, B.m
    m.RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 } }
    local bar = NS.MatsBar.Frame()
    local barLook = backdropOf(bar)
    NS.SetByPath("bar.flyOwnLook", true)
    local fly = reopen(NS)
    assertEqual(backdropOf(fly), barLook, "on at defaults: the bar's look (the defaults copy the bar's)")
    NS.SetByPath("bar.flyBackdropColor", { 1, 0, 0, 0.8 })
    fly = reopen(NS)
    assertEqual(rgba(fly:GetBackdropColor()), rgba(NS.Skin.Color("bar.bg")), "the swatch waits while Use the skin's color is on")
    NS.SetByPath("bar.flyBackdropColorFromSkin", false)
    NS.SetByPath("bar.flyBorderColorFromSkin", false)
    NS.SetByPath("bar.flyBorderColor", { 0, 0, 1, 0.6 })
    NS.SetByPath("bar.flyBorderSize", 4)
    fly = reopen(NS)
    assertEqual(rgba(fly:GetBackdropColor()), "1,0,0,0.8", "its own fill")
    assertEqual(rgba(fly:GetBackdropBorderColor()), "0,0,1,0.6", "its own edge")
    assertEqual(fly:GetBackdrop().edgeSize, 4, "at its own thickness")
    assertEqual(backdropOf(bar), barLook, "the bar is unchanged")
    NS.SetByPath("bar.flyBackdropColorClassColor", true)
    NS.SetByPath("bar.flyBorderColorClassColor", true)
    fly = reopen(NS)
    assertEqual(rgba(fly:GetBackdropColor()), "0.25,0.78,0.92,0.8", "class color first, the swatch's opacity kept")
    assertEqual(rgba(fly:GetBackdropBorderColor()), "0.25,0.78,0.92,0.6", "the edge's too")
    assertEqual(backdropOf(bar), barLook, "and the bar still unchanged")
    NS.SetByPath("bar.flyBorder", false)
    fly = reopen(NS)
    assertEqual(fly:GetBackdrop().edgeFile, nil, "its own border off: no edge on the flyout")
    assertTrue(bar:GetBackdrop().edgeFile ~= nil, "the bar keeps its edge")
    NS.SetByPath("bar.flyBackdrop", false)
    fly = reopen(NS)
    assertEqual(fly:GetBackdrop(), nil, "neither: no backdrop on the flyout")
    NS.SetByPath("bar.flyOwnLook", false)
    fly = reopen(NS)
    assertEqual(backdropOf(fly), backdropOf(bar), "off again: the bar's look")
end)

test("mats bar settings: the flyout's own rows are dimmed while its own look is off (ML-03)", function()
    -- red under: rows live with nothing to draw, the fill or edge rows live while their toggle is off,
    -- or the bar-off dimming lost
    local B = bags(HELD)
    local NS = B.NS
    local function dim(path) local row = NS.FindSchemaRow(path) return row.disabledIf(row) == true end
    assertFalse(dim("bar.flyOwnLook"), "the switch is live")
    for leaf in pairs(FLY_MIRRORS) do assertTrue(dim("bar." .. leaf), "bar." .. leaf .. " dimmed while off") end
    NS.SetByPath("bar.flyOwnLook", true)
    for leaf in pairs(FLY_MIRRORS) do assertFalse(dim("bar." .. leaf), "bar." .. leaf .. " live while on") end
    NS.SetByPath("bar.flyBackdrop", false)
    assertTrue(dim("bar.flyBackdropColor") and dim("bar.flyBackdropColorFromSkin"), "the fill's rows follow its toggle")
    assertFalse(dim("bar.flyBorderColor"), "the edge's rows do not")
    NS.SetByPath("bar.flyBorder", false)
    assertTrue(dim("bar.flyBorderColor") and dim("bar.flyBorderSize"), "the edge's rows follow theirs")
    NS.SetByPath("bar.flyBorder", true)
    NS.SetByPath("bar.enabled", false)
    assertTrue(dim("bar.flyOwnLook") and dim("bar.flyBorderSize"), "the bar off dims them all")
    NS.SetByPath("bar.enabled", true)
end)

test("mats bar: a skin switch repaints the flyout's own look; a real skin style wins its border at thickness 0 (ML-03)", function()
    -- red under: the flyout kept in the old skin's bar.bg, its custom color lost to the switch, or a
    -- skin's real style read through the bar's thickness and toggle rather than the flyout's
    local B = bags(HELD)
    local NS = B.NS
    lsmBorder(B)
    NS.SetByPath("bar.flyOwnLook", true)
    NS.SetByPath("bar.flyBorderColorFromSkin", false)
    NS.SetByPath("bar.flyBorderColor", { 0, 0, 1, 0.6 })
    local fly = reopen(NS)
    NS.SetByPath("skin.skin", "midnight")
    assertEqual(rgba(fly:GetBackdropColor()), rgba(NS.Skin.Color("bar.bg")), "the open flyout in the new skin's bar.bg")
    assertEqual(rgba(fly:GetBackdropBorderColor()), "0,0,1,0.6", "its custom edge color survives the switch")
    NS.SetByPath("bar.borderSize", 2)   -- the bar's set thickness is the bar's: the flyout's is still 0
    NS.SetByPath("bar.flyBorder", false)
    NS.SetByPath("skin.skin", "wow")
    fly = reopen(NS)
    assertEqual(fly:GetBackdrop().edgeFile, TOOLTIP_EDGE, "WoW Default's style wins the flyout's border")
    local row = NS.FindSchemaRow("bar.flyBorder")
    assertTrue(row.disabledIf(row) == true and row.skinValue(row) == true, "its toggle dimmed and ticked meanwhile")
    assertEqual(NS.MatsBar.Frame():GetBackdrop().edgeFile, "Interface\\Buttons\\WHITE8X8", "the bar's set thickness keeps its flat edge")
    NS.SetByPath("bar.flyBorderSize", 3)
    fly = reopen(NS)
    assertEqual(fly:GetBackdrop().edgeFile, nil, "a set thickness is the player's: off is off")
    NS.SetByPath("skin.skin", NS.DEFAULT_SKIN)
end)

test("mats bar: a setting change repaints the open flyout's backdrop (ML-03)", function()
    -- red under: an open flyout kept in its old look until it is opened again
    local B = bags(HELD)
    local NS = B.NS
    local fly = reopen(NS)
    NS.SetByPath("bar.flyOwnLook", true)
    NS.SetByPath("bar.flyBackdropColorFromSkin", false)
    NS.SetByPath("bar.flyBackdropColor", { 1, 0, 0, 0.8 })
    assertTrue(fly:IsShown(), "still open")
    assertEqual(rgba(fly:GetBackdropColor()), "1,0,0,0.8", "the open flyout takes its own fill at once")
end)
