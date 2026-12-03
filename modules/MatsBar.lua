local addonName, NS = ...
-- modules/MatsBar.lua — NS.MatsBar, the mats bar HUD (the plan's M6): the host frame, its lock,
-- move, scale, opacity and visibility through the Master controls, its drag strip and test strip,
-- and the `bar` verb's act (the launcher's "Mats bar" entry runs that verb).
--
-- THE SCAFFOLD draws one icon per held category, each with its total, from MB.Model(). The model is
-- test mode's sample while test mode is on and empty otherwise: the bag scan and the category
-- classification are the plan's M2 and M6, which fill MB.Model() and add the bar and grid layouts
-- (modules/MatsBarBar.lua, modules/MatsBarGrid.lua) and the flyouts. A locked bar with nothing to
-- show hides; an unlocked one keeps its drag strip on screen so it can be placed.
--
-- Nothing here is protected: the bar and its icons are plain frames, never a secure template, and
-- none of them calls a protected API.

NS.MatsBar = NS.MatsBar or {}
local MB = NS.MatsBar
local L, C = NS.L, NS.Constants
local BAR, LAYERS = C.MATS_BAR, C.LAYERS
local Perf, PerfParent = NS.Perf, NS.PerfParent   -- load-time upvalues (performance-§2; core/PerfSetup.lua)

local frame
local icons = {}   -- the icon buttons, built on demand and kept (the plan's M6 moves them to a Pool)

-- ── state ───────────────────────────────────────────────────────────────────────────────────

local function barStore()
    local p = NS.db and NS.db.profile
    return type(p) == "table" and type(p.bar) == "table" and p.bar or nil
end

-- The Master controls' visibility (options-ui-§15), read against the combat state.
local function visibleNow()
    local mode = NS.GetSetting("visibility")
    if mode == "never" then return false end
    local fighting = NS.Compat.InCombatLockdown()
    if mode == "inCombat" then return fighting end
    if mode == "outOfCombat" then return not fighting end
    return true
end

--- The bar's model: held categories in profile order, each { key, total, top, items } (the plan's
--- M6 shape). Test mode's sample while test mode is on; empty until the plan's M2 and M6 fill it.
--- @return table
function MB.Model()
    if NS.IsTestMode() then return NS.TestMode.BarModel() end
    return {}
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

-- ── building ────────────────────────────────────────────────────────────────────────────────

local function locked() return NS.GetSetting("locked") == true end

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
    f:SetSize(BAR.MIN_WIDTH, NS.GetSetting("bar.iconSize") + 2 * BAR.PAD)
    f:Hide()
    frame = f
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

local function iconAt(i)
    local b = icons[i]
    if b then return b end
    b = CreateFrame("Button", nil, frame)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints(b)
    b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    b.count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
    b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.label:SetPoint("TOP", b, "BOTTOM", 0, -1)
    icons[i] = b
    return b
end

-- Lay the categories in one row or column (bar.orientation) at bar.iconSize and bar.spacing.
local function layIcons(model)
    local size, gap = NS.GetSetting("bar.iconSize"), NS.GetSetting("bar.spacing")
    local vertical = NS.GetSetting("bar.orientation") == "vertical"
    local showCounts, showLabels = NS.GetSetting("bar.counts"), NS.GetSetting("bar.labels")
    for i, cat in ipairs(model) do
        local b = iconAt(i)
        local off = BAR.PAD + (i - 1) * (size + gap)
        b:SetSize(size, size)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", frame, "TOPLEFT", vertical and BAR.PAD or off, -(vertical and off or BAR.PAD))
        b.icon:SetTexture(cat.top and NS.Compat.ItemIcon(cat.top.itemID) or nil)
        b.count:SetText(showCounts and tostring(cat.total) or "")
        b.label:SetText(showLabels and L[cat.key] or "")
        b:Show()
    end
    for i = #model + 1, #icons do icons[i]:Hide() end
    local span = BAR.PAD * 2 + math.max(#model, 1) * (size + gap) - gap
    local depth = size + 2 * BAR.PAD
    if vertical then frame:SetSize(depth, span) else frame:SetSize(math.max(span, BAR.MIN_WIDTH), depth) end
end

local function paint()
    local model = MB.Model()
    layIcons(model)
    local unlocked = not locked()
    frame:SetScale(NS.GetSetting("scale"))
    frame:SetAlpha(NS.GetSetting("alpha"))
    frame:SetShown(#model > 0 or unlocked)
    if frame.handle then frame.handle:SetShown(unlocked and frame:IsShown()) end
    if frame.strip then frame.strip:SetShown(NS.IsTestMode() and frame:IsShown()) end
end

--- Rebuild the bar from the current state, or hide it while it is not wanted. One `bar` bracket.
function MB.Refresh()
    if not MB.Wanted() then
        if frame then frame:Hide() end
        return
    end
    ensureFrame()
    local t0 = Perf.on and debugprofilestop()
    if not t0 then return paint() end
    -- the bracket's key is put back to the one it found, on an error too (performance-§3)
    local prev = PerfParent.key
    PerfParent.key = "bar"
    local ok, err = pcall(paint)
    PerfParent.key = prev
    Perf.Note("bar", debugprofilestop() - t0)
    if not ok then error(err, 0) end
end

-- ── the surface the verbs, the launcher and the Master controls call ────────────────────────

function MB.Frame() return frame end

function MB.IsShown() return frame ~= nil and frame:IsShown() == true end

--- The icon buttons on screen now, for the tests.
function MB.Icons()
    local out = {}
    for _, b in ipairs(icons) do if b:IsShown() then out[#out + 1] = b end end
    return out
end

--- Re-apply the stored scale, opacity, lock, position and visibility (a Master control, a profile
--- switch, a combat edge).
function MB.ApplySettings()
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

--- `/tc bar layout <bar|grid>` (the plan's M6 interface): write bar.layout through the seam.
--- @param layout string
--- @return boolean ok
function MB.SetLayout(layout)
    return (NS.SetByPath("bar.layout", layout))
end

--- Master controls' Reset position: the bar back to the screen's center.
function MB.ResetPosition()
    local store = barStore()
    if store then store.point = nil end
    if frame then applyPoint() end
end

--- The stand-down: the bar comes down with the addon (slash-commands-§7).
function MB.StandDown()
    if frame then frame:Hide() end
end

-- A combat edge moves the visibility ladder.
NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_DISABLED", "OnMatsBarCombat" }
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_ENABLED", "OnMatsBarCombat" }

function NS.addon:OnMatsBarCombat()
    MB.Refresh()
end
