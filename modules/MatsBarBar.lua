local _, NS = ...
-- modules/MatsBarBar.lua — NS.MatsBarBar, the mats bar's "bar" layout (the plan's M6, the design's
-- §6.5): one button per held category, in bar.order, showing its most-held mat's icon and the
-- category's total with its name under or over it, growing right, left, up or down (bar.grow) and
-- wrapping after bar.wrapAfter buttons in bar.wrapGrow's direction (BL.Cell); and the category's FLYOUT.
--
-- THE FLYOUT (v0.2.0's M7, ConsumableMaster's macro-bar flyout as a look) is one frame, a child of the
-- bar (so it takes the bar's scale and opacity), on the bar's backdrop (or its own, bar.flyOwnLook:
-- ML-03, painted by NS.MatsBarSlot.FlyoutBackdrop), holding every held item of the
-- category and nothing else: no header and no hint line (each slot's tooltip carries the hints). Up to
-- bar.flyColumnMax items stand in one column, more in rows of bar.flyCols (BL.FlyoutLayout), in
-- bar.flySort's order (most held, name or quality), the first nearest the button: the bottom slot when
-- it opens upward, the top when downward, and opening sideways the shape turns so the first column is
-- the nearest. It is clamped to the screen, at bar.flyScale and bar.flyGap from its button. Under
-- bar.flyGrow "auto" it opens upward when the button sits in the screen's lower half and downward in
-- the upper half, and a bar growing up or down opens it to the side away from the nearer screen edge;
-- any other bar.flyGrow is the direction it always opens. bar.flyout "hover" opens it on pointing at a category and closes it
-- bar.flyCloseDelay after the pointer has left the button, the flyout and its slots, and opens on a hover
-- out of combat only; "click" opens and
-- closes it on a click, and a click with Shift or Alt still acts on the category's top item. A
-- rebuild while it is open re-opens it on the same category (or closes it when that category went).
-- While it is open it listens for GLOBAL_MOUSE_DOWN (through NS.SafeRegisterEvent), and a press outside it and its category button
-- closes it in either mode. It sits one strata above the bar (LAYERS.STRATA.HUD_POPUP), set once.
--
-- THE HEADER (REV-FIX). Opening up from the bar's top row it stands over the bar's top edge, so it never
-- covers the header and its switch (headerGap), and a hover close then waits at least BAR.FLY_GRACE,
-- the time the pointer takes to cross them. From a lower row it stays by its button.
--
-- Its slots come from a pool of its own (LibKa0s-Pool-1.0 through NS.Pool) and are painted and
-- clicked as every slot is (modules/MatsBarSlot.lua). Nothing here is protected.

NS.MatsBarBar = NS.MatsBarBar or {}
local BL = NS.MatsBarBar
local C = NS.Constants
local BAR, LAYERS = C.MATS_BAR, C.LAYERS
local Pool = NS.Pool

local fly, flyPool
local open = {}          -- the open flyout: key, button, direction, crosses (it stands over the header)
local hovered = {}       -- the frames the pointer is over (button, flyout, its slots)
local closeTimer
local MOUSE_DOWN = "GLOBAL_MOUSE_DOWN"   -- heard only while the flyout is open (frame-layering-§4)
local laid = {}          -- category key -> { button, cat }, as last laid
local offsets = setmetatable({}, { __mode = "k" })   -- flyout slot -> { off, corner, x, y } as laid

-- ── the bar ─────────────────────────────────────────────────────────────────────────────────

--- The grid cell of button `i` of `n` (bar.grow, bar.wrapAfter, bar.wrapGrow): its column and row,
--- and the grid's columns and rows. A line holds bar.wrapAfter buttons (all of them at 0), laid in
--- the grow direction; each new line goes the wrap direction.
--- @return number col, number row, number cols, number rows
function BL.Cell(i, n, look)
    local per = look.wrapAfter > 0 and math.min(look.wrapAfter, n) or n
    local lines = math.ceil(n / per)
    local along, line = (i - 1) % per, math.floor((i - 1) / per)
    if look.vertical then
        local row = look.grow == "up" and per - 1 - along or along
        local col = look.wrapGrow == "left" and lines - 1 - line or line
        return col, row, lines, per
    end
    local col = look.grow == "left" and per - 1 - along or along
    local row = look.wrapGrow == "up" and lines - 1 - line or line
    return col, row, per, lines
end

-- A category button's away look (the account mode, MA-04): none of the category in the bags, some of
-- it elsewhere. Its second number is the category's account total (nil outside the account mode).
local function catAway(cat) return cat.total == 0 and (cat.account or 0) > 0 end

--- Lay `model` as one button per category (MB.Look's `look`) in the grow and wrap directions;
--- answers the bar's width and height, its padding included.
--- @return number, number
function BL.Lay(model, look)
    local MB = NS.MatsBar
    local size, gap = look.size, look.gap
    local stepX, stepY = size + gap, size + look.labelH + gap
    local above = look.labelAbove and look.labelH or 0
    local n = #model
    laid = {}
    for i, cat in ipairs(model) do
        local b = MB.Acquire("cat")
        NS.MatsBarSlot.Paint(b, cat.top.itemID, cat.total, look, { kind = "cat", cat = cat, itemID = cat.top.itemID, n = cat.total },
            cat.account, catAway(cat))
        b.label:SetText(look.labels and NS.MatsBarSlot.CategoryLabel(cat.key) or "")
        b.label:SetWidth(stepX)        -- one step wide, one line: never over the next button's label
        b.label:SetWordWrap(false)
        local col, row = BL.Cell(i, n, look)
        MB.Place(b, col * stepX, row * stepY + above)
        laid[cat.key] = { button = b, cat = cat }
    end
    BL.Reconcile()
    local _, _, cols, rows = BL.Cell(1, math.max(n, 1), look)
    return cols * stepX - gap + 2 * look.pad, rows * stepY - gap + 2 * look.pad
end

--- New counts for the buttons as last laid (PF-TC-01): `model` has the laid model's shape (the
--- same categories, each with the same top item), so each button keeps its place and takes its
--- category's new total; the open flyout is laid again with the new stacks (BL.Reconcile).
function BL.Recount(model, look)
    for _, cat in ipairs(model) do
        local e = laid[cat.key]
        if e then
            e.cat = cat
            NS.MatsBarSlot.Recount(e.button, cat.total, look,
                { kind = "cat", cat = cat, itemID = cat.top.itemID, n = cat.total }, cat.account, catAway(cat))
        end
    end
    BL.Reconcile()
end

-- ── the flyout ──────────────────────────────────────────────────────────────────────────────

local function cancelClose()
    if closeTimer then NS.addon:CancelTimer(closeTimer) end
    closeTimer = nil
end

local function build()
    local f = CreateFrame("Frame", nil, NS.MatsBar.Frame(), "BackdropTemplate")
    f:SetFrameStrata(LAYERS.STRATA.HUD_POPUP)   -- a popup opened from the bar: one strata above it
    f:SetFrameLevel((tonumber(NS.MatsBar.Frame():GetFrameLevel()) or 0) + LAYERS.LEVEL.OVERLAY)
    f:SetScript("OnEvent", function(_, event)
        if event == MOUSE_DOWN then BL.OutsidePress() end
    end)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:Hide()
    f:SetScript("OnEnter", function(self) BL.Hover(self, true) end)
    f:SetScript("OnLeave", function(self) BL.Hover(self, false) end)
    fly, flyPool = f, Pool.New()
    return f
end

-- Whether `btn` sits in the screen's lower half (axis "y") or left half ("x"), in screen units.
-- True when the geometry cannot be read (a bar is usually low on the screen).
local function lowSide(btn, axis)
    local x, y = btn:GetCenter()
    local v = axis == "y" and y or x
    local span = axis == "y" and UIParent:GetHeight() or UIParent:GetWidth()
    if type(v) ~= "number" or type(span) ~= "number" or span <= 0 then return true end
    local s, u = btn:GetEffectiveScale(), UIParent:GetEffectiveScale()
    if type(s) == "number" and type(u) == "number" and u > 0 then v = v * s / u end
    return v < span / 2
end

local DIRECTIONS = { up = true, down = true, left = true, right = true }

-- Which way the flyout opens from `btn`: bar.flyGrow's direction, or under "auto" away from the
-- nearer screen edge, up or down on a bar growing sideways and right or left on one growing up or down.
local function direction(btn)
    local chosen = NS.GetSetting("bar.flyGrow")
    if DIRECTIONS[chosen] then return chosen end
    if NS.MatsBar.Look().vertical then return lowSide(btn, "x") and "right" or "left" end
    return lowSide(btn, "y") and "up" or "down"
end

-- The flyout's anchor on `btn` for each direction, and the flyout corner its slots are laid from (the
-- corner next to the button).
local ANCHOR = {
    up    = { "BOTTOM", "TOP", 0, 1 },
    down  = { "TOP", "BOTTOM", 0, -1 },
    right = { "LEFT", "RIGHT", 1, 0 },
    left  = { "RIGHT", "LEFT", -1, 0 },
}
local CORNER = { up = "BOTTOMLEFT", down = "TOPLEFT", right = "TOPLEFT", left = "TOPRIGHT" }

-- A whole-number setting, at least 1.
local function count(path, fallback) return math.max(1, math.floor(tonumber(NS.GetSetting(path)) or fallback)) end

-- The flyout's scale (bar.flyScale), at least a little above 0.
local function flyScale() return math.max(0.05, tonumber(NS.GetSetting("bar.flyScale")) or 1) end

-- How far above `btn` the bar's top edge is, for a flyout opening up from the top row with the header on
-- (the header, the padding and a label over the button); 0 otherwise.
local function headerGap(btn, dir, look)
    local header = NS.MatsBarHeader.Height()
    if dir ~= "up" or header == 0 then return 0 end
    local _, y = NS.MatsBar.PlaceOf(btn)
    if not y or y > header + (look.labelAbove and look.labelH or 0) then return 0 end
    return look.pad + y
end

-- The flyout on `btn` at bar.flyGap, past the button's label when the flyout opens over its side, or past
-- the header (headerGap, the label in it). The
-- offsets are given in the flyout's own scaled space, so they are divided by its scale: the gap and the
-- label's clearance stay in the bar's pixels at any Flyout scale.
local function anchor(btn, dir, look)
    local a = ANCHOR[dir]
    local over = (dir == "down" and not look.labelAbove) or (dir == "up" and look.labelAbove)
    local clear = headerGap(btn, dir, look)
    open.crosses = clear > 0
    local drop = clear > 0 and clear or over and look.labelH or 0
    local gap = tonumber(NS.GetSetting("bar.flyGap")) or BAR.FLY_GAP
    local s = flyScale()
    fly:ClearAllPoints()
    fly:SetPoint(a[1], btn, a[2], a[3] * gap / s, a[4] * (gap + drop) / s)
end

--- The flyout's shape for `n` items: one column up to bar.flyColumnMax, else rows of bar.flyCols (the
--- shape opening up or down; a flyout opening sideways turns it).
--- @param n number
--- @return table { cols, rows }
function BL.FlyoutLayout(n)
    n = math.max(0, math.floor(tonumber(n) or 0))
    if n <= count("bar.flyColumnMax", BAR.FLY_COLUMN_MAX) then return { cols = 1, rows = n } end
    local cols = count("bar.flyCols", BAR.FLY_COLS)
    return { cols = cols, rows = math.ceil(n / cols) }
end

-- Put slot `s` `away` steps from the button and `across` steps along the button's edge.
local function placeSlot(s, dir, away, across, step)
    local a, b = BAR.FLY_PAD + away * step, BAR.FLY_PAD + across * step
    local x, y
    if dir == "up" then x, y = b, a
    elseif dir == "down" then x, y = b, -a
    elseif dir == "right" then x, y = a, -b
    else x, y = -a, -b end
    s:ClearAllPoints()
    s:SetPoint(CORNER[dir], fly, CORNER[dir], x, y)
    offsets[s] = { off = away * step, corner = CORNER[dir], x = x, y = y }
end

-- The category's items in bar.flySort's order, the first nearest the button; answers the flyout's size.
local function laySlots(cat, look, dir)
    local items = NS.MatsBar.SortItems(cat.items, NS.GetSetting("bar.flySort"))
    local shape = BL.FlyoutLayout(#items)
    local step = look.size + look.gap
    Pool.ReleaseAll(flyPool)
    for i, it in ipairs(items) do
        local s = Pool.Acquire(flyPool, function() return NS.MatsBarSlot.New(fly) end)
        NS.MatsBarSlot.Paint(s, it.itemID, it.n, look, { kind = "item", itemID = it.itemID, n = it.n, cat = cat.key },
            it.total, it.away)
        placeSlot(s, dir, math.floor((i - 1) / shape.cols), (i - 1) % shape.cols, step)
    end
    local along = shape.cols * step - look.gap + 2 * BAR.FLY_PAD
    local out = math.max(shape.rows, 1) * step - look.gap + 2 * BAR.FLY_PAD
    if dir == "left" or dir == "right" then return out, along end
    return along, out
end

--- Open the flyout of `cat` over its button `btn`.
function BL.Open(btn, cat)
    if not (btn and cat and NS.MatsBar.Frame()) then return end
    if not fly then build() end
    cancelClose()
    open.key, open.button = cat.key, btn
    local dir = direction(btn)
    open.direction = dir
    local look = NS.MatsBar.Look()
    NS.MatsBarSlot.FlyoutBackdrop(fly)   -- the bar's backdrop and border rows, or its own (ML-03)
    fly:SetScale(flyScale())
    fly:SetSize(laySlots(cat, look, dir))
    anchor(btn, dir, look)
    fly:Show()
    -- a refusal is recorded for /debug and Diagnostics rather than raised; re-registering while
    -- open is idempotent, and Close's raw unregister of a refused name is harmless
    NS.SafeRegisterEvent(fly, MOUSE_DOWN, nil, NS.rejectedEvents)
end

--- Paint the open flyout's backdrop again (the bar's paint calls it after a setting change, so an
--- open flyout takes a new look at once); a no-op while it is closed, so a closed flyout costs nothing.
function BL.PaintBackdrop()
    if fly and fly:IsShown() then NS.MatsBarSlot.FlyoutBackdrop(fly) end
end

--- Close the flyout (a no-op while it is closed).
function BL.Close()
    cancelClose()
    open.key, open.button = nil, nil
    hovered = {}
    if not fly then return end
    fly:UnregisterEvent(MOUSE_DOWN)
    fly:Hide()
    Pool.ReleaseAll(flyPool)
    NS.MatsBar.UpdateFade()
end

--- GLOBAL_MOUSE_DOWN while the flyout is open: a press anywhere but the flyout (its slots inside it),
--- its own category button and the header's switch closes it. That button's press is its toggle's to
--- handle, and the switch re-counts the open flyout (modules/MatsBarHeader.lua); there is no
--- full-screen click catcher (frame-layering-§4).
function BL.OutsidePress()
    if not (open.key and fly and fly:IsShown()) then return end
    if fly:IsMouseOver() or (open.button and open.button:IsMouseOver()) then return end
    if NS.MatsBarHeader.IsOver() then return end
    BL.Close()
end

--- bar.flyout "click": a click on a category opens its flyout, or closes it when it is the open one.
function BL.Toggle(btn, cat)
    if fly and fly:IsShown() and open.key == cat.key then return BL.Close() end
    BL.Open(btn, cat)
end

--- The pointer entered (`on`) or left a button, the flyout or one of its slots. With bar.flyout
--- "hover", the flyout closes bar.flyCloseDelay seconds after the pointer is over none of them (THE HEADER).
function BL.Hover(f, on)
    NS.MatsBar.UpdateFade()
    if on then
        hovered[f] = true
        cancelClose()
        return
    end
    hovered[f] = nil
    if NS.GetSetting("bar.flyout") == "click" or next(hovered) ~= nil or not open.key then return end
    cancelClose()
    local delay = tonumber(NS.GetSetting("bar.flyCloseDelay")) or BAR.FLY_GRACE
    if open.crosses then delay = math.max(delay, BAR.FLY_GRACE) end
    closeTimer = NS.addon:ScheduleTimer(function()
        closeTimer = nil
        if next(hovered) == nil then BL.Close() end
    end, delay)
end

--- After a rebuild: re-open the open flyout on its category's new button, or close it.
function BL.Reconcile()
    if not (open.key and fly and fly:IsShown()) then return end
    local e = laid[open.key]
    if e then return BL.Open(e.button, e.cat) end
    BL.Close()
end

--- The flyout frame, nil before it first opened.
function BL.Flyout() return fly end

--- The category key of the flyout on screen now, nil while it is closed.
--- @return string|nil
function BL.OpenKey() return (fly and fly:IsShown()) and open.key or nil end

--- Which way the open flyout opened: "up", "down", "left" or "right" (nil while closed).
function BL.Direction() return open.key and open.direction or nil end

--- The flyout's item slots on screen now.
function BL.FlyoutSlots()
    local out = {}
    for _, s in ipairs(flyPool and flyPool.active or {}) do if s:IsShown() then out[#out + 1] = s end end
    return out
end

--- How far flyout slot `s` sits from its category button, in pixels along the opening (0 for the slots
--- next to it); nil for a slot never laid.
--- @return number|nil
function BL.SlotOffset(s) return offsets[s] and offsets[s].off end

--- Where flyout slot `s` was laid: the flyout corner it hangs from and its x, y from that corner (the
--- suite's read, since the kit's frames record no anchors); nil for a slot never laid.
--- @return string|nil, number|nil, number|nil
function BL.SlotPlace(s)
    local o = offsets[s]
    if o then return o.corner, o.x, o.y end
end

--- The flyout pool's size (parked plus out).
function BL.PoolSize()
    if not flyPool then return 0 end
    local free, active = Pool.Counts(flyPool)
    return free + active
end
