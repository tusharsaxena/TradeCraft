local addonName, NS = ...
-- settings/LocationList.lua — the Mats bar page's Locations list (MA-05,
-- docs/superpowers/specs/2026-12-24-matsbar-account-design.md): one drag list, a row a location the
-- account-wide bar counts, each row the library's drag handle and an enabled checkbox carrying the
-- location's label and hint. Dragging a row writes the whole order (bar.whereOrder, the priority a mat
-- ranks by); the box writes that location's tick (bar.where.<key>). A port of Ka0s Search Master's
-- settings/SectionList.lua (its Sections list, FU-IS-SECTLIST), kept the same shape so a fix in one
-- reads across to the other; the spec is settings/PageMatsBarItems.lua's.
--
--   Settings.LocationList.Moved(order, from, to)   a fresh order with one entry moved (pure)
--   Settings.LocationList.Move(spec, from, to)     move one location and store the whole order
--   Settings.LocationList.Toggle(spec, key, on)    store one location's tick
--   Settings.LocationList.Render(ctx, spec)        the help, then the list
--   Settings.LocationList.Park(ctx)                end a drag in flight, park the host off its placeholder
--
-- A spec: `{ orderPath, sections = { { key, label, tip } }, pathOf = fn(key) -> the tick's path,
-- order = fn() -> the order the bar reads (known keys once each), disabled = fn() -> the boxes dimmed,
-- why = fn() -> the tooltip's tail while dimmed, help = the one-line help }`.
--
-- Two departures from the Search Master list, both for this addon's seams: every write goes through
-- NS.SetByPath (the one write seam, architecture-§5), and a box reads ticked unless its path stores
-- false, as NS.MatsBar.Locations reads it, so a profile that predates bar.where draws every row ticked.
-- The tooltip is a function (LibKa0s#133) so it ends with why the row is dimmed while it is: the
-- account count off, no source, or the bar off (options-ui-§21, Dependent rows).
--
-- THE ROW. LibKa0s-Widgets-1.0's ReorderPool (options-ui-§18, LibKa0s#161) owns the row frames, their
-- handles and boxes, made once and bound again on every repaint. Each row is dressed once (`create`)
-- with one AceGUI CheckBox, painted in the panel's skin as every other row's box (NS.SkinPaintAce), its
-- frame parented to the row past the handle's gutter: the box and its label are the row's content, so
-- a click on the label ticks it too. `bind` points the row at the location the bar ranks `i`th: the
-- box's label, value and dimming, and its tooltip (attached again only when the row's location
-- changed). Every script reads the row's location at fire time (`row.key`), never an upvalue. The list
-- is never released while the page lives (Park keeps it), so the boxes are never handed back to AceGUI.
--
-- COMBAT. A box and a drop are writes the page's combat cover may not see first: each asks the Options
-- instance's refusal (O.RefuseInCombat, options-ui-§2) and, refused, writes nothing; the box goes back
-- to the stored value.
--
-- THE HOST IS BUILT ONCE and re-parented to a fresh AceGUI placeholder on each render; the
-- placeholder's OnRelease parks it (options-ui-§19), as the Order tab's list is (settings/PageMatsBar.lua,
-- whose Park parks both). One list a page: `ctx.tcLocationOrder` (the host, its pool's rows in `rows`
-- for the suites) and `ctx.tcLocationList` (the list).
--
-- LOAD-BEARING: after settings/RowMakers.lua (NS.Settings, read at FILE SCOPE) and before
-- settings/PageMatsBarItems.lua, whose tab renders through it.

local Settings = NS.Settings
local L        = NS.L

local LL = {}
Settings.LocationList = LL

LL.ROW_H  = 24   -- a row's box
LL.STRIDE = 28   -- top of a row to the next row's top: the drop arithmetic's step
local HANDLE_W_FALLBACK = 30
local CHECK_GAP = 6
local RIGHT_PAD = 4

local function H() return NS.Helpers end

local function widgets()
    local W = NS.Widgets
    return (W and type(W.ReorderPool) == "function") and W or nil
end

local function gutter()
    local W = widgets()
    return (W and W.ROW_BOX and W.ROW_BOX.HANDLE_W) or HANDLE_W_FALLBACK
end

local function sectionOf(spec, key)
    for _, s in ipairs(spec.sections) do
        if s.key == key then return s end
    end
    return { key = key, label = tostring(key), tip = "" }
end

local function isDisabled(spec) return spec.disabled ~= nil and spec.disabled() == true end

-- True, having printed the library's notice, while the panel is combat-locked.
local function refused(kind, subject)
    local h = H()
    return h ~= nil and type(h.RefuseInCombat) == "function" and h.RefuseInCombat(kind, subject) == true
end

-- ── pure ────────────────────────────────────────────────────────────────────────────────────

--- `order` with its `from`th entry moved to `to` (a fresh table; `order` is not changed). An index
--- outside the list leaves the order as it was.
--- @param order table
--- @param from number
--- @param to number
--- @return table
function LL.Moved(order, from, to)
    local out = {}
    for i, key in ipairs(order) do out[i] = key end
    if type(from) ~= "number" or type(to) ~= "number" or not out[from] then return out end
    local key = table.remove(out, from)
    table.insert(out, math.max(1, math.min(#out + 1, to)), key)
    return out
end

-- ── the writes ──────────────────────────────────────────────────────────────────────────────

--- Move one location and store the whole order through the seam. Answers the seam's answer; false,
--- having written nothing, in combat.
--- @param spec table
--- @param from number
--- @param to number
--- @return boolean
function LL.Move(spec, from, to)
    if from == to then return true end
    if refused("move", spec.orderPath) then return false end
    return (NS.SetByPath(spec.orderPath, LL.Moved(spec.order(), from, to))) and true or false
end

--- Store location `key`'s tick through the seam. Answers the seam's answer; false, having written
--- nothing, in combat.
--- @param spec table
--- @param key string
--- @param on boolean
--- @return boolean
function LL.Toggle(spec, key, on)
    local path = spec.pathOf(key)
    if refused("toggle", path) then return false end
    return (NS.SetByPath(path, on and true or false)) and true or false
end

-- ── the list ────────────────────────────────────────────────────────────────────────────────

-- A row's box, made once per pooled row (the list's `create`): an AceGUI CheckBox on the row, past the
-- handle's gutter, its writes through the spec.
local function createRow(t, spec, row)
    local cb = NS.AceGUI:Create("CheckBox")
    NS.SkinPaintAce(cb)
    cb.frame:SetParent(row)
    cb.frame:ClearAllPoints()
    cb.frame:SetPoint("LEFT", row, "LEFT", gutter() + CHECK_GAP, 0)
    cb.frame:SetPoint("RIGHT", row, "RIGHT", -RIGHT_PAD, 0)
    cb.frame:Show()
    cb:SetCallback("OnValueChanged", function(_, _, value)
        local key = row.key
        if key then LL.Toggle(spec, key, value) end
        if t.list then t.list:Refresh() end
    end)
    row.check = cb
end

-- The row's tooltip body, read when the pointer arrives: the hint, then why the row is dimmed.
local function tipFor(spec, s)
    return function()
        if not isDisabled(spec) or spec.why == nil then return s.tip end
        return L["%s %s"]:format(s.tip, spec.why())
    end
end

-- Row `i` names the location the bar ranks `i`th (the list's `bind`); answers the drag ghost's words.
local function bindRow(spec, row, i)
    local key = spec.order()[i]
    local s = sectionOf(spec, key)
    row.key = key
    local cb = row.check
    cb:SetLabel(s.label)
    cb:SetValue(NS.GetSetting(spec.pathOf(key)) ~= false)
    cb:SetDisabled(isDisabled(spec))
    if row.tipKey ~= key then
        row.tipKey = key
        local h = H()
        if type(h.AttachTooltip) == "function" then h.AttachTooltip(cb, s.label, tipFor(spec, s)) end
    end
    return { ghostText = s.label, draggable = true }
end

-- The host and its one list, built once (ReorderPool, LibKa0s#161): a drop stores the new order and
-- binds the rows again. `t.rows` is the pool (top to bottom), for the suites. Without the pool (a
-- library-absent load) the host stays empty: the accepted degradation, as the Order tab's.
local function buildHost(ctx, spec)
    local host = CreateFrame("Frame", nil, ctx.panel)
    host:Hide()
    local t = { host = host, rows = {} }
    local W = widgets()
    if not W then return t end
    t.list = W.ReorderPool(host, {
        stride = LL.STRIDE, rowHeight = LL.ROW_H, owner = addonName,
        count = function() return #spec.sections end,
        handleIcon = NS.Icon("move"),
        handleTooltip = L["Drag to reorder"],
        create = function(row) createRow(t, spec, row) end,
        bind = function(row, i) return bindRow(spec, row, i) end,
        onMove = function(from, to)
            if LL.Move(spec, from, to) then t.list:Refresh() end
        end,
    })
    t.rows = t.list.frames
    return t
end

-- Bind every row again: the stored order and ticks, the dimming, the skin's colors.
local function paintRows(t)
    if t.list then t.list:Refresh() end
end

--- End a drag in flight (the list keeps its rows), then park the host: the placeholder's OnRelease
--- (a structural refresh releasing the body), the page's Park, and the suites.
--- @param ctx table
function LL.Park(ctx)
    if ctx.tcLocationList then ctx.tcLocationList:Cancel() end
    local t = ctx.tcLocationOrder
    if not t then return end
    t.host:Hide()
    t.host:SetParent(ctx.panel)
    t.host:ClearAllPoints()
end

--- The one-line help, then the list on a placeholder the height of its rows. Repainted on every
--- render and after every write (Defaults, a profile switch, `/tc set`), through the page's
--- refreshers.
--- @param ctx table
--- @param spec table
function LL.Render(ctx, spec)
    local h = H()
    local scroll = h.EnsureScroll(ctx)
    if not (scroll and NS.AceGUI) then return end
    h.TextRow(ctx, spec.help, { fontObject = "GameFontHighlightSmall", gapBelow = true }) -- the row gap above the list (LibKa0s#127)
    local holder = NS.AceGUI:Create("SimpleGroup")
    NS.SkinPaintAce(holder)
    holder:SetLayout(nil)
    holder:SetFullWidth(true)
    holder:SetHeight(LL.STRIDE * #spec.sections + 4)
    scroll:AddChild(holder)
    local t = ctx.tcLocationOrder or buildHost(ctx, spec)
    ctx.tcLocationOrder = t
    NS.SkinOnRelease(holder, function(w)
        if t.host:GetParent() == w.frame then LL.Park(ctx) end
    end)
    t.host:SetParent(holder.frame)
    t.host:ClearAllPoints()
    t.host:SetAllPoints(holder.frame)
    t.host:Show()
    paintRows(t)
    ctx.tcLocationList = t.list
    ctx.refreshers[#ctx.refreshers + 1] = function() paintRows(t) end
end
