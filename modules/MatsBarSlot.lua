local _, NS = ...
-- modules/MatsBarSlot.lua — NS.MatsBarSlot, one mats-bar slot in ConsumableMaster's macro-bar look
-- (v0.2.0's M7, its spec 8), out of modules/MatsBar.lua: the slot button both layouts and the flyout
-- draw (the bar layout's category buttons too), its paint, its scripts, its tooltip, and the bar's
-- backdrop, which the bar and its flyout share.
--
-- THE LOOK comes from the skin's HUD tokens, as ConsumableMaster's macro bar does (copied as a look;
-- none of its secure flyout machinery comes across): a square icon with a black edge
-- (S.IconBorder(icon, { hud = true }): icon.border, black under Ka0s Default, recorded by the library
-- so a skin switch repaints it), the count at the bottom right and the label under the slot in the HUD
-- face (S.HudFont, at C.MATS_BAR.COUNT_SIZE and bar.labelSize scaled by the skin's HUD size) in hud.text
-- and hud.label (a category's accent token with bar.accents). The Look tab (the window redo's R5)
-- moves the count (bar.countPoint), the label (bar.labelPoint, bar.labelText), the zoom (bar.iconZoom:
-- the library's edge takes no zoom of its own, so the zoom loosens too) and the edge: bar.slotBorder
-- "quality" or "category" draws a 1 px edge of ours over the library's, in the item's quality color or
-- the category's accent. S.HudFont is not recorded, so the faces and colors are painted through NS.SkinPaint,
-- which repaints them after a skin switch. The count and the label sit on an overlay child frame two
-- levels over the slot, above the icon edge's holder (one level over), as ConsumableMaster's
-- MacroBarButton does, so the edge never cuts the count's outline. The backdrop is bar.bg with a
-- bar.border edge in the skin's bar border (S.BarBorder: its style through LibSharedMedia at its
-- size, as ConsumableMaster's BB.BarEdge reads it; one flat physical pixel under None).
--
-- THE TOOLTIP (owner ruling 8): an item slot shows the game's item tooltip (NS.Tooltip.ShowItem),
-- beside the whole bar, or beside the bar and its open flyout for a flyout slot, with no TradeCraft
-- block (the window redo's spec 6) and two lines after it (SL.TooltipExtras). A category button shows no tooltip: hovering it
-- opens its flyout, out of combat only; in combat a hover on another category than the open one does
-- not hold that flyout, which closes after its grace as if the pointer had left. An uncached item
-- refills its tooltip on GET_ITEM_INFO_RECEIVED while its slot is still hovered and on screen, and a
-- repaint of the bar refills the hovered slot's.
--
-- What a slot shows sits in a weak-keyed side table, never on the button. Nothing here is protected:
-- the slots are plain buttons, never a secure template.

NS.MatsBarSlot = NS.MatsBarSlot or {}
local SL = NS.MatsBarSlot
local L, C = NS.L, NS.Constants
local BAR = C.MATS_BAR
local Compat = NS.Compat

local WHITE = "Interface\\Buttons\\WHITE8X8"
local info = setmetatable({}, { __mode = "k" })   -- button -> { kind, itemID, n, cat }
local edgeColor = setmetatable({}, { __mode = "k" })   -- button -> { r, g, b, a } of its own edge, while shown
local hovered                                      -- the item slot whose tooltip is up, nil when none

-- ── the look ────────────────────────────────────────────────────────────────────────────────

local function hudFont(fs, size, color)
    local S = NS.Skin
    S.HudFont(fs, { size = S.HudFontSize(size, true), flags = S.FROM_SKIN, shadowFromSkin = true })
    local r, g, b, a = color()
    if r then fs:SetTextColor(r, g, b, a) end
end

local function hudText() return NS.Skin.HudTextColor() end
local function hudLabel() return NS.Skin.HudLabelColor() end

local function labelSize() return tonumber(NS.GetSetting("bar.labelSize")) or BAR.LABEL_SIZE end

-- The shorter names of the longer categories (bar.labelText "short"); the rest keep their name.
local SHORT = { Elemental = L["Elem."], Enchant = L["Ench."], Leather = L["Leath."] }

--- A category's label as bar.labelText asks: its name, or its short name.
--- @param key string a C.CATEGORIES key
--- @return string
function SL.CategoryLabel(key)
    if NS.GetSetting("bar.labelText") == "short" and SHORT[key] then return SHORT[key] end
    return L[key]
end

--- The owner token of category `key`'s accent (core/Constants.lua C.CATEGORY_ACCENT).
--- @return string
function SL.AccentToken(key) return C.CATEGORY_ACCENT[key] or C.CATEGORY_ACCENT.Other end

-- The label's color: its category's accent with Category accents on, else hud.label.
local function labelColor(key)
    if key and NS.GetSetting("bar.accents") == true then
        local token = SL.AccentToken(key)
        return function() return NS.Skin.Color(token) end
    end
    return hudLabel
end

-- The category key a slot belongs to (a category button carries the category, an item slot its key).
local function catKey(i)
    if not i then return nil end
    return type(i.cat) == "table" and i.cat.key or i.cat
end

--- A label in the slot label's look (the grid's row names), in category `key`'s accent while the
--- accents are on.
--- @param fs table
--- @param key string|nil
function SL.LabelLook(fs, key)
    NS.SkinPaint(fs, function(s) hudFont(s, labelSize(), labelColor(key)) end)
end

-- The edge the skin states for a bar (S.BarBorder, the documented reader): a real style through
-- LibSharedMedia at the skin's size, Solid flat at its size, and under None (the degraded facade's
-- answer too) or a style LibSharedMedia does not know, one flat pixel. A flat edge is snapped to
-- physical pixels (LibKa0s-Core's PixelSize).
local function lib(major) return LibStub and LibStub(major, true) end

-- A named border style's edge file through LibSharedMedia, nil for None, Solid or an unknown name.
local function styleFile(style)
    if style == nil or style == "None" or style == "Solid" then return nil end
    local LSM = lib("LibSharedMedia-3.0")
    local file = LSM and LSM:Fetch("border", style, true)
    return type(file) == "string" and file or nil
end

-- A size in physical pixels (LibKa0s-Core's PixelSize), or `n` without it.
local function pixels(f, n)
    local Core = lib("LibKa0s-Core-1.0")
    if Core and type(Core.PixelSize) == "function" then return Core.PixelSize(f, n) end
    return n
end

local function barEdge(f)
    local set = tonumber(NS.GetSetting("bar.borderSize")) or 0
    if set > 0 then return WHITE, pixels(f, set) end   -- a set thickness: flat, in physical pixels
    local S = NS.Skin
    local style, size
    if type(S.BarBorder) == "function" then
        local s, _, n = S.BarBorder(nil, true, 1, true)
        style, size = s, math.max(1, tonumber(n) or 1)
    end
    local file = styleFile(style)
    if file then return file, size end
    return WHITE, pixels(f, style == "Solid" and size or 1)
end

-- A color row's color (bar.backdropColor, bar.borderColor): the stored { r, g, b, a } (or the keyed
-- shape), else, on FROM_SKIN, the skin's `token`. Nil when `on` is not true.
local function rowColor(on, path, token)
    if NS.GetSetting(on) == false then return nil end
    local v = NS.GetSetting(path)
    if type(v) == "table" then return v[1] or v.r, v[2] or v.g, v[3] or v.b, v[4] or v.a or 1 end
    return NS.Skin.Color(token)
end

local function paintBackdrop(f)
    local r, g, b, a = rowColor("bar.backdrop", "bar.backdropColor", "bar.bg")
    local er, eg, eb, ea = rowColor("bar.border", "bar.borderColor", "bar.border")
    if r == nil and er == nil then return f:SetBackdrop(nil) end   -- both off, or no skin: no backdrop of ours
    local spec = { bgFile = r and WHITE or nil }
    if er then spec.edgeFile, spec.edgeSize = barEdge(f) end
    f:SetBackdrop(spec)
    if r then f:SetBackdropColor(r, g, b, a) end
    if er then f:SetBackdropBorderColor(er, eg, eb, ea) end
end

--- The bar's backdrop on `f` (the bar and its flyout), as the Look tab's rows say: the fill in
--- bar.backdropColor (the skin's bar.bg on FROM_SKIN) while bar.backdrop, the edge in bar.borderColor
--- (the skin's bar.border) while bar.border, at bar.borderSize (0: the skin's bar border), repainted
--- after a skin switch, so a custom color survives it. `f` is a BackdropTemplate frame of ours.
--- @param f table
function SL.Backdrop(f)
    if type(f) == "table" and type(f.SetBackdrop) == "function" then NS.SkinPaint(f, paintBackdrop) end
end

-- ── the tooltip ─────────────────────────────────────────────────────────────────────────────

-- How many more of `itemID` the shopping list still needs, or nil.
local function shoppingNeed(itemID)
    for _, e in ipairs(NS.Shopping:List()) do
        if e.itemID == itemID and (tonumber(e.n) or 0) > 0 then return e.n end
    end
end

--- The two lines an item slot adds after the game's item tooltip (the window redo's spec 6): the
--- shopping list's unmet need ("Shopping list: need N more"), else what is held, in the title token,
--- then one hint line in the hint token, kept to one line (wrap = false).
--- @param slot table { itemID, n }
--- @return table lines
function SL.TooltipExtras(slot)
    local need = shoppingNeed(slot.itemID)
    local first = need and L["Shopping list: need %d more"]:format(need) or L["Held: %d"]:format(slot.n or 0)
    return { { left = first, token = "gtip.title" },
             { left = L["Click: Mats tree · Shift-click: link · Alt-click: hide"], token = "gtip.muted", wrap = false } }
end

-- What a slot's tooltip opens beside: the whole bar, or the bar and its open flyout (main first)
-- for a slot inside the flyout, so it covers no neighboring slot.
local function tipGroup(b)
    local frame = NS.MatsBar.Frame()
    local fly = NS.MatsBarBar.Flyout()
    if fly and fly:IsShown() and b:GetParent() == fly then return { frame, fly } end
    return frame
end

local function showTip(b)
    local i = info[b]
    if not (i and i.kind == "item") then return end
    hovered = b
    NS.Tooltip.ShowItem(b, i.itemID, function() return SL.TooltipExtras(i) end, tipGroup(b))
end

--- Refill the hovered slot's tooltip (after a repaint, or its item's data arrived), or drop it when
--- the slot left the screen or holds no item now.
function SL.Refill()
    local b = hovered
    if not b then return end
    local i = info[b]
    if b:IsVisible() and i and i.kind == "item" then return showTip(b) end
    hovered = nil
    NS.Tooltip.HideItem(b)
end

-- ── the scripts ─────────────────────────────────────────────────────────────────────────────

-- A category button hovered: in hover mode its flyout opens, out of combat only. Answers whether the
-- hover holds the flyout open; in combat a category other than the open one does not, so the open
-- flyout closes after its grace rather than stay up under a button it does not belong to.
local function hoverCat(self, cat)
    if NS.GetSetting("bar.flyout") == "click" then return true end
    if not Compat.InCombatLockdown() then
        NS.MatsBarBar.Open(self, cat)
        return true
    end
    return NS.MatsBarBar.OpenKey() == cat.key
end

local function onEnter(self)
    local i = info[self]
    if not i or NS.IsStoodDown() then return end
    if i.kind ~= "cat" then
        showTip(self)
    elseif not hoverCat(self, i.cat) then
        return
    end
    NS.MatsBarBar.Hover(self, true)
end

local function onLeave(self)
    if hovered == self then hovered = nil end
    NS.Tooltip.HideItem(self)
    NS.MatsBarBar.Hover(self, false)
end

-- Left clicks only: the plan defines plain, Shift and Alt left clicks; any other button does nothing.
local function onClick(self, button)
    local i = info[self]
    if button ~= "LeftButton" or not i or NS.IsStoodDown() then return end
    local alt, shift = Compat.Modifiers()
    if i.kind == "cat" and not (alt or shift) and NS.GetSetting("bar.flyout") == "click" then
        return NS.MatsBarBar.Toggle(self, i.cat)
    end
    NS.MatsBar.ClickItem(i.itemID, alt, shift)
end

-- ── the slot's look ─────────────────────────────────────────────────────────────────────────

-- The color of a slot's own edge under bar.slotBorder, or nil for the skin's (the library's HUD
-- edge alone): the item's quality color, or its category's accent.
local function edgeOf(i)
    local mode = NS.GetSetting("bar.slotBorder")
    if mode == "quality" then
        local r, g, b = Compat.QualityColor(Compat.ItemQuality(i.itemID))
        if r then return r, g, b, 1 end
    elseif mode == "category" and catKey(i) then
        local r, g, b, a = NS.Skin.Color(SL.AccentToken(catKey(i)))
        if r then return r, g, b, a or 1 end
    end
    return nil
end

-- The slot's own edge, one physical pixel over the library's, shown in its quality or category color.
local function paintEdge(b)
    local i = info[b]
    local r, g, bl, a
    if i then r, g, bl, a = edgeOf(i) end
    if not r then
        edgeColor[b] = nil
        return b.edge:Hide()
    end
    b.edge:SetBackdrop({ edgeFile = WHITE, edgeSize = pixels(b.edge, 1) })
    b.edge:SetBackdropBorderColor(r, g, bl, a)
    b.edge:Show()
    edgeColor[b] = { r, g, bl, a }
end

-- The slot's strings in the HUD face, the label at bar.labelSize in its color, and its edge (re-run
-- after a skin switch: NS.SkinPaint).
local function paintSlot(b)
    hudFont(b.count, BAR.COUNT_SIZE, hudText)
    hudFont(b.label, labelSize(), labelColor(catKey(info[b])))
    paintEdge(b)
end

--- The color of slot `b`'s own edge (r, g, b, a), or nil while it wears the skin's HUD edge alone.
function SL.EdgeColor(b)
    local c = edgeColor[b]
    if c then return c[1], c[2], c[3], c[4] end
end

-- Where the count sits for bar.countPoint, inset 2 px from the icon's edges.
local COUNT_INSET = {
    BOTTOMRIGHT = { -2, 2 }, BOTTOMLEFT = { 2, 2 }, TOPRIGHT = { -2, -2 }, TOPLEFT = { 2, -2 }, CENTER = { 0, 0 },
}

local function placeStrings(b, look)
    local point = COUNT_INSET[look.countPoint] and look.countPoint or "BOTTOMRIGHT"
    local inset = COUNT_INSET[point]
    b.count:ClearAllPoints()
    b.count:SetPoint(point, b, point, inset[1], inset[2])
    b.label:ClearAllPoints()
    if look.labelAbove then
        b.label:SetPoint("BOTTOM", b, "TOP", 0, 1)
    else
        b.label:SetPoint("TOP", b, "BOTTOM", 0, -1)
    end
end

-- ── the slot ────────────────────────────────────────────────────────────────────────────────

--- A slot button on `parent`: the icon with its black edge, the count at its bottom right and a label
--- under it in the HUD face (both on an overlay over the edge), and the three scripts. Plain, never a
--- secure template.
--- @param parent table
--- @return table button
function SL.New(parent)
    local b = CreateFrame("Button", nil, parent)
    b:RegisterForClicks("LeftButtonUp")
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints(b)
    -- the library's HUD edge with no zoom of its own: SL.Paint sets bar.iconZoom, which may loosen
    NS.Skin.IconBorder(b.icon, { hud = true, zoom = false })
    -- the strings' overlay: SLOT_TEXT levels over the slot, above the edge's holder (one level over)
    local overlay = CreateFrame("Frame", nil, b)
    overlay:SetAllPoints(b)
    overlay:SetFrameLevel((tonumber(b:GetFrameLevel()) or 0) + C.LAYERS.LEVEL.SLOT_TEXT)
    overlay:EnableMouse(false)
    b.count = overlay:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    b.count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
    b.count:SetJustifyH("RIGHT")
    b.label = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    b.label:SetPoint("TOP", b, "BOTTOM", 0, -1)
    -- the slot's own edge (bar.slotBorder quality or category): a child of the overlay, so it sits
    -- over the library's edge holder (one level over the slot) and its 1 px stays clear of the count
    b.edge = CreateFrame("Frame", nil, overlay, "BackdropTemplate")
    b.edge:SetAllPoints(b)
    b.edge:EnableMouse(false)
    b.edge:Hide()
    NS.SkinPaint(b, paintSlot)
    b:SetScript("OnEnter", onEnter)
    b:SetScript("OnLeave", onLeave)
    b:SetScript("OnClick", onClick)
    return b
end

--- Paint one slot: `itemID`'s icon, square at look.size and zoomed by look.zoom, `n` when look.counts
--- at look.countPoint, no label (the bar layout writes a category's) on its side, its edge and label
--- color, and what a click on it acts on (`slot`: kind "cat" or "item", itemID, n, cat).
function SL.Paint(b, itemID, n, look, slot)
    b:SetSize(look.size, look.size)
    b.icon:SetTexture((NS.MatsBar.ItemLook(itemID)))
    local z = look.zoom or 0
    b.icon:SetTexCoord(z, 1 - z, z, 1 - z)
    b.count:SetText(look.counts and tostring(n) or "")
    b.label:SetText("")
    placeStrings(b, look)
    info[b] = slot
    paintSlot(b)
end

--- What a slot shows and acts on ({ kind, itemID, n, cat }), nil for a button never painted.
--- @return table|nil
function SL.Info(b) return info[b] end

-- ── wiring ──────────────────────────────────────────────────────────────────────────────────

-- An item's data arrived: refill the hovered slot's tooltip when it shows that item (SL.Refill drops
-- it when the slot is no longer on screen).
NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "GET_ITEM_INFO_RECEIVED", "OnMatsBarSlotItemInfo" }

function NS.addon:OnMatsBarSlotItemInfo(_, itemID, success)
    local i = hovered and info[hovered]
    if success == false or not i or i.itemID ~= itemID or NS.IsStoodDown() then return end
    SL.Refill()
end

NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() hovered = nil end
