local _, NS = ...
-- modules/TrackerRows.lua — NS.TrackerRows, the tracker's two row looks (the window redo's R4, spec 7,
-- the mockup's tracker board): a recipe's header band and a mat's row with its bar. NS.Tracker lays
-- them out, pools them and says what each shows; this file only builds and paints them.
--
-- THE BAND (Character Ledger's `buildHeader`, as the Recipe tree's bands are): a Button the band's
-- height, filled in `tc.headerBg` with no hairline; the fold chevron (`chevron-down` open,
-- `chevron-right` folded) at its left (the mockup's 26 px band, 6 px side pad and gap), the recipe's name in the `heading` token (GameFontNormal), cut
-- before the count; the count (`×N`) at its right in `tc.pipFull`, the Recipe tree's root count. A
-- plain left click is the host's (it folds the band); a modified click does nothing. Round 5: under
-- the pointer − + × (NS.TreeChrome.QtyControls) show left of the count, the host's crafts by one and
-- stop tracking; their clicks are theirs, never the band's fold.
--
-- THE MAT ROW: the item's name (GameFontHighlightSmall, `body`) on its own line, and under it a
-- Character Ledger-style bar the row's width: a 1 px edge in `tc.barEdge`, a dark trough in
-- `tc.barTrough`, a fill from the left in the skin's bar texture tinted `tc.barFill` while short and
-- `tc.barDone` once the need is held (NS.Skin.BarTexture), its width the share held, and `have / need`
-- centered over it (capped at the need).
--
-- Every color is a NS.SkinPaint target, so a skin switch repaints a band and a bar with no relayout.
-- Plain frames and textures only: nothing here is protected, and all of it works in combat.

NS.TrackerRows = NS.TrackerRows or {}
local TRR = NS.TrackerRows
local L, C = NS.L, NS.Constants
local TRK = C.TRACKER

local doneOf = setmetatable({}, { __mode = "k" })   -- a bar's fill -> true once the need is held

local function fillColor(tex, token)
    local r, g, b, a = NS.SkinColor(token)
    if r then tex:SetColorTexture(r, g, b, a or 1) end
end

local function paintBandBg(tex) fillColor(tex, "tc.headerBg") end
local function paintTrough(tex) fillColor(tex, "tc.barTrough") end
local function paintEdge(tex) fillColor(tex, "tc.barEdge") end

local function paintCount(fs)
    local r, g, b, a = NS.SkinColor("tc.pipFull")
    if r then fs:SetTextColor(r, g, b, a or 1) end
end

local function paintFill(fill)
    NS.Skin.BarTexture(fill, NS.SkinColor(doneOf[fill] and "tc.barDone" or "tc.barFill"))
end

--- The bar's inner width (its trough, inside the 1 px edge) at the tracker's width: the rows hang
--- from the title bar, which sits NS.TreeChrome.TITLE_INSET in from each side of the frame, and are
--- inset TRK.INSET inside it.
--- @return number
function TRR.BarWidth()
    return TRK.WIDTH - 2 * (NS.TreeChrome.TITLE_INSET or 0) - 2 * TRK.INSET - 2
end

-- A band folds on a plain left click alone: a Shift-, Ctrl- or Alt-click does nothing here.
local function onBandClick(self, button, onClick)
    if button ~= "LeftButton" then return end
    local alt, shift, ctrl = NS.Compat.Modifiers()
    if alt or shift or ctrl then return end
    onClick(self, button)
end

-- ── the band ────────────────────────────────────────────────────────────────────────────────

-- The band's − + × under the pointer, the name cut before them while they show.
local function overBand(b) return type(b.IsMouseOver) == "function" and b:IsMouseOver() == true end

local function showControls(b, on)
    if not b.minus then return end
    NS.TreeChrome.ShowQtyControls(b, on)
    b.label:SetPoint("RIGHT", on and b.minus or b.count, "LEFT", -TRK.GAP, 0)
end

--- A recipe's header band on `parent`; `onClick(band, button)` runs on a left click. With `controls`
--- ({ onMinus, onPlus, onRemove }, each given the band; round 5) it carries − + × left of its count,
--- shown while the pointer is on it; a click on one is that control's, never the band's fold.
--- @param parent table
--- @param onClick function
--- @param controls table|nil
--- @return table band
function TRR.NewBand(parent, onClick, controls)
    local b = CreateFrame("Button", nil, parent)
    b:SetHeight(TRK.BAND_H)
    b:RegisterForClicks("LeftButtonUp")
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints(b)
    NS.SkinPaint(b.bg, paintBandBg)
    b.chevron = b:CreateTexture(nil, "ARTWORK")
    b.chevron:SetSize(TRK.CHEVRON, TRK.CHEVRON)
    b.chevron:SetPoint("LEFT", b, "LEFT", TRK.BAND_PAD, 0)
    b.count = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.count:SetPoint("RIGHT", b, "RIGHT", -TRK.BAND_PAD, 0)
    b.count:SetJustifyH("RIGHT")
    NS.SkinPaint(b.count, paintCount)
    b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.label:SetPoint("LEFT", b.chevron, "RIGHT", TRK.GAP, 0)
    b.label:SetPoint("RIGHT", b.count, "LEFT", -TRK.GAP, 0)
    b.label:SetJustifyH("LEFT")
    b.label:SetWordWrap(false)
    NS.Skin.Text(b.label, "heading")
    b:SetScript("OnClick", function(self, button) onBandClick(self, button, onClick) end)
    if controls then
        NS.TreeChrome.QtyControls(b, {
            anchor = b.count,
            tips = { minus = L["One craft fewer"], plus = L["One more craft"], remove = L["Stop tracking"] },
            onMinus = controls.onMinus, onPlus = controls.onPlus, onRemove = controls.onRemove,
            onEnter = function() showControls(b, true) end,
            onLeave = function() showControls(b, overBand(b)) end,
        })
        b:SetScript("OnEnter", function(self) showControls(self, true) end)
        b:SetScript("OnLeave", function(self) showControls(self, overBand(self)) end)
    end
    return b
end

--- Paint `band`: its name (`ready` joined once the recipe is craftable), its count and its chevron.
--- @param band table
--- @param name string
--- @param qty number
--- @param open boolean
--- @param ready boolean
function TRR.PaintBand(band, name, qty, open, ready)
    band:SetHeight(TRK.BAND_H)
    band.label:SetText(ready and L["%s · %s"]:format(name, L["ready"]) or name)
    band.count:SetText(L["×%d"]:format(qty))
    band.chevron:SetTexture(NS.Icon(open and "chevron-down" or "chevron-right"))
    showControls(band, overBand(band))   -- a pooled band comes back at rest unless the pointer is on it
end

-- ── the mat row ─────────────────────────────────────────────────────────────────────────────

local function newBar(row)
    local bar = CreateFrame("Frame", nil, row)
    bar:SetHeight(TRK.BAR_H)
    bar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, TRK.BAR_BOTTOM)
    bar:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, TRK.BAR_BOTTOM)
    bar.edge = bar:CreateTexture(nil, "BACKGROUND", nil, 0)
    bar.edge:SetAllPoints(bar)
    NS.SkinPaint(bar.edge, paintEdge)
    bar.trough = bar:CreateTexture(nil, "BACKGROUND", nil, 1)
    bar.trough:SetPoint("TOPLEFT", bar, "TOPLEFT", 1, -1)
    bar.trough:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -1, 1)
    NS.SkinPaint(bar.trough, paintTrough)
    bar.fill = bar:CreateTexture(nil, "ARTWORK")
    bar.fill:SetPoint("TOPLEFT", bar.trough, "TOPLEFT", 0, 0)
    bar.fill:SetPoint("BOTTOMLEFT", bar.trough, "BOTTOMLEFT", 0, 0)
    NS.SkinPaint(bar.fill, paintFill)
    bar.text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.text:SetPoint("CENTER", bar, "CENTER", 0, 0)
    NS.Skin.Text(bar.text, "body")
    return bar
end

--- A mat's row on `parent`: its name and its bar. With `onShiftClick(row)`, a Shift left-click on the
--- row runs it (the tracker links the mat, or searches the open auction house for it).
--- @param parent table
--- @param onShiftClick function|nil
--- @return table row
function TRR.NewLeaf(parent, onShiftClick)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(TRK.LEAF_H)
    if onShiftClick then
        row:EnableMouse(true)
        row:SetScript("OnMouseUp", function(self, button)
            if NS.TreeNav.IsShiftLeft(button) then onShiftClick(self) end
        end)
    end
    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.label:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -TRK.LABEL_TOP)
    row.label:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, -TRK.LABEL_TOP)
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)
    NS.Skin.Text(row.label, "body")
    row.bar = newBar(row)
    return row
end

--- Paint `row`: the name, the fill's share and color, and `have / need` (have capped at the need).
--- @param row table
--- @param name string
--- @param have number
--- @param need number
function TRR.PaintLeaf(row, name, have, need)
    row:SetHeight(TRK.LEAF_H)
    row.label:SetText(name)
    local held = math.min(have, need)
    local share = held / math.max(1, need)
    local fill = row.bar.fill
    doneOf[fill] = have >= need or nil
    fill:SetWidth(math.max(1, TRR.BarWidth() * share))
    fill:SetShown(share > 0)
    paintFill(fill)
    row.bar.text:SetText(L["%d / %d"]:format(held, need))
end
