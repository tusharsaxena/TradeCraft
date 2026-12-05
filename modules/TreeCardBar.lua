local _, NS = ...
-- modules/TreeCardBar.lua — NS.TreeCardBar, the recipe card's skill bar (the window redo's R2, its
-- spec decision 5), drawn as the owner's reference image shows it:
--
--   * four segments, orange, yellow, green and gray, each as wide as its real range on a scale from
--     orange (no further below yellow than gray is above it) to a gray tail past gray (NS.RecipeCard.SkillBar's model);
--   * round 3 R1 matches ItemTree's bar (the owner's screenshot): the segments sit 1 px apart over a
--     backing in `tc.barTrough`, so the dark line between two of them is the backing; a 1 px dark
--     border in `tc.barEdge` round them and a 1 px outer edge in `tc.barOuter` round that; each
--     segment carries a light over its top half (`bar.gloss[i]`, `tc.barGlossHi` fading to clear at
--     the middle) and a shade over its bottom half (`bar.shade[i]`, clear at the middle to
--     `tc.barGlossLo`), so the middle keeps the band's own color (Compat.SetGradient). A client that
--     draws no gradient hides both rather than leaving their white base over the bands;
--   * a light needle at the player's skill, C.CARD.NEEDLE_W wide and C.CARD.NEEDLE_H tall, so it
--     stands out of the bar above and below, outlined 1 px in `tc.barEdge` (`bar.needleEdge`, so it
--     reads on the light bands), a solid triangle at each end (Compat.Triangle: a color texture cut by
--     SetVertexOffset, else the declared chevron art pointing the same way) and a soft glow either
--     side (`bar.needleGlow.left` / `.right`: ADD-blend horizontal gradients from `tc.barNeedleGlow`
--     next to the needle to clear C.CARD.GLOW_W px out);
--   * every edge on a whole pixel (the segment edges and the needle rounded, the textures snapped to
--     the pixel grid where the client offers it), so the 1 px lines stay crisp;
--   * the four threshold numbers under the bar (clear of the bottom triangle) at their positions, the first from the bar's left
--     edge (open-ended, "<N", when NS.RecipeCard.SkillBar cut a learn rank of 1 short), measured so
--     none overlaps another: one that would hides, the gray number and the first kept; and "You: N"
--     under the marker on a second row;
--   * no text inside the bar.
--
-- WHY NOT LibKa0s's W.Bar: its segments are shades of one fill color up to a value, and its marker
-- labels are never drawn (v0.2.0 plan D8); four bands in four colors, full width whatever the skill,
-- with labels under them, is not a shape it draws. So the bar is plain textures on the owner's
-- tokens: the bands in `tc.diffOrange` .. `tc.diffGray`, the edges, backing, gloss and glow in the
-- tokens above, the needle and its triangles in `tc.barMarker`, the labels in the `muted` and `body`
-- text roles. NS.SkinPaint repaints the
-- textures after a skin switch; NS.Skin.Text replays the labels' roles. It needs no library.
-- WHY NOT LibKa0s's S.BarGloss either: it draws only where the skin sets `bar.gloss` (Glass alone),
-- as one top-half white gradient at 0.25, while the owner-approved round 3 spec wants ItemTree's
-- light and shade on every skin (a docs/ARCHITECTURE.md Documented deviations row, skinning-§6).
--
-- LAYOUT is by the bar's own width, so it runs again on OnSizeChanged (the pane is laid out after the
-- first paint).

NS.TreeCardBar = NS.TreeCardBar or {}
local CB = NS.TreeCardBar
local L, C = NS.L, NS.Constants

-- A texture of the bar, snapped to the pixel grid where the client offers it; CB.Paint gives it its
-- token's color.
local function tex(bar, layer, sub)
    local t = bar:CreateTexture(nil, layer, nil, sub)
    if type(t.SetSnapToPixelGrid) == "function" then t:SetSnapToPixelGrid(true) end
    if type(t.SetTexelSnappingBias) == "function" then t:SetTexelSnappingBias(0) end
    return t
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

-- `token` as a { r, g, b, a } table (an opaque token answers no alpha: 1), nil when the skin cannot
-- answer it (a gradient then is not drawn at all, never an opaque white).
local function rgba(token)
    local r, g, b, a = NS.SkinColor(token)
    if not r then return nil end
    return { r, g, b, a or 1 }
end

-- `c` faded to clear (the far end of a light, a shade or a glow).
local function fade(c)
    return c and { c[1], c[2], c[3], 0 } or nil
end

-- A white texture `base` tinted by a gradient from `top` to `bottom` (Compat.SetGradient's order).
-- Answers whether one drew; `bar.graded[base]` keeps it, and a texture with none hides, so its white
-- base never covers the bar.
local function graded(bar, base, orientation, top, bottom)
    base:SetColorTexture(1, 1, 1, 1)
    local ok = top ~= nil and bottom ~= nil and NS.Compat.SetGradient(base, orientation, top, bottom) == true
    bar.graded[base] = ok
    if not ok then base:Hide() end
    return ok
end

-- Each segment's light (its top half: tc.barGlossHi to clear) and shade (its bottom half: clear to
-- tc.barGlossLo), shown with its segment.
local function paintGloss(bar)
    local hi, lo = rgba("tc.barGlossHi"), rgba("tc.barGlossLo")
    for i, seg in ipairs(bar.segs) do
        local on = seg:IsShown()
        bar.gloss[i]:SetShown(graded(bar, bar.gloss[i], "VERTICAL", hi, fade(hi)) and on)
        bar.shade[i]:SetShown(graded(bar, bar.shade[i], "VERTICAL", fade(lo), lo) and on)
    end
end

-- The needle's glow: tc.barNeedleGlow next to the needle, clear at each half's outer edge (a
-- horizontal gradient's `top` is its right end).
local function paintGlow(bar)
    local c = rgba("tc.barNeedleGlow")
    local glow = bar.needleGlow
    glow.left:SetShown(graded(bar, glow.left, "HORIZONTAL", c, fade(c)))
    glow.right:SetShown(graded(bar, glow.right, "HORIZONTAL", fade(c), c))
end

-- The needle's triangles: a color texture cut to a triangle takes the color, the chevron art its tint
-- (each triangle by its own Compat.Triangle answer).
local function paintTriangles(bar)
    for key, t in pairs(bar.tri) do
        if bar.triArt[key] then
            local r, g, b, a = NS.SkinColor("tc.barMarker")
            if r then t:SetVertexColor(r, g, b, a or 1) end
        else
            color(t, "tc.barMarker")
        end
    end
end

--- Paint the bar's textures from the owner's tokens (NS.SkinPaint runs it again on a skin switch).
--- @param bar table
function CB.Paint(bar)
    color(bar.outer, "tc.barOuter")
    color(bar.edge, "tc.barEdge")
    color(bar.backing, "tc.barTrough")
    color(bar.needleEdge, "tc.barEdge")
    color(bar.needle, "tc.barMarker")
    paintGlow(bar)
    paintTriangles(bar)
    paintGloss(bar)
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

local function round(v) return math.floor(v + 0.5) end

-- Each segment from its threshold to the next on whole pixels, the ones after the first 1 px in from
-- their start, so 1 px of the backing shows between two (the dark line); the light and the shade
-- follow their segment (while a gradient drew them).
local function layoutSegments(bar, m, w)
    for i, seg in ipairs(bar.segs) do
        local s = m.segments[i]
        local x0, x1 = round(xOf(m, s.from, w)), round(xOf(m, s.to, w))
        if i > 1 then x0 = x0 + 1 end
        seg:ClearAllPoints()
        seg:SetPoint("TOPLEFT", bar, "TOPLEFT", x0, 0)
        seg:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", x0, 0)
        seg:SetWidth(math.max(0, x1 - x0))
        local shown = x1 - x0 >= 1   -- an empty band (two equal thresholds) draws nothing
        seg:SetShown(shown)
        bar.gloss[i]:SetShown(shown and bar.graded[bar.gloss[i]] == true)
        bar.shade[i]:SetShown(shown and bar.graded[bar.shade[i]] == true)
    end
end

-- How far the needle stands out of the bar above and below; the labels sit 1 px under its bottom
-- end, and the "You: N" row C.CARD.YOU_ROW px under the threshold row.
local function overhang() return (C.CARD.NEEDLE_H - C.CARD.BAR_H) / 2 end
local function labelTop() return -(overhang() + 1) end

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
        fs:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", x0, labelTop())
        local ok = clear(taken, x0, x0 + fw)
        fs:SetShown(ok)
        if ok then taken[#taken + 1] = { x0, x0 + fw } end
    end
end

local function layoutLabels(bar, m, w)
    layoutTicks(bar, m, w)
    local half = math.min(C.CARD.YOU_HALF, w / 2)
    bar.you:SetText(L["You: %d"]:format(m.skill))
    bar.you:ClearAllPoints()
    bar.you:SetPoint("TOP", bar, "BOTTOMLEFT", math.max(half, math.min(w - half, xOf(m, m.you, w))),
                     labelTop() - C.CARD.YOU_ROW)
end

-- The needle, its outline and its triangles at x on the bar, on whole pixels: x is rounded, and an
-- odd width is centered half a pixel on, so its edges fall on the grid (the glow hangs off the
-- outline). The triangles sit at the needle's ends, out of the bar by the needle's overhang.
local function layoutNeedle(bar, x)
    local over = overhang()
    x = round(x) + (C.CARD.NEEDLE_W % 2) / 2
    bar.needle:ClearAllPoints()
    bar.needle:SetPoint("CENTER", bar, "LEFT", x, 0)
    bar.needleEdge:ClearAllPoints()
    bar.needleEdge:SetPoint("CENTER", bar, "LEFT", x, 0)
    bar.tri.up:ClearAllPoints()
    bar.tri.up:SetPoint("TOP", bar, "TOPLEFT", x, over)
    bar.tri.down:ClearAllPoints()
    bar.tri.down:SetPoint("BOTTOM", bar, "BOTTOMLEFT", x, -over)
end

--- Lay the segments, the marker and the labels out on the bar's current width (nothing while it has
--- none: OnSizeChanged runs it again once it does).
--- @param bar table
function CB.Layout(bar)
    local m, w = bar.model, tonumber(bar:GetWidth()) or 0
    if not m or w <= 0 then return end
    layoutSegments(bar, m, w)
    layoutNeedle(bar, xOf(m, m.you, w))
    layoutLabels(bar, m, w)
end

-- A BACKGROUND texture `out` px outside the bar on every side, at sublevel `sub`.
local function frameTex(bar, out, sub)
    local t = tex(bar, "BACKGROUND", sub)
    t:SetPoint("TOPLEFT", bar, "TOPLEFT", -out, out)
    t:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", out, -out)
    return t
end

-- One half of the needle's glow, GLOW_W wide, the needle's height, additive, hung off the outline's
-- `side` ("LEFT" or "RIGHT") by its other side.
local function glowHalf(bar, side)
    local t = tex(bar, "ARTWORK", 2)
    t:SetSize(C.CARD.GLOW_W, C.CARD.NEEDLE_H)
    t:SetBlendMode("ADD")
    t:SetPoint(side == "LEFT" and "RIGHT" or "LEFT", bar.needleEdge, side, 0, 0)
    return t
end

-- The needle (bar.marker too, the window redo's name), its outline, its glow and its two triangles:
-- `tri.up` the one above the bar (it points down at it), `tri.down` the one below (it points up).
-- `triArt` says, per triangle, whether it fell back to the chevron art.
local function buildNeedle(bar)
    local CARD = C.CARD
    bar.needleEdge = tex(bar, "OVERLAY", 0)
    bar.needleEdge:SetSize(CARD.NEEDLE_W + 2, CARD.NEEDLE_H + 2)
    bar.needleGlow = { left = glowHalf(bar, "LEFT"), right = glowHalf(bar, "RIGHT") }
    bar.needle = tex(bar, "OVERLAY", 1)
    bar.needle:SetSize(CARD.NEEDLE_W, CARD.NEEDLE_H)
    bar.marker = bar.needle
    bar.tri = { up = tex(bar, "OVERLAY", 2), down = tex(bar, "OVERLAY", 2) }
    bar.tri.up:SetSize(CARD.TRI_W, CARD.TRI_H)
    bar.tri.down:SetSize(CARD.TRI_W, CARD.TRI_H)
    bar.triArt = { up = not NS.Compat.Triangle(bar.tri.up, "DOWN"),
                   down = not NS.Compat.Triangle(bar.tri.down, "UP") }
end

-- A segment's light (its top half) or shade (its bottom half), over the segment.
local function halfOver(bar, seg, top)
    local t = tex(bar, "ARTWORK", 1)
    if top then
        t:SetPoint("TOPLEFT", seg, "TOPLEFT", 0, 0)
        t:SetPoint("BOTTOMRIGHT", seg, "RIGHT", 0, 0)
    else
        t:SetPoint("TOPLEFT", seg, "LEFT", 0, 0)
        t:SetPoint("BOTTOMRIGHT", seg, "BOTTOMRIGHT", 0, 0)
    end
    return t
end

--- A new skill bar on `parent` (hidden until CB.Set), C.CARD.BAR_H tall.
--- @param parent table
--- @return table
function CB.Create(parent)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetHeight(C.CARD.BAR_H)
    bar.outer = frameTex(bar, C.CARD.OUTER, 0)
    bar.edge = frameTex(bar, C.CARD.OUTER - 1, 1)
    bar.backing = frameTex(bar, 0, 2)
    bar.segs, bar.gloss, bar.shade, bar.graded = {}, {}, {}, {}
    for i = 1, 4 do
        bar.segs[i] = tex(bar, "ARTWORK", 0)
        bar.gloss[i] = halfOver(bar, bar.segs[i], true)
        bar.shade[i] = halfOver(bar, bar.segs[i], false)
    end
    buildNeedle(bar)
    bar.ticks = {}
    for i = 1, 4 do bar.ticks[i] = label(bar, "muted") end
    bar.you = label(bar, "body")
    bar:SetScript("OnSizeChanged", CB.Layout)
    bar:Hide()
    NS.SkinPaint(bar, CB.Paint)
    return bar
end

--- Show `model` (NS.RecipeCard.SkillBar's answer) on the bar: its colors (painted again only for a new
--- model: the card keeps one per build, and NS.SkinPaint repaints on a skin switch) and its layout.
--- @param bar table
--- @param model table
function CB.Set(bar, model)
    if bar.model ~= model then
        bar.model = model
        CB.Paint(bar)
    end
    CB.Layout(bar)
end
