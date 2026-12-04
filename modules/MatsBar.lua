local addonName, NS = ...
-- modules/MatsBar.lua — NS.MatsBar, the mats bar HUD (the plan's M6, the design's §6.5): the model
-- (a bag scan grouped by mat category), the host frame with its lock, move, scale, opacity and
-- visibility through the Master controls, its drag strip and test strip, the slot buttons both
-- layouts draw and what a click on one does, the hidden list and the category order, and the `bar`
-- verb's act (the launcher's "Mats bar" entry runs that verb).
--
-- THE MODEL is the bags (NS.Compat.BagItems: bags 0..4 and the reagent bag, every stack summed),
-- kept to the items NS.Classify:MatCategory places (the seed, or a trade good), less bar.hidden,
-- grouped by category in bar.order, each category's items most-held first: { { key, total, top,
-- items } }, empty categories dropped. It is scanned once per bag generation (NS.Counts bumps it on
-- a debounced BAG_UPDATE_DELAYED and sends BAGS_CHANGED, which refreshes the bar) and again after a
-- setting changes. Test mode's sample replaces it while test mode is on.
--
-- THE LAYOUTS: bar.layout "bar" is modules/MatsBarBar.lua (one button per category and its flyout),
-- "grid" modules/MatsBarGrid.lua (one row per category). Both draw from three LibKa0s-Pool-1.0
-- pools held here (category buttons, item slots, grid labels): a rebuild releases every pool and
-- the layout acquires what it needs, so a layout switch makes no new frame once both have drawn.
--
-- A SLOT: its item's icon (the question mark while the client has not cached the item, whose data
-- is asked for once a session; ITEM_DATA_LOAD_RESULT for an item the painted bar waits on repaints
-- it once, next frame: Review Focus 2), its count, and the item's tooltip. A click opens the Mats
-- tree on the item in "used in" mode, Shift+click puts its link in chat, Alt+click hides it. What a
-- slot shows sits in a weak-keyed side table, never on the button.
--
-- Nothing here is protected: the bar, its buttons and its flyout are plain frames, never a secure
-- template, and no click calls a protected API, so the bar works the same in combat.

NS.MatsBar = NS.MatsBar or {}
local MB = NS.MatsBar
local L, C = NS.L, NS.Constants
local BAR, LAYERS = C.MATS_BAR, C.LAYERS
local Compat = NS.Compat
local Pool = NS.Pool
local bracket = NS.PerfBracket   -- one `key` perf bracket (core/PerfSetup.lua)
local Tip = LibStub and LibStub("LibKa0s-Tooltip-1.0", true)

local frame
local pools = {}                                      -- name -> pool, built with the frame
local slotInfo = setmetatable({}, { __mode = "k" })   -- button -> { kind, itemID, n, cat }
local memo = {}                                       -- the scanned model and its bag generation
local requested, pending = {}, {}                     -- item loads asked for; ids the painted bar waits on
local queued = false                                  -- a repaint waits for the next frame
local combatEdge                                      -- the last combat edge seen (nil before any)

local VALID = {}
for _, key in ipairs(C.CATEGORIES) do VALID[key] = true end

-- ── state ───────────────────────────────────────────────────────────────────────────────────

local function barStore()
    local p = NS.db and NS.db.profile
    return type(p) == "table" and type(p.bar) == "table" and p.bar or nil
end

-- The Master controls' visibility (options-ui-§15), read against the combat state. Inside the
-- PLAYER_REGEN_DISABLED handler InCombatLockdown() is still false (events-frames-taint-§2, the
-- combat-start edge), so the last edge the bar saw counts too.
local function visibleNow()
    local mode = NS.GetSetting("visibility")
    if mode == "never" then return false end
    local fighting = Compat.InCombatLockdown() or combatEdge == true
    if mode == "inCombat" then return fighting end
    if mode == "outOfCombat" then return not fighting end
    return true
end

local function copy(t)
    local out = {}
    for k, v in pairs(type(t) == "table" and t or {}) do out[k] = v end
    return out
end

-- ── the model ───────────────────────────────────────────────────────────────────────────────

--- The category order both layouts share: bar.order's valid keys, each once, then any key it
--- lacks in the default order (an older or hand-edited list still lists every category).
--- @return table
function MB.Order()
    local seen, out = {}, {}
    local stored = NS.GetSetting("bar.order")
    for _, key in ipairs(type(stored) == "table" and stored or {}) do
        if VALID[key] and not seen[key] then
            seen[key] = true
            out[#out + 1] = key
        end
    end
    for _, key in ipairs(C.CATEGORIES) do
        if not seen[key] then out[#out + 1] = key end
    end
    return out
end

local function byCount(a, b)
    if a.n ~= b.n then return a.n > b.n end
    return a.itemID < b.itemID
end

-- The held mats by category: category -> { { itemID, n } }, hidden items and non-mats left out.
local function bucketize(held, hidden)
    local buckets = {}
    for id, n in pairs(held) do
        local cat = not hidden[id] and NS.Classify:MatCategory(id)
        if cat then
            buckets[cat] = buckets[cat] or {}
            table.insert(buckets[cat], { itemID = id, n = n })
        end
    end
    return buckets
end

local function scan()
    local hidden = NS.GetSetting("bar.hidden")
    local buckets = bucketize(Compat.BagItems(), type(hidden) == "table" and hidden or {})
    local out = {}
    for _, key in ipairs(MB.Order()) do
        local items = buckets[key]
        if items then
            table.sort(items, byCount)
            local total = 0
            for _, it in ipairs(items) do total = total + it.n end
            out[#out + 1] = { key = key, total = total, top = items[1], items = items }
        end
    end
    return out
end

--- The bar's model: held categories in bar.order, each { key, total, top = { itemID, n }, items },
--- hidden items removed and empty categories dropped (the plan's M6). Test mode's sample while test
--- mode is on. Scanned once per bag generation; a setting change scans again.
--- @return table
function MB.Model()
    if NS.IsTestMode() then return NS.TestMode.BarModel() end
    local gen = NS.Counts:Generation()
    if memo.gen ~= gen or not memo.model then memo.gen, memo.model = gen, scan() end
    return memo.model
end

--- Whether the bar should be on screen now: standing up, and either test mode or the bar switched
--- on and visible by the Master controls.
--- @return boolean
function MB.Wanted()
    if NS.IsStoodDown() then return false end
    if NS.IsTestMode() then return true end
    return NS.GetSetting("bar.enabled") == true and visibleNow()
end

-- ── position: drag-only state, written here alone (profile.bar.point, no default) ───────────

local function savePoint()
    local store = barStore()
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    if store and point then store.point = { point, relativePoint, x, y } end
end

local function applyPoint()
    local store = barStore()
    local pt = store and store.point
    frame:ClearAllPoints()
    if type(pt) == "table" and type(pt[1]) == "string" then
        frame:SetPoint(pt[1], UIParent, pt[2] or pt[1], tonumber(pt[3]) or 0, tonumber(pt[4]) or 0)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

-- ── the slots ───────────────────────────────────────────────────────────────────────────────

local function locked() return NS.GetSetting("locked") == true end

-- An item's icon and name, the question mark for an uncached one (its data asked for once a
-- session, and the painted bar waits on it).
local function itemLook(itemID)
    local icon, name = Compat.ItemIcon(itemID), Compat.ItemName(itemID)
    if not (icon and name) then
        pending[itemID] = true
        if not requested[itemID] then
            requested[itemID] = true
            Compat.RequestItem(itemID)
        end
    end
    return icon or NS.TreeModel.PLACEHOLDER_ICON, name
end

--- The item's name as a slot's tooltip and the grid's name sort read it: the client's cached
--- name, or nil while it is loading.
MB.ItemName = function(itemID) return Compat.ItemName(itemID) end

local function hideTip(self)
    if Tip and type(Tip.HideFor) == "function" then Tip.HideFor(nil, self) end
end

-- What a slot's tooltip opens beside: the whole bar, or the bar and its open flyout (main first)
-- for a slot inside the flyout, so it covers no neighboring slot.
local function tipGroup(self)
    local fly = NS.MatsBarBar.Flyout()
    if fly and fly:IsShown() and self:GetParent() == fly then return { frame, fly } end
    return frame
end

-- An item slot's tooltip (LibKa0s-Tooltip-1.0's body placement: beside the bar, right when it fits,
-- else left; standalone-windows Tooltip placement): the name, the count and the hint.
local function showTip(self, info)
    if not (Tip and type(Tip.ShowLines) == "function") then return end
    local name = MB.ItemName(info.itemID) or L["Loading item %d"]:format(info.itemID)
    local lines = { L["Held: %d"]:format(info.n or 0), L[info.cat or "Other"],
                    L["Click: mats tree \"used in\" · Shift-click: link · Alt-click: hide"] }
    Tip.ShowLines(self, name, lines, "body", { skin = NS.Skin, group = tipGroup(self) })
end

local function onEnter(self)
    local info = slotInfo[self]
    if not info or NS.IsStoodDown() then return end
    if info.kind == "cat" then
        if NS.GetSetting("bar.flyout") ~= "click" then NS.MatsBarBar.Open(self, info.cat) end
    else
        showTip(self, info)
    end
    NS.MatsBarBar.Hover(self, true)
end

local function onLeave(self)
    hideTip(self)
    NS.MatsBarBar.Hover(self, false)
end

-- Left clicks only: the plan defines plain, Shift and Alt left clicks; any other button does nothing.
local function onClick(self, button)
    local info = slotInfo[self]
    if button ~= "LeftButton" or not info or NS.IsStoodDown() then return end
    local alt, shift = Compat.Modifiers()
    if info.kind == "cat" and not (alt or shift) and NS.GetSetting("bar.flyout") == "click" then
        return NS.MatsBarBar.Toggle(self, info.cat)
    end
    MB.ClickItem(info.itemID, alt, shift)
end

--- A slot button on `parent` (both layouts and the flyout build theirs here): the icon, the count
--- at its bottom right, a label under it, and the three scripts. Plain, never a secure template.
--- @param parent table
--- @return table button
function MB.NewButton(parent)
    local b = CreateFrame("Button", nil, parent)
    b:RegisterForClicks("LeftButtonUp")
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints(b)
    b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    b.count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
    b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.label:SetPoint("TOP", b, "BOTTOM", 0, -1)
    NS.Skin.Text(b.label, "body")
    b:SetScript("OnEnter", onEnter)
    b:SetScript("OnLeave", onLeave)
    b:SetScript("OnClick", onClick)
    return b
end

--- Paint one slot: `itemID`'s icon at look.size, `n` when look.counts, no label (the bar layout
--- writes a category's), and what a click on it acts on (`info`: kind "cat" or "item", itemID, n,
--- cat).
function MB.PaintButton(b, itemID, n, look, info)
    b:SetSize(look.size, look.size)
    b.icon:SetTexture((itemLook(itemID)))
    b.count:SetText(look.counts and tostring(n) or "")
    b.label:SetText("")
    slotInfo[b] = info
end

--- What one of the host's pools hands out: "cat" (a category button), "slot" (a grid item) or
--- "label" (a grid row's name), shown.
--- @param name string
--- @return table
function MB.Acquire(name)
    local p = pools[name]
    if name == "label" then
        return Pool.Acquire(p, function()
            local fs = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            NS.Skin.Text(fs, "body")
            return fs
        end)
    end
    return Pool.Acquire(p, function() return MB.NewButton(frame) end)
end

--- Put `obj` at (x, y) inside the bar's padding, from its top left.
function MB.Place(obj, x, y)
    obj:ClearAllPoints()
    obj:SetPoint("TOPLEFT", frame, "TOPLEFT", BAR.PAD + x, -(BAR.PAD + y))
end

--- The look both layouts read: icon size, spacing, direction, counts, labels and the grid's sort.
--- @return table
function MB.Look()
    return {
        size = NS.GetSetting("bar.iconSize"), gap = NS.GetSetting("bar.spacing"),
        vertical = NS.GetSetting("bar.orientation") == "vertical",
        counts = NS.GetSetting("bar.counts") == true, labels = NS.GetSetting("bar.labels") == true,
        sort = NS.GetSetting("bar.gridSort"),
    }
end

-- ── the clicks ──────────────────────────────────────────────────────────────────────────────

-- Shift+click: the item's link into the open chat box. Says why when it cannot: the item is not
-- cached yet (its data is asked for), or no chat box is open.
local function linkItem(itemID)
    local link = Compat.ItemLink(itemID)
    if not link then
        Compat.RequestItem(itemID)
        NS.Print(L["Item %d is still loading. Shift-click it again in a moment."]:format(itemID))
        return false
    end
    if Compat.InsertLink(link) then return true end
    NS.Print(L["Open the chat box to link %s."]:format(link))
    return false
end

--- A slot's click on `itemID`: Alt hides it (and says where to bring it back), Shift links it in
--- chat, a plain click opens the Mats tree on it in "used in" mode.
function MB.ClickItem(itemID, alt, shift)
    if alt then
        if MB.HideItem(itemID) then
            NS.Print(L["%s is hidden from the mats bar. Unhide it on the Mats bar settings page."]:format(
                MB.ItemName(itemID) or L["Item %d"]:format(itemID)))
        end
        return
    end
    if shift then
        linkItem(itemID)
        return
    end
    NS.MatsBarBar.Close()
    NS.TreeWindow.ShowItem(itemID, "usedIn")
end

--- Hide `itemID` from the bar (bar.hidden, through the seam). Answers whether the write landed.
--- @return boolean
function MB.HideItem(itemID)
    if type(itemID) ~= "number" then return false end
    local hidden = copy(NS.GetSetting("bar.hidden"))
    hidden[itemID] = true
    return (NS.SetByPath("bar.hidden", hidden))
end

--- Show `itemID` on the bar again (the Mats bar page's Hidden mats list). Answers whether it landed.
--- @return boolean
function MB.UnhideItem(itemID)
    local hidden = copy(NS.GetSetting("bar.hidden"))
    if hidden[itemID] == nil then return false end
    hidden[itemID] = nil
    return (NS.SetByPath("bar.hidden", hidden))
end

--- Move the category at place `from` of bar.order to place `to` (the Mats bar page's drag list,
--- LibKa0s-Widgets-1.0 ReorderList's onMove), writing the whole order through the seam. Answers
--- whether it moved: a drop where it started, or a place outside the list, writes nothing.
--- @param from number
--- @param to number
--- @return boolean
function MB.MoveCategoryTo(from, to)
    local order = MB.Order()
    from, to = tonumber(from), tonumber(to)
    if not (from and to and order[from] and order[to]) or from == to then return false end
    local key = table.remove(order, from)
    table.insert(order, to, key)
    return (NS.SetByPath("bar.order", order))
end

--- Move category `key` `delta` places in bar.order. Answers whether it moved.
--- @return boolean
function MB.MoveCategory(key, delta)
    local at
    for i, k in ipairs(MB.Order()) do if k == key then at = i end end
    return at ~= nil and MB.MoveCategoryTo(at, at + (tonumber(delta) or 0))
end

-- ── building ────────────────────────────────────────────────────────────────────────────────

-- The unlocked bar's strip: LibKa0s-Widgets-1.0's DragHandle, the brand centered and its three
-- marks (`?`, settings, X). The X turns the bar off (bar.enabled) and says how to bring it back.
-- Nil on a build without the widget: the bar's body still drags while unlocked.
local function buildHandle(f)
    return NS.Widgets.DragHandle(f, {
        name      = BAR.NAME .. "Handle",
        label     = L["Mats bar"],
        moveFrame = f,
        owner     = addonName,
        helpIcon  = NS.Icon("info"),
        canDrag   = function() return not locked() end,
        onDragStop = function() savePoint() end,
        openSettings = function() NS.OpenOptionsPanel("bar") end,
        onClose   = function()
            MB.Toggle(false)
            NS.Print(L["Mats bar hidden. Turn it back on with /tc bar."])
        end,
        place     = { extent = f },
        tooltip   = { title = C.BRAND, body = { L["Drag to move the mats bar."] } },
        helpTooltip = {
            title  = L["Mats bar"],
            body   = { L["Drag this handle, or the bar itself, to move the bar."] },
            footer = { L["Lock the bar to hide this handle: /tc lock."] },
        },
    })
end

-- The test-mode marker (preview-mode), docked on the drag strip's side (`dock = "anchor"`).
local function buildStrip(f)
    return NS.Widgets.TestStrip(f, {
        text   = L["Test mode: the bar shows sample mats."],
        icon   = NS.Icon("info"),
        owner  = addonName,
        onEnd  = function() NS.ToggleTestMode() end,
        dock   = "anchor",
        handle = f.handle,
    })
end

local function build()
    local f = CreateFrame("Frame", BAR.NAME, UIParent, "BackdropTemplate")
    f:SetFrameStrata(LAYERS.STRATA.HUD)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) if not locked() then self:StartMoving() end end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        savePoint()
    end)
    -- bar.flyout "click": a click on the bar's body (not a button) closes the open flyout.
    f:SetScript("OnMouseDown", function()
        if NS.GetSetting("bar.flyout") == "click" then NS.MatsBarBar.Close() end
    end)
    f:SetSize(BAR.MIN_WIDTH, NS.GetSetting("bar.iconSize") + 2 * BAR.PAD)
    f:Hide()
    frame = f
    pools.cat, pools.slot, pools.label = Pool.New(), Pool.New(), Pool.New()
    applyPoint()
    NS.Skin.Panel(f)
    f.handle = buildHandle(f)
    if f.handle then
        f.handle:SetFrameLevel(f:GetFrameLevel() + LAYERS.LEVEL.HANDLE)
        f.handle:Hide()
    end
    f.strip = buildStrip(f)
    if f.strip then f.strip:Hide() end
    return f
end

local function ensureFrame()
    return frame or build()
end

-- ── painting ────────────────────────────────────────────────────────────────────────────────

-- Release every pool and lay the model in bar.layout; size the bar to what was laid (an empty bar
-- keeps its least width so the unlocked drag strip can be placed).
local function lay(model)
    for _, p in pairs(pools) do Pool.ReleaseAll(p) end
    local look = MB.Look()
    local w, h
    if NS.GetSetting("bar.layout") == "grid" then
        NS.MatsBarBar.Close()
        w, h = NS.MatsBarGrid.Lay(model, look)
    else
        w, h = NS.MatsBarBar.Lay(model, look)
    end
    if #model == 0 then w = math.max(w, BAR.MIN_WIDTH) end
    frame:SetSize(w, h)
end

local function paint()
    pending = {}
    local model = MB.Model()
    lay(model)
    local unlocked = not locked()
    frame:SetScale(NS.GetSetting("scale"))
    frame:SetAlpha(NS.GetSetting("alpha"))
    frame:SetShown(#model > 0 or unlocked)
    if not frame:IsShown() then NS.MatsBarBar.Close() end
    if frame.handle then frame.handle:SetShown(unlocked and frame:IsShown()) end
    if frame.strip then frame.strip:SetShown(NS.IsTestMode() and frame:IsShown()) end
end

--- Rebuild the bar from the current state, or hide it while it is not wanted. One `bar` bracket.
function MB.Refresh()
    if not MB.Wanted() then
        if frame then frame:Hide() end
        NS.MatsBarBar.Close()
        return
    end
    ensureFrame()
    bracket("bar", paint)
end

-- ── the surface the verbs, the launcher, the settings and the suites call ───────────────────

function MB.Frame() return frame end

function MB.IsShown() return frame ~= nil and frame:IsShown() == true end

-- The shown objects one pool has out, in acquire order.
local function shown(name)
    local out = {}
    local p = pools[name]
    for _, obj in ipairs(p and p.active or {}) do if obj:IsShown() then out[#out + 1] = obj end end
    return out
end

--- The category buttons on screen now (the bar layout), in model order.
function MB.Icons() return shown("cat") end

--- The grid's item slots on screen now, row by row.
function MB.Slots() return shown("slot") end

--- The grid's rows as last laid: { { key, label, items = { itemID... } } }.
function MB.GridRows() return NS.MatsBarGrid.Rows() end

--- Every pool's size (parked plus out), the flyout's included: a layout switch must not grow them.
--- @return table
function MB.PoolSizes()
    local out = {}
    for name, p in pairs(pools) do
        local free, active = Pool.Counts(p)
        out[name] = free + active
    end
    out.flyout = NS.MatsBarBar.PoolSize()
    return out
end

--- Re-apply the stored scale, opacity, lock, position, look and visibility (a setting, a Master
--- control, a profile switch, a combat edge). A setting may change the model, so it is scanned again.
function MB.ApplySettings()
    memo.model = nil
    if frame then applyPoint() end
    MB.Refresh()
end

--- `/tc bar` and the launcher's "Mats bar" entry: switch the bar on or off (bar.enabled) through
--- the one write seam. Refused while stood down. Answers the new state.
--- @param on boolean|nil the state to set; nil flips it
--- @return boolean
function MB.Toggle(on)
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) return NS.GetSetting("bar.enabled") == true end
    if on == nil then on = NS.GetSetting("bar.enabled") ~= true end
    NS.SetByPath("bar.enabled", on and true or false)
    return NS.GetSetting("bar.enabled") == true
end

--- Write bar.layout ("bar" or "grid") through the seam: what the Mats bar page's Layout row and
--- `/tc set bar.layout <bar|grid>` write. Takes both call forms, MB.SetLayout(v) and MB:SetLayout(v).
--- @return boolean ok
function MB.SetLayout(a, b)
    local layout = (a == MB) and b or a
    return (NS.SetByPath("bar.layout", layout))
end

--- Master controls' Reset position: the bar back to the screen's center.
function MB.ResetPosition()
    local store = barStore()
    if store then store.point = nil end
    if frame then applyPoint() end
end

--- The stand-down: the bar and its flyout come down with the addon (slash-commands-§7).
function MB.StandDown()
    if frame then frame:Hide() end
    NS.MatsBarBar.Close()
end

-- ── wiring ──────────────────────────────────────────────────────────────────────────────────

-- A combat edge moves the visibility ladder; an item the painted bar waits on repaints it once.
NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_DISABLED", "OnMatsBarCombat" }
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_ENABLED", "OnMatsBarCombat" }
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "ITEM_DATA_LOAD_RESULT", "OnMatsBarItemData" }

function NS.addon:OnMatsBarCombat(event)
    combatEdge = event == "PLAYER_REGEN_DISABLED"
    MB.Refresh()
end

-- An item's data arrived: one repaint next frame when the painted bar waits on it. A failed load
-- repaints nothing (the item was asked for once and is not asked for again).
function NS.addon:OnMatsBarItemData(_, itemID, success)
    if success ~= true or not pending[itemID] or queued then return end
    queued = true
    NS.addon:ScheduleTimer(function()
        queued = false
        MB.Refresh()
    end, 0)
end

-- The bags changed (NS.Counts' debounced bump): a new generation, so the model scans again.
local target = NS.NewBusTarget()
if target then target:RegisterMessage(NS.MSG.BAGS_CHANGED, function() MB.Refresh() end) end

-- The stand-down cancels every timer (core/TradeCraft.lua): forget the queued repaint and the
-- session's item requests with it.
NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    queued = false
    combatEdge = nil
    requested, pending = {}, {}
    memo.model = nil
end
