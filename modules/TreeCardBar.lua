local _, NS = ...
-- modules/TreeCardBar.lua — NS.TreeCardBar, the recipe card's skill bar (the window redo's R2, its
-- spec decision 5), drawn as the owner's reference image shows it:
--
--   * four segments, orange, yellow, green and gray, each as wide as its real range on a scale from
--     orange to a gray tail past gray (NS.RecipeCard.SkillBar's model), inside a 1 px edge;
--   * a light vertical marker at the player's skill;
--   * the four threshold numbers under the bar at their positions, the first from the bar's left
--     edge, and "You: N" under the marker on a second row;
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

local function color(t, token)
    local r, g, b = NS.SkinColor(token)
    if r then t:SetColorTexture(r, g, b, 1) end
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

-- x of `v` on the bar's scale, for a bar `w` wide.
local function xOf(m, v, w) return (v - m.lo) / (m.hi - m.lo) * w end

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

local function layoutLabels(bar, m, w)
    local row = C.CARD.BAR_H - 2   -- the second row's drop under the first
    for i, fs in ipairs(bar.ticks) do
        fs:SetText(tostring(m.ticks[i]))
        fs:ClearAllPoints()
        if i == 1 then
            fs:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -2)
        else
            fs:SetPoint("TOP", bar, "BOTTOMLEFT", xOf(m, m.ticks[i], w), -2)
        end
    end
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
