local addonName, NS = ...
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
-- the library's edge takes no zoom of its own, so the zoom loosens too) and the edge and background
-- (THE SLOT LOOK). S.HudFont is not recorded, so the faces and colors are painted through NS.SkinPaint,
-- which repaints them after a skin switch. The count and the label sit on an overlay child frame
-- (C.LAYERS.LEVEL.SLOT_TEXT over the slot), above the icon edge's holder (one level over) and our own
-- edge (SLOT_EDGE), as ConsumableMaster's MacroBarButton does, so no edge cuts the count's outline. The backdrop is bar.bg with a
-- bar.border edge (each color through its `<color>FromSkin` companion, skinning-§6) in the border
-- S.BarBorder answers (a real style through LibSharedMedia at its size, as ConsumableMaster's
-- BB.BarEdge reads it; one flat physical pixel under None; a set thickness flat). The flyout wears
-- the same backdrop unless bar.flyOwnLook gives it its own (ML-03): then the bar.flyBackdrop* and
-- bar.flyBorder* rows, a mirror of the bar's, are read in their place through the same paint, so the
-- two looks can never drift apart in how they resolve. A repaint sets a font or a backdrop only when
-- what it would set changed; a skin switch sets everything again.
--
-- THE TOOLTIP (owner ruling 8): an item slot shows the game's item tooltip (NS.Tooltip.ShowItem),
-- beside the whole bar, or beside the bar and its open flyout for a flyout slot, with no TradeCraft
-- block (the window redo's spec 6) and two lines after it (SL.TooltipExtras). A category button shows no tooltip: hovering it
-- opens its flyout, out of combat only; in combat a hover on another category than the open one does
-- not hold that flyout, which closes after its grace as if the pointer had left. An uncached item
-- refills its tooltip on GET_ITEM_INFO_RECEIVED while its slot is still hovered and on screen, and a
-- repaint of the bar refills the hovered slot's.
--
-- THE MENUS (the window redo's R6, spec 9 and 10), a right-click through LibKa0s-Widgets' ContextMenu
-- at the pointer (SL.MenuRows): an item slot offers Move to category (a submenu of every category in
-- the bar's order, the player's own among them, the current one ticked), Always show (ticked while
-- on), Never show (as Alt+click) and Open the shopping list; a category button offers Open the
-- shopping list and Mats bar settings. Every pick but the last writes profile data or opens a window
-- of ours, so the menu works in combat; Mats bar settings is disabled in combat (the settings panel
-- is the client's). Without the library the degraded ContextMenu answers nil and a right-click does
-- nothing. A grayed slot (an Always show item none of is held, count 0) is desaturated.
--
-- THE ACCOUNT TOTAL (MA-04, docs/superpowers/specs/2026-12-24-matsbar-account-design.md, mockup
-- variant A): in the account mode a slot carries a second number, the total over the ticked
-- locations, on the same overlay, under "auto" in the corner mirrored vertically from bar.countPoint
-- (bottom right -> top right, top left -> bottom left; a centered count puts it along the top edge),
-- so the two never overlap wherever the count moves (the default is now THE STACK, below). It shows
-- while Show counts is on and the model gave a total (none outside the account mode, none for a
-- grayed mat). A mat held only elsewhere (none in the bags, some in the total) is "away": its icon is
-- darkened by a vertex shade and, with bar.awayGray on, its 0 is gray (the owner token tc.matsAway),
-- never desaturated, because desaturation already says "none held anywhere" (an Always show mat), and
-- a skin switch repaints the away gray with the count.
--
-- THE STACK (MS-01, docs/superpowers/specs/2026-12-24-matsbar-stack-design.md): bar.totalPoint
-- "stack", the default, hangs the total under the count as "/N" in the count's corner. At a bottom
-- corner the total takes the corner (moved by the count's nudge plus its own) and the count sits on
-- it (offset back by the total's nudge, so the count stays where its nudge put it); at a top corner
-- or the center the count takes its place and the total hangs under it, off by its own nudge. With
-- no total drawn the count sits in its corner alone, and a recount that brings one back or takes it
-- away places the pair again. A 0 held only elsewhere is gray only while bar.awayGray is on (off by
-- default); the icon's away shade stays either way.
--
-- THE COUNTERS' LOOK (ML-01, docs/superpowers/specs/2026-12-24-matsbar-look-design.md): each number
-- has its own Font block on the Look tab (bar.count* and bar.total*, O.FontGroup's leaves) and its own
-- place (bar.countX and countY on the count's corner; bar.totalPoint, "auto" for the mirrored corner
-- or a fixed point, with bar.totalX and totalY). The face is the skin's HUD font while
-- <prefix>FontFromSkin is on (or the pick is unknown to LibSharedMedia), and then the size scales with
-- the skin's HUD size; a picked face draws the size as set. The color resolves class, skin (hud.text),
-- swatch through NS.FollowColor, so at defaults both numbers draw in the count's hud.text: the gold
-- token the total once wore (tc.matsTotal) is retired. The two looks are resolved ONCE per settings
-- pass (counterLook, cached in `looks` until SL.Restyle drops it), each with a key; a slot sets a face
-- only when its key moved since its last paint, so a repaint or a recount sets none (PF-TC-01). A skin
-- switch resolves them again for each painted slot: NS.SkinRepaint walks its targets in no set order
-- and owns no "pass begins" hook, so each slot drops the cache before it paints, which is the only way
-- none paints with the old skin's colors. A switch is rare and the player's own act, never a hot path.
--
-- THE SLOT LOOK (ML-02, the same spec): every slot, category button, flyout slot or grid slot, wears
-- the Look tab's Slots block. The library's HUD edge (S.IconBorder, 1 px in icon.border) stays the
-- base, and an edge of ours (b.edge, SLOT_EDGE over the slot: over the library's holder, under the
-- counters' overlay) draws only where the block
-- asks for something else: a style other than Solid, a thickness other than the skin's 1 px, a color
-- other than the skin's (Use class color on, Use the skin's color off), or bar.slotBorder naming the
-- item's quality or the category's accent, which win the color while the block keeps the style and
-- thickness. At defaults nothing of ours draws, so a fresh profile looks exactly as before. Style None
-- draws no edge of ours whatever the color source; the library's HUD edge stays, because it is the
-- library's recorded paint and a host cannot take it back without fighting every skin replay. The
-- edge's color resolves class, skin (icon.border, the library edge's own token), swatch through
-- NS.FollowColor; the style and size are the skin's icon border family while Use the skin's border is
-- on (S.Resolve of icon.borderStyle and icon.borderSize), else the stored pair, 0 thickness being the
-- skin's size. A real style comes through LibSharedMedia at its size, any other is flat in physical
-- pixels, as the bar's edge is. The background (b.bg, behind the icon) is the block's color pair, its
-- skin rung the owner token tc.matsSlotBg, clear in every skin, so it shows only once the player gives
-- it a color, where the icon's art is transparent. The look is resolved once per
-- settings pass (slotCache, dropped with the counters' looks), SetBackdrop runs only when the edge's
-- file or size moved and the fill only when its color moved; a skin switch sets both again.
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
local bgColor = setmetatable({}, { __mode = "k" })     -- button -> { r, g, b, a } of its background, while shown
local hovered                                      -- the item slot whose tooltip is up, nil when none

-- ── the look ────────────────────────────────────────────────────────────────────────────────

local function hudFont(fs, size, color)
    local S = NS.Skin
    S.HudFont(fs, { size = S.HudFontSize(size, true), flags = S.FROM_SKIN, shadowFromSkin = true })
    local r, g, b, a = color()
    if r then fs:SetTextColor(r, g, b, a) end
end

local function hudLabel() return NS.Skin.HudLabelColor() end

local function labelSize() return tonumber(NS.GetSetting("bar.labelSize")) or BAR.LABEL_SIZE end

local function running() return not NS.IsStoodDown() end

-- The shorter names of the longer categories (bar.labelText "short"); the rest keep their name.
local SHORT = { Elemental = L["Elem."], Enchant = L["Ench."], Leather = L["Leath."] }

--- A category's label as bar.labelText asks: its name, or its short name (a category of the
--- player's own keeps its name).
--- @param key string a C.CATEGORIES key or a custom category's
--- @return string
function SL.CategoryLabel(key)
    if NS.GetSetting("bar.labelText") == "short" and SHORT[key] then return SHORT[key] end
    return NS.MatsBarItems.Label(key)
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

-- The libraries the bar's edge reads, when present: LibSharedMedia for a real style's file and
-- LibKa0s-Core's PixelSize to snap a flat edge to physical pixels.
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

-- ── the counters' look (THE COUNTERS' LOOK) ─────────────────────────────────────────────────

-- The skin rung of a counter's color: hud.text, whatever token the ladder names.
local function hudReader() return NS.Skin.HudTextColor() end

-- A picked face's file through LibSharedMedia, nil while the block follows the skin's font or the
-- pick is unknown (the skin's face draws then).
local function pickedFace(prefix)
    if NS.GetSetting(prefix .. "FontFromSkin") ~= false then return nil end
    local key = NS.GetSetting(prefix .. "Font")
    local LSM = lib("LibSharedMedia-3.0")
    local file = LSM and type(key) == "string" and LSM:Fetch("font", key, true)
    return type(file) == "string" and file or nil
end

-- One counter's resolved look from its Font block at `prefix` ("bar.count", "bar.total"): the opts
-- S.HudFont takes, its color and a key naming both (two looks with one key draw alike).
local function counterLook(prefix, size)
    local face = pickedFace(prefix)
    local opts = {
        face = face, size = NS.Skin.HudFontSize(tonumber(NS.GetSetting(prefix .. "FontSize")) or size, face == nil),
        flags = NS.GetSetting(prefix .. "FontFlags"), shadow = NS.GetSetting(prefix .. "FontShadow") == true,
        shadowFromSkin = NS.GetSetting(prefix .. "FontShadowFromSkin") ~= false,
    }
    local r, g, b, a = NS.FollowColor(NS.GetSetting(prefix .. "FontColor"),
        NS.GetSetting(prefix .. "UseClassColorFont") == true, nil,
        NS.GetSetting(prefix .. "FontColorFromSkin") ~= false, hudReader, "hud.text")
    local key = ("%s|%s|%s|%s|%s|%s,%s,%s,%s"):format(tostring(face), opts.size, tostring(opts.flags),
        tostring(opts.shadow), tostring(opts.shadowFromSkin), tostring(r), tostring(g), tostring(b), tostring(a))
    return { opts = opts, r = r, g = g, b = b, a = a, key = key }
end

local function nudge(path) return math.floor(tonumber(NS.GetSetting(path)) or 0) end

local looks   -- { count, total, countX, countY, totalPoint, stack, totalX, totalY, placeKey, awayGray }, nil: again
local slotCache   -- the shared slot look (THE SLOT LOOK), nil: resolve again

-- Both counters' looks and places, resolved once until SL.Restyle (a settings pass) or a skin
-- repaint drops them.
local function counterLooks()
    if looks then return looks end
    local tp = NS.GetSetting("bar.totalPoint")
    looks = {
        count = counterLook("bar.count", BAR.COUNT_SIZE), total = counterLook("bar.total", BAR.TOTAL_SIZE),
        countX = nudge("bar.countX"), countY = nudge("bar.countY"),
        totalPoint = type(tp) == "string" and tp ~= "auto" and tp ~= "stack" and tp or nil,
        stack = tp == "stack",
        totalX = nudge("bar.totalX"), totalY = nudge("bar.totalY"),
        awayGray = NS.GetSetting("bar.awayGray") == true,
    }
    looks.placeKey = ("%s|%d|%d"):format(tostring(looks.totalPoint), looks.totalX, looks.totalY)
    return looks
end

--- Drop the counters' resolved looks, so the next paint reads the settings again: every settings pass
--- (NS.MatsBar.ApplySettings) runs it. A slot still sets a face only when its look's key moved.
function SL.Restyle() looks, slotCache = nil, nil end

-- A counter's face, size, flags, shadow and color on `fs`, as `look` resolved them.
local function wearCounter(fs, look)
    NS.Skin.HudFont(fs, look.opts)
    if look.r then fs:SetTextColor(look.r, look.g, look.b, look.a) end
end

-- The rows a backdrop reads: the bar's, or the flyout's own (ML-03). Each names the fill's toggle and
-- the edge's toggle; the color rows are `<toggle>Color` with its ClassColor and FromSkin companions,
-- and the thickness `<edge>Size`, so the flyout's block is the bar's paths with a "fly" in front and
-- one paint serves both.
local BAR_ROWS = { fill = "bar.backdrop", edge = "bar.border" }
local FLY_ROWS = { fill = "bar.flyBackdrop", edge = "bar.flyBorder" }

local flyouts = setmetatable({}, { __mode = "k" })   -- frames painted as the flyout (SL.FlyoutBackdrop)

-- The rows `f` reads now: the flyout's own while it is a flyout and bar.flyOwnLook is on, else the
-- bar's, so with the switch off the flyout resolves exactly as the bar does (Review Focus 5).
local function rowsFor(f)
    if flyouts[f] and NS.GetSetting("bar.flyOwnLook") == true then return FLY_ROWS end
    return BAR_ROWS
end

-- The bar border as S.BarBorder answers it (skinning-§6: style, show and size through the reader,
-- never the stored toggle ahead of it): a thickness of 0 follows the skin's border, and a skin with a
-- real style draws it whatever Show bar border says; under None, or at a set thickness, the stored toggle
-- and thickness. Read from `rows` (the bar's or the flyout's own). Answers show, then the edge file
-- and size to draw.
local function borderSpec(f, rows)
    local set = tonumber(NS.GetSetting(rows.edge .. "Size")) or 0
    local show = NS.GetSetting(rows.edge) == true
    local S = NS.Skin
    local style, size = nil, set > 0 and set or 1
    if type(S.BarBorder) == "function" then
        local st, sh, n = S.BarBorder(nil, show, size, set == 0)
        style, show, size = st, sh == true, math.max(1, tonumber(n) or size)
    end
    local file = styleFile(style)
    if file then return show, file, size end
    return show, WHITE, pixels(f, size)
end

--- True while a skin's real border style wins over Show bar border (or, with `fly`, over the flyout's own
--- Show flyout border): its thickness is 0 (the skin's) and the skin states a style other than None (the
--- settings page dims the toggle and shows it ticked).
--- @param fly boolean|nil the flyout's own rows (ML-03), not the bar's
--- @return boolean
function SL.SkinBorderWins(fly)
    if (tonumber(NS.GetSetting((fly and FLY_ROWS or BAR_ROWS).edge .. "Size")) or 0) ~= 0 then return false end
    local S = NS.Skin
    if type(S.BarBorder) ~= "function" then return false end
    local style, show = S.BarBorder(nil, false, 1, true)
    return show == true and style ~= nil and style ~= "None"
end

--- How far in the bar's own edge reaches, in pixels: 0 with no edge, a flat edge's thickness, a few
--- pixels of a real style's art (its line is thinner than its tile). The header sits inside it.
--- @return number
function SL.EdgeInset()
    local show, file, size = borderSpec(NS.MatsBar.Frame(), BAR_ROWS)
    if not show then return 0 end
    return file == WHITE and size or math.min(math.floor(size / 4), 4)
end

-- The skin rung's reader for NS.FollowColor: the skin's color for `token`, nil where it has none.
local function skinColor(token) return NS.Skin.Color(token) end

-- A color row's color (bar.backdropColor, bar.borderColor), in options-ui-§17's order through the
-- library's one ladder (NS.FollowColor): the player's class color while `<path>ClassColor` is on and
-- the class resolved, the stored alpha kept (LibKa0s#135 S-2); else the skin's `token` while its
-- `<path>FromSkin` companion is on (skinning-§6); else, and with no skin to read (a degraded facade),
-- the stored { r, g, b, a } (or the keyed shape). The bar is no unit's, so the class is the player's.
local function rowColor(path, token)
    local r, g, b, a = NS.FollowColor(NS.GetSetting(path), NS.GetSetting(path .. "ClassColor") == true, nil,
        NS.GetSetting(path .. "FromSkin") ~= false, skinColor, token)
    return r, g, b, a
end

local applied = setmetatable({}, { __mode = "k" })   -- frame -> the backdrop spec's key, as last set

-- The backdrop's shape for the fill and edge flags: what SetBackdrop takes, nil for neither.
local function backdropShape(fill, show, file, size)
    if not fill and not show then return nil end
    local spec = { bgFile = fill and WHITE or nil }
    if show then spec.edgeFile, spec.edgeSize = file, size end
    return spec
end

local function paintBackdrop(f)
    local rows = rowsFor(f)
    local fill = NS.GetSetting(rows.fill) == true
    local show, file, size = borderSpec(f, rows)
    local key = (fill and "fill" or "") .. "|" .. (show and (file .. ":" .. size) or "")
    if applied[f] ~= key then   -- SetBackdrop only when the shape changed; the colors are set each time
        f:SetBackdrop(backdropShape(fill, show, file, size))
        applied[f] = key
    end
    if fill then f:SetBackdropColor(rowColor(rows.fill .. "Color", "bar.bg")) end
    if show then f:SetBackdropBorderColor(rowColor(rows.edge .. "Color", "bar.border")) end
end

-- After a skin switch the shape is set again whatever the key says (the skin's paint may have reset it).
local function repaintBackdrop(f)
    applied[f] = nil
    paintBackdrop(f)
end

local registered = setmetatable({}, { __mode = "k" })   -- frames whose skin repaint is recorded

--- The bar's backdrop on `f` (the bar and its flyout), as the Look tab's rows say: the fill in
--- bar.backdropColor (the skin's bar.bg while bar.backdropColorFromSkin) while bar.backdrop, the edge
--- S.BarBorder answers in bar.borderColor (the skin's bar.border while bar.borderColorFromSkin),
--- repainted after a skin switch, so a custom color survives it. SetBackdrop runs only when the shape
--- changed. `f` is a BackdropTemplate frame of ours.
--- @param f table
function SL.Backdrop(f)
    if type(f) ~= "table" or type(f.SetBackdrop) ~= "function" then return end
    if not registered[f] then
        registered[f] = true
        return NS.SkinPaint(f, repaintBackdrop)
    end
    paintBackdrop(f)
end

--- The flyout's backdrop on `f`: the bar's (SL.Backdrop) while bar.flyOwnLook is off, else its own
--- bar.flyBackdrop* and bar.flyBorder* rows, in the same skin tokens (bar.bg, bar.border) and through
--- the same paint, repainted after a skin switch. `f` is the flyout's BackdropTemplate frame.
--- @param f table
function SL.FlyoutBackdrop(f)
    if type(f) ~= "table" then return end
    flyouts[f] = true
    SL.Backdrop(f)
end

-- ── the shared slot look (THE SLOT LOOK) ────────────────────────────────────────────────────

local SLOT_BG = "tc.matsSlotBg"

-- The edge's style and size as the Border block states them: the skin's icon border family while
-- Use the skin's border is on, else the stored pair, a thickness of 0 being the skin's size.
local function slotEdgeShape()
    local S = NS.Skin
    local follow = NS.GetSetting("bar.slotBorderStyleFromSkin") ~= false
    local style = S.Resolve("icon.borderStyle", NS.GetSetting("bar.slotBorderStyle"), follow)
    local skinSize = tonumber(S.Resolve("icon.borderSize", nil, true)) or 1
    local set = tonumber(NS.GetSetting("bar.slotBorderSize")) or 0
    local size = (not follow and set > 0) and set or skinSize
    return type(style) == "string" and style or "Solid", math.max(1, math.floor(size))
end

-- The whole slot look, resolved from the rows: the edge (none, plain: the library's HUD edge alone
-- draws it, the file for a real style, the size, the color) and the background's color, nil while clear.
local function resolveSlotLook()
    local style, size = slotEdgeShape()
    local classOn = NS.GetSetting("bar.slotUseClassColorBorder") == true
    local colorSkin = NS.GetSetting("bar.slotBorderColorFromSkin") ~= false
    local r, g, b, a = NS.FollowColor(NS.GetSetting("bar.slotBorderColor"), classOn, nil, colorSkin,
        skinColor, "icon.border")
    local file = styleFile(style)
    local br, bg, bb, ba = rowColor("bar.slotBg", SLOT_BG)
    return {
        none = style == "None", file = file, size = size, r = r, g = g, b = b, a = a or 1,
        plain = file == nil and size == 1 and not classOn and colorSkin,
        bg = (br and (tonumber(ba) or 1) > 0) and { br, bg, bb, ba or 1 } or nil,
    }
end

local function slotLook()
    if not slotCache then slotCache = resolveSlotLook() end
    return slotCache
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
             { left = L["Click: where it's used · Shift-click: link · Alt-click: hide · Right-click: menu"], token = "gtip.muted", wrap = false } }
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

-- ── the menus ───────────────────────────────────────────────────────────────────────────────

local function shopRow()
    return { value = "shop", label = L["Open the shopping list"],
             onClick = function() if running() then NS.ShoppingWindow.Toggle() end end }
end

-- Mats bar settings: the client's settings panel, so not in combat.
-- Disabled while in combat, read each time the menu asks, so a menu open across combat's edge follows it.
local function settingsRow()
    return { value = "settings", label = L["Mats bar settings"],
             disabled = function() return Compat.InCombatLockdown() end,
             tooltip = L["The settings open out of combat."],
             onClick = function()
                 if running() and not Compat.InCombatLockdown() then NS.OpenOptionsPanel("bar") end
             end }
end

-- Move to category's submenu: every category in the bar's order, the item's own ticked.
local function moveRows(itemID)
    local MI = NS.MatsBarItems
    local current, rows = MI.CategoryOf(itemID), {}
    for _, key in ipairs(NS.MatsBar.Order()) do
        rows[#rows + 1] = { value = key, label = MI.Label(key), radio = true, selected = key == current,
                            onClick = function() if running() then MI.SetCategory(itemID, key) end end }
    end
    return rows
end

--- The right-click menu's rows for a slot's `slot` info (LibKa0s-Widgets' ContextMenu rows, each
--- with a `value` key): move · always · never · shop for an item slot, shop · settings for a category
--- button.
--- @param slot table { kind, itemID, n, cat }
--- @return table
function SL.MenuRows(slot)
    if slot.kind == "cat" then return { shopRow(), settingsRow() } end
    local MI, id = NS.MatsBarItems, slot.itemID
    return {
        { value = "move", label = L["Move to category"], submenu = moveRows(id) },
        { value = "always", label = L["Always show"], selected = MI.IsAlways(id),
          onClick = function() if running() then MI.SetAlways(id, not MI.IsAlways(id)) end end },
        { value = "never", label = L["Never show"],
          onClick = function() if running() then NS.MatsBar.ClickItem(id, true, false) end end },
        shopRow(),
    }
end

-- A right-click: the menu at the pointer, on the slot. The flyout stays as it is.
local function openMenu(self)
    local i = info[self]
    if not i or NS.IsStoodDown() then return end
    NS.Widgets.ContextMenu(self, SL.MenuRows(i), { owner = addonName, cursor = true })
end

-- A left click (plain, Shift, Alt: the plan's three) acts; a right-click opens the menu; any other
-- button does nothing.
local function onClick(self, button)
    if button == "RightButton" then return openMenu(self) end
    local i = info[self]
    if button ~= "LeftButton" or not i or NS.IsStoodDown() then return end
    local alt, shift = Compat.Modifiers()
    if i.kind == "cat" and not (alt or shift) and NS.GetSetting("bar.flyout") == "click" then
        return NS.MatsBarBar.Toggle(self, i.cat)
    end
    NS.MatsBar.ClickItem(i.itemID, alt, shift)
end

-- ── the slot's look ─────────────────────────────────────────────────────────────────────────

-- The color of a slot's own edge (THE SLOT LOOK), or nil while the library's HUD edge alone draws
-- it: none under style None; the item's quality color or its category's accent under bar.slotBorder
-- "quality" or "category"; else the block's color, unless the look is the library's own (plain).
local function edgeOf(i, sl)
    if sl.none then return nil end
    local mode = NS.GetSetting("bar.slotBorder")
    if mode == "quality" then
        local r, g, b = Compat.QualityColor(Compat.ItemQuality(i.itemID))
        if r then return r, g, b, 1 end
    elseif mode == "category" and catKey(i) then
        local r, g, b, a = NS.Skin.Color(SL.AccentToken(catKey(i)))
        if r then return r, g, b, a or 1 end
    end
    if sl.plain or sl.r == nil then return nil end
    return sl.r, sl.g, sl.b, sl.a
end

local slotStyle = setmetatable({}, { __mode = "k" })   -- slot -> what its paint last applied
local awayOf = setmetatable({}, { __mode = "k" })      -- slot -> true while it shows a mat held only elsewhere
local shaded = setmetatable({}, { __mode = "k" })      -- slot -> true while its icon wears the away shade
local sizeOf = setmetatable({}, { __mode = "k" })      -- slot -> its square's side, as SL.Paint last set it

-- The away look (THE ACCOUNT TOTAL): the icon darkened by AWAY_SHADE and, with bar.awayGray on (THE
-- STACK), the count gray while away, else full brightness and the count in its own color (its Font
-- block's, THE COUNTERS' LOOK);
-- desaturated only when none is held anywhere. The shade is set only when it changed (it stays on the
-- texture through SetTexture and a skin switch), the count's color only when the away state differs
-- from what the count wears (`st.away`; the count's face sets its own color, so false after it), so a
-- bar outside the account mode pays for neither.
local function paintShade(b, st, n)
    local away = awayOf[b] == true
    b.icon:SetDesaturated((tonumber(n) or 0) <= 0 and not away)
    if (shaded[b] == true) ~= away then
        shaded[b] = away or nil
        local v = away and BAR.AWAY_SHADE or 1
        b.icon:SetVertexColor(v, v, v)
    end
    local gray = away and counterLooks().awayGray
    if st.away == gray then return end
    st.away = gray
    if gray then
        local r, g, bl, a = NS.Skin.Color(BAR.AWAY_TEXT)
        if r then b.count:SetTextColor(r, g, bl, a) end
    else
        local look = counterLooks().count
        if look.r then b.count:SetTextColor(look.r, look.g, look.b, look.a) end
    end
end

-- The account total's face, set the first time the slot shows a total after its last skin paint, or
-- when its look moved: a bar outside the account mode never pays for a face it never shows.
local function paintTotalFace(b, st)
    if (b.total:GetText() or "") == "" then return end
    local look = counterLooks().total
    if st.total == look.key then return end
    wearCounter(b.total, look)
    st.total = look.key
end

-- The slot's own edge over the library's, in the look's style, size and color (THE SLOT LOOK): a
-- real style's file at its size, else flat in physical pixels. SetBackdrop runs only when the edge
-- first shows or its file or size changed.
local function paintEdge(b, st, sl)
    local i = info[b]
    local r, g, bl, a
    if i then r, g, bl, a = edgeOf(i, sl) end
    if not r then
        edgeColor[b], st.edge = nil, nil
        return b.edge:Hide()
    end
    local file = sl.file or WHITE
    local size = sl.file and sl.size or pixels(b.edge, sl.size)
    local key = file .. ":" .. size
    if st.edge ~= key then
        b.edge:SetBackdrop({ edgeFile = file, edgeSize = size })
        st.edge = key
    end
    b.edge:SetBackdropBorderColor(r, g, bl, a)
    b.edge:Show()
    edgeColor[b] = { r, g, bl, a }
end

-- How far a fill insets the icon (ML-05): BAR.BG_INSET physical pixels past our own edge while it
-- draws (st.edge set), so the frame is never covered, and at most a quarter of the slot, so a thick
-- edge on a small icon never squeezes it away. 0 while clear: the icon fills its slot.
local function bgInset(b, st, sl)
    if not sl.bg then return 0 end
    local n = BAR.BG_INSET + (st.edge and sl.size or 0)
    local inset = pixels(b, n)
    local side = sizeOf[b] or 0
    if side > 0 then inset = math.min(inset, math.floor(side / 4)) end
    return inset
end

-- The icon on its whole slot, or inset `n` on every side (a fill around it shows as a frame).
local function placeIcon(b, n)
    b.icon:ClearAllPoints()
    if n <= 0 then return b.icon:SetAllPoints(b) end
    b.icon:SetPoint("TOPLEFT", b, "TOPLEFT", n, -n)
    b.icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -n, n)
end

-- The slot's background behind the icon and the icon's inset, set only when the color, the inset or
-- the slot's size moved; hidden while clear.
local function paintBg(b, st, sl)
    local c = sl.bg
    local inset = bgInset(b, st, sl)
    local key = (c and table.concat(c, ",") or "none") .. "@" .. inset
    if st.bg == key then return end
    st.bg = key
    placeIcon(b, inset)
    if not c then
        bgColor[b] = nil
        return b.bg:Hide()
    end
    b.bg:SetColorTexture(c[1], c[2], c[3], c[4])
    b.bg:Show()
    bgColor[b] = c
end

-- The slot's strings in the HUD face, the label at bar.labelSize in its color, and its edge. A font
-- is set only when its size or color source changed since the slot's last paint.
local function paintSlot(b)
    local st = slotStyle[b] or {}
    slotStyle[b] = st
    local count = counterLooks().count
    if st.count ~= count.key then
        wearCounter(b.count, count)
        st.count, st.away = count.key, false   -- the face set the count's color: an away gray is set again
    end
    local i = info[b]
    paintShade(b, st, i and i.n)
    paintTotalFace(b, st)
    local key = catKey(info[b])
    local accent = key and NS.GetSetting("bar.accents") == true and SL.AccentToken(key) or "label"
    local want = labelSize() .. ":" .. accent
    if st.label ~= want then
        hudFont(b.label, labelSize(), labelColor(key))
        st.label = want
    end
    local sl = slotLook()
    paintEdge(b, st, sl)
    paintBg(b, st, sl)
end

-- A skin switch (NS.SkinPaint's repaint): every face, color and edge is set again, and the counters'
-- looks are resolved again (their skin rungs moved). A slot painted for the first time (SL.New's
-- SkinPaint call) has no style yet and leaves the looks alone, so a flyout's first open resolves them
-- once, not once per slot.
local function repaintSlot(b)
    if slotStyle[b] then looks, slotCache = nil, nil end
    slotStyle[b] = nil
    paintSlot(b)
end

--- The color of slot `b`'s own edge (r, g, b, a), or nil while it wears the skin's HUD edge alone.
function SL.EdgeColor(b)
    local c = edgeColor[b]
    if c then return c[1], c[2], c[3], c[4] end
end

--- The color of slot `b`'s background (r, g, b, a), or nil while it draws none.
function SL.BgColor(b)
    local c = bgColor[b]
    if c then return c[1], c[2], c[3], c[4] end
end

-- Where a counter sits at each point, inset 2 px from the icon's edges (TOP and BOTTOM are the
-- account total's places, never a count point: placeStrings checks TOTAL_POINT).
local COUNT_INSET = {
    BOTTOMRIGHT = { -2, 2 }, BOTTOMLEFT = { 2, 2 }, TOPRIGHT = { -2, -2 }, TOPLEFT = { 2, -2 }, CENTER = { 0, 0 },
    TOP = { 0, -2 }, BOTTOM = { 0, 2 },
}
-- Where the account total sits for each count point under bar.totalPoint "auto" (THE ACCOUNT TOTAL):
-- the corner mirrored vertically, the top edge for a centered count, and its text justified toward
-- its own edge.
local TOTAL_POINT = {
    BOTTOMRIGHT = "TOPRIGHT", BOTTOMLEFT = "TOPLEFT", TOPRIGHT = "BOTTOMRIGHT", TOPLEFT = "BOTTOMLEFT", CENTER = "TOP",
}
local JUSTIFY = { TOPRIGHT = "RIGHT", BOTTOMRIGHT = "RIGHT", TOPLEFT = "LEFT", BOTTOMLEFT = "LEFT", TOP = "CENTER",
    BOTTOM = "CENTER", CENTER = "CENTER" }

-- The account total's point for the count at `point` (the mirrored corner, or bar.totalPoint's fixed
-- one) with its nudge, set only when it moved since the slot's last paint (a pooled slot keeps its
-- anchor across lays).
local function placeTotal(b, point, lk)
    local st = slotStyle[b] or {}
    slotStyle[b] = st
    local tp = COUNT_INSET[lk.totalPoint] and lk.totalPoint or TOTAL_POINT[point]
    if st.totalPoint == tp and st.placeKey == lk.placeKey then return end
    st.totalPoint, st.placeKey = tp, lk.placeKey
    b.total:ClearAllPoints()
    b.total:SetPoint(tp, b, tp, COUNT_INSET[tp][1] + lk.totalX, COUNT_INSET[tp][2] + lk.totalY)
    b.total:SetJustifyH(JUSTIFY[tp])
end

-- Each count point's stack anchors (THE STACK): whether the total takes the corner (a bottom one),
-- then a line's bottom edge and top edge on the count's side: the upper line's bottom edge sits on
-- the lower line's top edge.
local STACK = {
    BOTTOMRIGHT = { true, "BOTTOMRIGHT", "TOPRIGHT" }, BOTTOMLEFT = { true, "BOTTOMLEFT", "TOPLEFT" },
    TOPRIGHT = { false, "BOTTOMRIGHT", "TOPRIGHT" }, TOPLEFT = { false, "BOTTOMLEFT", "TOPLEFT" },
    CENTER = { false, "BOTTOM", "TOP" },
}

-- The stacked pair (THE STACK) for the count at `point`: at a bottom corner with a total, the total
-- in the corner and the count on it; else the count in its place and the total under it. Set only
-- when the point, the total's presence or the resolved looks (a settings pass) moved since the slot
-- last stacked; the total's cached corner is dropped, so a switch back to a corner places it again.
local function placeStack(b, point, lk, hasTotal)
    local st = slotStyle[b] or {}
    slotStyle[b] = st
    if st.stackPoint == point and st.stacked == hasTotal and st.stackLooks == lk then return end
    st.totalPoint, st.stackPoint, st.stacked, st.stackLooks = nil, point, hasTotal, lk
    local inset, a = COUNT_INSET[point], STACK[point]
    local cx, cy = inset[1] + lk.countX, inset[2] + lk.countY
    b.count:ClearAllPoints()
    b.total:ClearAllPoints()
    b.total:SetJustifyH(JUSTIFY[point])
    if hasTotal and a[1] then
        b.total:SetPoint(point, b, point, cx + lk.totalX, cy + lk.totalY)
        b.count:SetPoint(a[2], b.total, a[3], 0 - lk.totalX, 0 - lk.totalY)
    else
        b.count:SetPoint(point, b, point, cx, cy)
        b.total:SetPoint(a[3], b.count, a[2], lk.totalX, lk.totalY)
    end
end

local function hasTotal(b) return (b.total:GetText() or "") ~= "" end

local function placeStrings(b, look)
    local point = TOTAL_POINT[look.countPoint] and look.countPoint or "BOTTOMRIGHT"
    local inset, lk = COUNT_INSET[point], counterLooks()
    if lk.stack then
        placeStack(b, point, lk, hasTotal(b))
    else
        b.count:ClearAllPoints()
        b.count:SetPoint(point, b, point, inset[1] + lk.countX, inset[2] + lk.countY)
        placeTotal(b, point, lk)
    end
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
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    -- the slot's background (THE SLOT LOOK), behind the icon, hidden until the look gives it a color
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints(b)
    b.bg:Hide()
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints(b)
    -- the library's HUD edge with no zoom of its own: SL.Paint sets bar.iconZoom, which may loosen
    NS.Skin.IconBorder(b.icon, { hud = true, zoom = false })
    -- the slot's own edge (THE SLOT LOOK): SLOT_EDGE levels over the slot, so over the library's edge
    -- holder (one level over) and covering it, and under the strings' overlay, so a thick or styled
    -- edge never cuts the count's or the total's outline in the corners
    local level = tonumber(b:GetFrameLevel()) or 0
    b.edge = CreateFrame("Frame", nil, b, "BackdropTemplate")
    b.edge:SetFrameLevel(level + C.LAYERS.LEVEL.SLOT_EDGE)
    b.edge:SetAllPoints(b)
    b.edge:EnableMouse(false)
    b.edge:Hide()
    -- the strings' overlay: SLOT_TEXT levels over the slot, above the edge's holder and our edge
    local overlay = CreateFrame("Frame", nil, b)
    overlay:SetAllPoints(b)
    overlay:SetFrameLevel(level + C.LAYERS.LEVEL.SLOT_TEXT)
    overlay:EnableMouse(false)
    b.count = overlay:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    b.count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
    b.count:SetJustifyH("RIGHT")
    -- the account total (THE ACCOUNT TOTAL), anchored and justified by SL.Paint's placeTotal in the
    -- count's mirrored corner, so nothing is set twice here
    b.total = overlay:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    b.label = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    b.label:SetPoint("TOP", b, "BOTTOM", 0, -1)
    NS.SkinPaint(b, repaintSlot)
    b:SetScript("OnEnter", onEnter)
    b:SetScript("OnLeave", onLeave)
    b:SetScript("OnClick", onClick)
    return b
end

-- The account total's text: the total while look.counts and the model gave one, else nothing.
-- Under the stack (THE STACK) it reads "/N", each "/N" built once and kept (a count's strings are
-- few; the cache is dropped past SLASH_MAX so a long session cannot grow it without bound), so a
-- repaint allocates no more than the bare number did.
local slashOf, slashes = {}, 0
local SLASH_MAX = 512
local function slashed(total)
    local text = slashOf[total]
    if text then return text end
    if slashes >= SLASH_MAX then slashOf, slashes = {}, 0 end
    text = "/" .. tostring(total)
    slashOf[total], slashes = text, slashes + 1
    return text
end

local function totalText(look, total)
    if not (look.counts and total) then return "" end
    return counterLooks().stack and slashed(total) or tostring(total)
end

--- Paint one slot: `itemID`'s icon, square at look.size and zoomed by look.zoom, `n` when look.counts
--- at look.countPoint, the account `total` (nil: none) in the mirrored corner, the away look while
--- `away`, no label (the bar layout writes a category's) on its side, its edge and label color, and
--- what a click on it acts on (`slot`: kind "cat" or "item", itemID, n, cat).
function SL.Paint(b, itemID, n, look, slot, total, away)
    b:SetSize(look.size, look.size)
    sizeOf[b] = tonumber(look.size)
    b.icon:SetTexture((NS.MatsBar.ItemLook(itemID)))
    -- the player's zoom, floored at the library's crop at draw time (R11): a stored 0..7% draws at
    -- 8%, a looser one stands, and nothing saved is rewritten
    NS.CropIcon(b.icon, NS.IconFloor(look.zoom))
    b.count:SetText(look.counts and tostring(n) or "")
    b.total:SetText(totalText(look, total))
    awayOf[b] = away == true or nil
    b.label:SetText("")
    placeStrings(b, look)
    info[b] = slot
    paintSlot(b)   -- the away look, or desaturated when none is held (an Always show item)
end

--- Write a new count `n` and account `total` into slot `b` as last painted (PF-TC-01: a bag or
--- holdings change that leaves the bar's shape alone): both numbers while look.counts, the away look
--- or the icon grayed at 0, and what a click acts on (`slot`). The icon, the size, the strings'
--- places and the edge stay as SL.Paint left them.
function SL.Recount(b, n, look, slot, total, away)
    b.count:SetText(look.counts and tostring(n) or "")
    b.total:SetText(totalText(look, total))
    awayOf[b] = away == true or nil
    info[b] = slot
    local st = slotStyle[b] or {}
    slotStyle[b] = st
    -- a total that came or went on a stack places the pair again (THE STACK)
    if counterLooks().stack and st.stacked ~= hasTotal(b) then placeStrings(b, look) end
    paintShade(b, st, n)
    paintTotalFace(b, st)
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
