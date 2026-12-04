local _, NS = ...
-- modules/TreeCardBar.lua — NS.TreeCardBar, the recipe card's skill bar (the window redo's R2, its
-- spec decision 5), drawn as the owner's reference image shows it:
--
--   * four segments, orange, yellow, green and gray, each as wide as its real range on a scale from
--     orange (no further below yellow than gray is above it) to a gray tail past gray (NS.RecipeCard.SkillBar's model), inside a 1 px edge;
--   * a light vertical marker at the player's skill;
--   * the four threshold numbers under the bar at their positions, the first from the bar's left
--     edge (open-ended, "<N", when NS.RecipeCard.SkillBar cut a learn rank of 1 short), measured so
--     none overlaps another: one that would hides, the gray number and the first kept; and "You: N"
--     under the marker on a second row;
--   * no text inside the bar.
--
-- WHY NOT LibKa0s's W.Bar: its segments are shades of one fill color up to a value, and its marker
-- labels are never drawn (v0.2.0 plan D8); four bands in four colors, full width whatever the skill,
-- with labels under them, is not a shape it draws. So the bar is plain textures on the owner's
-- tokens: the bands in `tc.diffOrange` .. `tc.diffGray`, the edge in `tc.barEdge`, the marker in
-- `tc.barMarker`, the labels in the `muted` and `body` text roles. NS.SkinPaint repaints the
-- textures after a skin switch; NS.Skin.Text replays the labels' roles. It needs no library.
--
-- LAYOUT is by the bar's own width, so it runs again on OnSizeChanged (the pane is laid out after the
-- first paint).

NS.TreeCardBar = NS.TreeCardBar or {}
local CB = NS.TreeCardBar
local L, C = NS.L, NS.Constants

-- A texture of the bar; CB.Paint gives it its token's color.
local function tex(bar, layer, sub)
    return bar:CreateTexture(nil, layer, nil, sub)
end

local function label(bar, role)
    local fs = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetWordWrap(false)
    NS.Skin.Text(fs, role)
    return fs
end

-- `token`'s color on texture `t`, its alpha kept (a translucent bar.border stays translucent).
local function color(t, token)
    local r, g, b, a = NS.SkinColor(token)
    if r then t:SetColorTexture(r, g, b, a or 1) end
end

--- Paint the bar's textures from the owner's tokens (NS.SkinPaint runs it again on a skin switch).
--- @param bar table
function CB.Paint(bar)
    color(bar.edge, "tc.barEdge")
    color(bar.marker, "tc.barMarker")
    local m = bar.model
    for i, seg in ipairs(bar.segs) do
        local s = m and m.segments[i]
        if s then color(seg, s.token) end
    end
end

-- x of `v` on the bar's scale, for a bar `w` wide (0 on a scale with no span: never a division by 0).
local function xOf(m, v, w)
    if m.hi <= m.lo then return 0 end
    return (v - m.lo) / (m.hi - m.lo) * w
end

local function layoutSegments(bar, m, w)
    for i, seg in ipairs(bar.segs) do
        local s = m.segments[i]
        local x0, x1 = xOf(m, s.from, w), xOf(m, s.to, w)
        seg:ClearAllPoints()
        seg:SetPoint("TOPLEFT", bar, "TOPLEFT", x0, 0)
        seg:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", x0, 0)
        seg:SetWidth(math.max(0, x1 - x0))
        seg:SetShown(x1 - x0 >= 0.5)   -- an empty band (two equal thresholds) draws nothing
    end
end

-- A label's width: the client's measure, else C.CARD.CHAR_W a character (a string not measured yet).
local function textW(fs)
    local w = fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth() or fs:GetStringWidth()
    w = tonumber(w) or 0
    if w <= 0 then w = #(fs:GetText() or "") * C.CARD.CHAR_W end
    return w
end

-- Tick `i`'s text: the threshold, the first open-ended ("<N") when the orange band is cut short.
local function tickText(m, i)
    if i == 1 and m.open then return L["<%d"]:format(m.ticks[1]) end
    return tostring(m.ticks[i])
end

-- Whether [x0, x1] keeps C.CARD.TICK_GAP px clear of every span in `taken`.
local function clear(taken, x0, x1)
    local gap = C.CARD.TICK_GAP
    for _, s in ipairs(taken) do
        if x0 < s[2] + gap and s[1] < x1 + gap then return false end
    end
    return true
end

-- The ticks are placed gray first, then the first, then yellow and green: a number that would overlap
-- one already placed hides (two close thresholds), so the gray number and the scale's start stay.
local TICK_ORDER = { 4, 1, 2, 3 }

local function layoutTicks(bar, m, w)
    local taken = {}
    for _, i in ipairs(TICK_ORDER) do
        local fs = bar.ticks[i]
        fs:SetText(tickText(m, i))
        local fw = textW(fs)
        local x0 = 0   -- the first number from the bar's left edge, the others centered on their threshold
        if i > 1 then x0 = math.max(0, math.min(w - fw, xOf(m, m.ticks[i], w) - fw / 2)) end
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", x0, -2)
        local ok = clear(taken, x0, x0 + fw)
        fs:SetShown(ok)
        if ok then taken[#taken + 1] = { x0, x0 + fw } end
    end
end

local function layoutLabels(bar, m, w)
    layoutTicks(bar, m, w)
    local row = C.CARD.BAR_H - 2   -- the second row's drop under the first
    local half = math.min(C.CARD.YOU_HALF, w / 2)
    bar.you:SetText(L["You: %d"]:format(m.skill))
    bar.you:ClearAllPoints()
    bar.you:SetPoint("TOP", bar, "BOTTOMLEFT", math.max(half, math.min(w - half, xOf(m, m.you, w))), -2 - row)
end

--- Lay the segments, the marker and the labels out on the bar's current width (nothing while it has
--- none: OnSizeChanged runs it again once it does).
--- @param bar table
function CB.Layout(bar)
    local m, w = bar.model, tonumber(bar:GetWidth()) or 0
    if not m or w <= 0 then return end
    layoutSegments(bar, m, w)
    bar.marker:ClearAllPoints()
    bar.marker:SetPoint("CENTER", bar, "LEFT", xOf(m, m.you, w), 0)
    layoutLabels(bar, m, w)
end

--- A new skill bar on `parent` (hidden until CB.Set), C.CARD.BAR_H tall.
--- @param parent table
--- @return table
function CB.Create(parent)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetHeight(C.CARD.BAR_H)
    bar.edge = tex(bar, "BACKGROUND")
    bar.edge:SetPoint("TOPLEFT", bar, "TOPLEFT", -1, 1)
    bar.edge:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 1, -1)
    bar.segs = {}
    for i = 1, 4 do bar.segs[i] = tex(bar, "ARTWORK") end
    bar.marker = tex(bar, "OVERLAY")
    bar.marker:SetSize(2, C.CARD.BAR_H + 2)
    bar.ticks = {}
    for i = 1, 4 do bar.ticks[i] = label(bar, "muted") end
    bar.you = label(bar, "body")
    bar:SetScript("OnSizeChanged", CB.Layout)
    bar:Hide()
    NS.SkinPaint(bar, CB.Paint)
    return bar
end

--- Show `model` (NS.RecipeCard.SkillBar's answer) on the bar: its colors and its layout.
--- @param bar table
--- @param model table
function CB.Set(bar, model)
    bar.model = model
    CB.Paint(bar)
    CB.Layout(bar)
end
