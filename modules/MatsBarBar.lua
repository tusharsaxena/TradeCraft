local _, NS = ...
-- modules/MatsBarBar.lua — NS.MatsBarBar, the mats bar's "bar" layout (the plan's M6, the design's
-- §6.5): one button per held category, in bar.order, showing its most-held mat's icon and the
-- category's total with its name under it, in one row or one column (bar.orientation); and the
-- category's FLYOUT.
--
-- THE FLYOUT (v0.2.0's M7, ConsumableMaster's macro-bar flyout as a look) is one frame, a child of the
-- bar (so it takes the bar's scale and opacity), on the bar's backdrop, holding every held item of the
-- category and nothing else: no header and no hint line (each slot's tooltip carries the hints). Up to
-- C.MATS_BAR.FLY_COLUMN_MAX items stand in one column, more in rows of FLY_COLS (BL.FlyoutLayout), the
-- items most held first, the first nearest the button: the bottom slot when it opens upward, the top
-- when downward, and on a vertical bar the shape turns sideways so the first column is the nearest.
-- It is clamped to the screen. It opens over the button it belongs to: upward when the button sits
-- in the screen's lower half and downward in the upper half; a vertical bar opens it to the side away
-- from the nearer screen edge. bar.flyout "hover" opens it on pointing at a category and closes it
-- a short grace after the pointer has left the button, the flyout and its slots, and opens on a hover
-- out of combat only; "click" opens and
-- closes it on a click, and a click with Shift or Alt still acts on the category's top item. A
-- rebuild while it is open re-opens it on the same category (or closes it when that category went).
-- While it is open it listens for GLOBAL_MOUSE_DOWN, and a press outside it and its category button
-- closes it in either mode. It sits one strata above the bar (LAYERS.STRATA.HUD_POPUP), set once.
--
-- Its slots come from a pool of its own (LibKa0s-Pool-1.0 through NS.Pool) and are painted and
-- clicked as every slot is (modules/MatsBarSlot.lua). Nothing here is protected.

NS.MatsBarBar = NS.MatsBarBar or {}
local BL = NS.MatsBarBar
local L, C = NS.L, NS.Constants
local BAR, LAYERS = C.MATS_BAR, C.LAYERS
local Pool = NS.Pool

local fly, flyPool
local open = {}          -- the open flyout: key, button, direction
local hovered = {}       -- the frames the pointer is over (button, flyout, its slots)
local closeTimer
local MOUSE_DOWN = "GLOBAL_MOUSE_DOWN"   -- heard only while the flyout is open (frame-layering-§4)
local laid = {}          -- category key -> { button, cat }, as last laid
local offsets = setmetatable({}, { __mode = "k" })   -- flyout slot -> { off, corner, x, y } as laid

-- ── the bar ─────────────────────────────────────────────────────────────────────────────────

--- Lay `model` as one button per category (MB.Look's `look`); answers the bar's width and height.
--- @return number, number
function BL.Lay(model, look)
    local MB = NS.MatsBar
    local size, gap = look.size, look.gap
    local labelH = look.labels and BAR.LABEL_H or 0
    local stepX, stepY = size + gap, size + labelH + gap
    laid = {}
    for i, cat in ipairs(model) do
        local b = MB.Acquire("cat")
        NS.MatsBarSlot.Paint(b, cat.top.itemID, cat.total, look, { kind = "cat", cat = cat, itemID = cat.top.itemID, n = cat.total })
        b.label:SetText(look.labels and L[cat.key] or "")
        b.label:SetWidth(stepX)        -- one step wide, one line: never over the next button's label
        b.label:SetWordWrap(false)
        MB.Place(b, look.vertical and 0 or (i - 1) * stepX, look.vertical and (i - 1) * stepY or 0)
        laid[cat.key] = { button = b, cat = cat }
    end
    BL.Reconcile()
    local n = math.max(#model, 1)
    local w = look.vertical and size or n * stepX - gap
    local h = look.vertical and n * stepY - gap or size + labelH
    return w + 2 * BAR.PAD, h + 2 * BAR.PAD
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
    NS.MatsBarSlot.Backdrop(f)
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

-- Which way the flyout opens from `btn`: up or down on a horizontal bar, right or left on a vertical one.
local function direction(btn)
    if NS.GetSetting("bar.orientation") == "vertical" then return lowSide(btn, "x") and "right" or "left" end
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

local function anchor(btn, dir)
    local a = ANCHOR[dir]
    local drop = (dir == "down" and NS.GetSetting("bar.labels") == true) and BAR.LABEL_H or 0
    fly:ClearAllPoints()
    fly:SetPoint(a[1], btn, a[2], a[3] * BAR.FLY_GAP, a[4] * (BAR.FLY_GAP + drop))
end

--- The flyout's shape for `n` items: one column up to FLY_COLUMN_MAX, else rows of FLY_COLS (the
--- shape opening up or down; a vertical bar's flyout turns it sideways).
--- @param n number
--- @return table { cols, rows }
function BL.FlyoutLayout(n)
    n = math.max(0, math.floor(tonumber(n) or 0))
    if n <= BAR.FLY_COLUMN_MAX then return { cols = 1, rows = n } end
    return { cols = BAR.FLY_COLS, rows = math.ceil(n / BAR.FLY_COLS) }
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

local function byCount(a, b)
    if a.n ~= b.n then return a.n > b.n end
    return a.itemID < b.itemID
end

-- The category's items, most held first, the first nearest the button; answers the flyout's size.
local function laySlots(cat, look, dir)
    local items = {}
    for i, it in ipairs(cat.items) do items[i] = it end
    table.sort(items, byCount)
    local shape = BL.FlyoutLayout(#items)
    local step = look.size + look.gap
    Pool.ReleaseAll(flyPool)
    for i, it in ipairs(items) do
        local s = Pool.Acquire(flyPool, function() return NS.MatsBarSlot.New(fly) end)
        NS.MatsBarSlot.Paint(s, it.itemID, it.n, look, { kind = "item", itemID = it.itemID, n = it.n, cat = cat.key })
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
    fly:SetSize(laySlots(cat, NS.MatsBar.Look(), dir))
    anchor(btn, dir)
    fly:Show()
    fly:RegisterEvent(MOUSE_DOWN)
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
end

--- GLOBAL_MOUSE_DOWN while the flyout is open: a press anywhere but the flyout (its slots inside it)
--- and its own category button closes it. That button's press is its toggle's to handle; there is
--- no full-screen click catcher (frame-layering-§4).
function BL.OutsidePress()
    if not (open.key and fly and fly:IsShown()) then return end
    if fly:IsMouseOver() or (open.button and open.button:IsMouseOver()) then return end
    BL.Close()
end

--- bar.flyout "click": a click on a category opens its flyout, or closes it when it is the open one.
function BL.Toggle(btn, cat)
    if fly and fly:IsShown() and open.key == cat.key then return BL.Close() end
    BL.Open(btn, cat)
end

--- The pointer entered (`on`) or left a button, the flyout or one of its slots. With bar.flyout
--- "hover", the flyout closes FLY_GRACE seconds after the pointer is over none of them.
function BL.Hover(f, on)
    if on then
        hovered[f] = true
        cancelClose()
        return
    end
    hovered[f] = nil
    if NS.GetSetting("bar.flyout") == "click" or next(hovered) ~= nil or not open.key then return end
    cancelClose()
    closeTimer = NS.addon:ScheduleTimer(function()
        closeTimer = nil
        if next(hovered) == nil then BL.Close() end
    end, BAR.FLY_GRACE)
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
