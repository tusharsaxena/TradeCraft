local addonName, NS = ...
-- modules/Tracker.lua — NS.Tracker, the recipe tracker (the plan's M7, the design's §6.6): recipes
-- tracked ×N per character (db.char.tracked), each with a progress bar per leaf of its Mats tree
-- (NS.TreeModel:Leaves: what is gathered, bought, or a crafted reagent already held) colored by
-- kind, in a small list that moves by its header and locks (the `tracker.locked` row, written
-- through NS.SetByPath from the header's lock mark), and one toast (LibKa0s-Toast-1.0) when a
-- tracked recipe becomes craftable.
--
-- STOCK PER RECIPE: each tracked recipe's tree is built from the whole bags, so two tracked recipes
-- sharing a mat each show the same held stock as theirs (progress per recipe, not a plan across
-- them; the shopping list is the one that counts a stack once across recipes).
--
-- THE TRACKER IS A HUD ELEMENT (frame-layering-§1, like the mats bar), not a standalone window: HUD
-- strata, no Escape close, no toplevel; its drop point persists per character.
--
-- TRACK_ADD (the Mats tree footer's "Track ×N", recipeID and qty) tracks a recipe, or sets the count
-- of one already tracked. CRAFTABLE is NS.Craft's answer: crafts now plus the extra crafts known
-- sub-recipes make possible reach N. The toast fires once on the edge into craftable (`done`, kept
-- with the entry so a reload does not repeat it) and is armed again when the recipe falls short.
-- The bags (BAGS_CHANGED) and the known recipes (KNOWN_CHANGED) re-check and repaint it, inside
-- one `tracker` perf bracket.
--
-- TEST MODE (preview-mode, the plan's M8): the list shows test mode's sample (modules/TestMode.lua,
-- the mockup's Bronze Tube x3) in place of the tracked recipes, under LibKa0s-Widgets' test strip
-- docked on its top edge (`dock = "hud"`), and goes back to the real list when test mode ends. The
-- sample is never stored, never re-checked and never toasts.
--
-- Nothing here is protected: the list and its toast are plain frames and work the same in combat.
-- The stand-down hides the list and clears the toast; the stand-up paints it again.

NS.Tracker = NS.Tracker or {}
local TR = NS.Tracker
local L, C = NS.L, NS.Constants
local TRK, LAYERS = C.TRACKER, C.LAYERS
local Compat = NS.Compat
local Pool = NS.Pool
local Toast = LibStub and LibStub("LibKa0s-Toast-1.0", true)
local bracket = NS.PerfBracket

local TOKEN = { gathered = "tc.badgeGathered", vendor = "tc.badgeVendor", crafted = "tc.badgeCrafted",
                unknown = "tc.badgeUnknown" }

local frame, lines
local lineInfo = setmetatable({}, { __mode = "k" })   -- line -> { kind = "header" | "leaf", recipeID, itemID }
local hiddenByPlayer = false                          -- the close mark or `/tc track` put it away

-- ── the store ───────────────────────────────────────────────────────────────────────────────

local function charStore()
    local ch = NS.db and NS.db.char
    return type(ch) == "table" and ch or nil
end

local function store()
    local ch = charStore()
    if not ch then return {} end
    if type(ch.tracked) ~= "table" then ch.tracked = {} end
    return ch.tracked
end

local function find(recipeID)
    for i, e in ipairs(store()) do if e.recipeID == recipeID then return e, i end end
    return nil
end

local function recipeName(recipeID, english)
    local f = NS.RecipeFacts:Get(recipeID)
    return f and f.name or english or L["Recipe %d"]:format(recipeID)
end

-- What the list draws: test mode's sample, else the tracked recipes.
local function entries()
    if NS.IsTestMode() then return NS.TestMode.Tracked() end
    return store()
end

-- ── the toast ───────────────────────────────────────────────────────────────────────────────

local function buildToast(f, payload)
    if not f.line then
        f.line = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        f.line:SetPoint("LEFT", f, "LEFT", 12, 0)
        f.line:SetPoint("RIGHT", f, "RIGHT", -28, 0)
        NS.Skin.Text(f.line, "body")
    end
    f.line:SetText(L["Ready to craft: %s ×%d"]:format(recipeName(payload.recipeID), payload.qty))
    return nil, 40
end

local toast = Toast and Toast:New({ owner = addonName, name = TRK.TOAST, build = buildToast })

--- The toast instance (LibKa0s-Toast-1.0), or nil without the library.
function TR:ToastObject() return toast end

local function announce(entry)
    if NS.GetSetting("tracker.toast") ~= true then return end
    if toast then
        toast:Show({ recipeID = entry.recipeID, qty = entry.qty }, { key = entry.recipeID })
    else
        NS.Print(L["Ready to craft: %s ×%d"]:format(recipeName(entry.recipeID), entry.qty))
    end
end

-- ── progress ────────────────────────────────────────────────────────────────────────────────

local function craftable(entry)
    local e = NS.Craft:Evaluate(entry.recipeID)
    return type(e) == "table" and ((e.now or 0) + (e.extra or 0)) >= entry.qty
end

--- One tracked recipe's leaves at its count: { { itemID, have, need, kind } } (NS.TreeModel:Leaves).
--- {} for a recipe that is not tracked.
--- @param recipeID number
--- @return table
function TR:Progress(recipeID)
    local entry = find(recipeID)
    if not entry then return {} end
    return NS.TreeModel:Leaves(NS.TreeModel:Build({ recipeID = recipeID }, entry.qty))
end

--- Re-check every tracked recipe: the toast on the edge into craftable, re-armed when it falls short.
function TR.Check()
    if NS.IsStoodDown() then return end
    for _, entry in ipairs(store()) do
        if craftable(entry) then
            if not entry.done then
                entry.done = true
                announce(entry)
            end
        else
            entry.done = nil
        end
    end
end

-- ── the list ────────────────────────────────────────────────────────────────────────────────

local function locked() return NS.GetSetting("tracker.locked") == true end

local function savePoint()
    local ch = charStore()
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    if ch and point then ch.trackerPoint = { point, relativePoint, x, y } end
end

local function applyPoint()
    local ch = charStore()
    local pt = ch and ch.trackerPoint
    frame:ClearAllPoints()
    if type(pt) == "table" and type(pt[1]) == "string" then
        frame:SetPoint(pt[1], UIParent, pt[2] or pt[1], tonumber(pt[3]) or 0, tonumber(pt[4]) or 0)
    else
        frame:SetPoint("RIGHT", UIParent, "RIGHT", -80, 80)
    end
end

local function paintLock()
    if not frame.lock then return end
    frame.lock.icon:SetTexture(NS.Icon(locked() and "lock" or "unlock"))
end

local fillLine = setmetatable({}, { __mode = "k" })   -- a bar's fill texture -> its line

-- A fill in the skin's bar texture, tinted its leaf's kind color (again on every skin switch).
local function paintFill(fill)
    local info = lineInfo[fillLine[fill]]
    local token = TOKEN[info and info.leafKind] or TOKEN.unknown
    NS.Skin.BarTexture(fill, NS.SkinColor(token))
end

local function newLine()
    local ln = CreateFrame("Frame", nil, frame)
    ln.label = ln:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    ln.label:SetPoint("TOPLEFT", ln, "TOPLEFT", 0, 0)
    ln.label:SetPoint("TOPRIGHT", ln, "TOPRIGHT", 0, 0)
    ln.label:SetJustifyH("LEFT")
    -- the progress bar: a track and a fill of our own textures, the fill's width the share held
    ln.bar = CreateFrame("Frame", nil, ln)
    ln.bar:SetHeight(TRK.BAR_H)
    ln.bar:SetPoint("BOTTOMLEFT", ln, "BOTTOMLEFT", 0, 2)
    ln.bar:SetPoint("BOTTOMRIGHT", ln, "BOTTOMRIGHT", 0, 2)
    ln.bar.bg = ln.bar:CreateTexture(nil, "BACKGROUND")
    ln.bar.bg:SetAllPoints(ln.bar)
    NS.SkinPaint(ln.bar.bg, function(t) t:SetColorTexture(NS.SkinColor("tc.dim")) end)
    ln.bar.fill = ln.bar:CreateTexture(nil, "ARTWORK")
    ln.bar.fill:SetPoint("TOPLEFT", ln.bar, "TOPLEFT", 0, 0)
    ln.bar.fill:SetPoint("BOTTOMLEFT", ln.bar, "BOTTOMLEFT", 0, 0)
    fillLine[ln.bar.fill] = ln
    NS.SkinPaint(ln.bar.fill, paintFill)
    return ln
end

local pending = {}     -- item ids the painted list waits on
local queued = false  -- a repaint waits for the next frame

-- An item's name, "Loading item <id>" while the client has not cached it (the Mats tree's model
-- asked for its data once a session when it built the progress; ITEM_DATA_LOAD_RESULT repaints the
-- list once: Review Focus 2), "Unknown item <id>" once its load failed.
local function itemName(itemID)
    local name = Compat.ItemName(itemID)
    if name then return name end
    if NS.TreeModel:IsFailed(itemID) then return L["Unknown item %d"]:format(itemID) end
    pending[itemID] = true
    return L["Loading item %d"]:format(itemID)
end

local function paintLeaf(ln, leaf)
    ln:SetHeight(TRK.LEAF_H)
    local done = leaf.have >= leaf.need
    local text = L["%s %d/%d"]:format(itemName(leaf.itemID), math.min(leaf.have, leaf.need), leaf.need)
    ln.label:SetText(done and L["%s · %s"]:format(text, L["done"]) or text)
    NS.Skin.Text(ln.label, done and "muted" or "body")
    lineInfo[ln] = { kind = "leaf", itemID = leaf.itemID, have = leaf.have, need = leaf.need, leafKind = leaf.kind }
    ln.bar:Show()
    local share = math.min(leaf.have, leaf.need) / math.max(1, leaf.need)
    ln.bar.fill:SetWidth(math.max(1, (TRK.WIDTH - 2 * TRK.INSET) * share))
    ln.bar.fill:SetShown(share > 0)
    paintFill(ln.bar.fill)
end

local function paintHeader(ln, entry)
    ln:SetHeight(TRK.LINE_H)
    local text = L["%s ×%d"]:format(recipeName(entry.recipeID, entry.name), entry.qty)
    ln.label:SetText(entry.done and L["%s · %s"]:format(text, L["ready"]) or text)
    NS.Skin.Text(ln.label, "heading")
    ln.bar:Hide()
    lineInfo[ln] = { kind = "header", recipeID = entry.recipeID }
end

local function place(ln, y)
    ln:ClearAllPoints()
    ln:SetPoint("TOPLEFT", frame, "TOPLEFT", TRK.INSET, -y)
    ln:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -TRK.INSET, -y)
end

local function lay()
    Pool.ReleaseAll(lines)
    pending = {}
    local y = TRK.HEADER_H
    for _, entry in ipairs(entries()) do
        local head = Pool.Acquire(lines, newLine)
        paintHeader(head, entry)
        place(head, y)
        y = y + TRK.LINE_H
        for _, leaf in ipairs(entry.leaves or TR:Progress(entry.recipeID)) do
            local ln = Pool.Acquire(lines, newLine)
            paintLeaf(ln, leaf)
            place(ln, y)
            y = y + TRK.LEAF_H
        end
    end
    frame:SetHeight(y + TRK.INSET)
end

local function buildHeader(f)
    local h = CreateFrame("Frame", nil, f)
    h:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
    h:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
    h:SetHeight(TRK.HEADER_H)
    h:EnableMouse(true)
    h:RegisterForDrag("LeftButton")
    h:SetScript("OnDragStart", function() if not locked() then f:StartMoving() end end)
    h:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
        savePoint()
    end)
    h.title = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    h.title:SetPoint("LEFT", h, "LEFT", TRK.INSET, 0)
    h.title:SetText(L["Tracker"])
    NS.Skin.Text(h.title, "heading")
    local close = NS.MakeCloseButton(h, function() TR.Toggle(false) end)
    if close then close:SetPoint("RIGHT", h, "RIGHT", -2, 0) end
    local lock = CreateFrame("Button", nil, h)
    lock:SetSize(14, 14)
    lock:SetPoint("RIGHT", h, "RIGHT", -24, 0)
    lock.icon = lock:CreateTexture(nil, "ARTWORK")
    lock.icon:SetAllPoints(lock)
    lock:SetScript("OnClick", function() TR.SetLocked(not locked()) end)
    f.header, f.lock = h, lock
end

local function build()
    local f = CreateFrame("Frame", TRK.NAME, UIParent, "BackdropTemplate")
    f:SetFrameStrata(LAYERS.STRATA.HUD)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:SetWidth(TRK.WIDTH)
    f:Hide()
    frame = f
    lines = Pool.New()
    NS.Skin.Panel(f)
    buildHeader(f)
    -- The test-mode marker (preview-mode): on the list's top edge, outside it, flipped under it
    -- near the screen's top; born hidden, shown while test mode draws the sample.
    f.strip = NS.Widgets.TestStrip(f, {
        text = L["Test mode: the tracker shows a sample recipe."], owner = addonName, icon = NS.Icon("info"),
        dock = "hud", target = f,
    })
    if f.strip then f.strip:Hide() end
    applyPoint()
    paintLock()
    return f
end

-- On screen: standing up, and test mode (its sample), or something tracked the player has not put
-- away.
local function wanted()
    if NS.IsStoodDown() then return false end
    if NS.IsTestMode() then return true end
    return not hiddenByPlayer and #store() > 0
end

--- Repaint the list from the tracked recipes, or hide it (nothing tracked, put away, stood down).
function TR.Refresh()
    if not wanted() then
        if frame then frame:Hide() end
        return
    end
    if not frame then build() end
    paintLock()
    lay()
    frame:Show()
    if frame.strip then frame.strip:SetShown(NS.IsTestMode()) end
end

-- ── the surface ─────────────────────────────────────────────────────────────────────────────

local function changed()
    NS.bus:SendMessage(NS.MSG.TRACK_CHANGED)
    TR.Check()
    TR.Refresh()
end

--- Track `qty` crafts of `recipeID` (1..C.TREE.QTY_MAX), or set the count of a tracked one. Shows
--- the list. Refused while stood down.
function TR:Add(recipeID, qty)
    if type(recipeID) ~= "number" or NS.IsStoodDown() then return false end
    qty = math.max(1, math.min(math.floor(tonumber(qty) or 1), C.TREE.QTY_MAX))
    local entry = find(recipeID)
    if entry then
        entry.qty, entry.done = qty, nil
    else
        local list = store()
        list[#list + 1] = { recipeID = recipeID, qty = qty }
    end
    hiddenByPlayer = false
    changed()
    return true
end

--- Stop tracking `recipeID`.
function TR:Remove(recipeID)
    local _, i = find(recipeID)
    if not i then return false end
    table.remove(store(), i)
    changed()
    return true
end

--- The tracked recipes, { { recipeID, qty, done } } (the stored table: read only).
function TR:List() return store() end

--- `/tc track` and the list's close mark: put the list away or bring it back (session state).
--- While test mode draws its sample this does nothing: the sample stays up (preview-mode), and the
--- player's own choice is left as it was for when test mode ends.
--- @param on boolean|nil nil flips it
function TR.Toggle(on)
    if NS.IsTestMode() then return end
    if on == nil then on = hiddenByPlayer or not TR.IsShown() end
    hiddenByPlayer = not on
    if on and #store() == 0 then NS.Print(L["Nothing is tracked. Track a recipe from the Mats tree's footer."]) end
    TR.Refresh()
end

--- Lock the list where it is (the `tracker.locked` row, through NS.SetByPath), or let its header
--- drag it.
function TR.SetLocked(on)
    NS.SetByPath("tracker.locked", on and true or false)
    if frame then paintLock() end
end

function TR.Frame() return frame end
function TR.IsShown() return frame ~= nil and frame:IsShown() == true end

--- The lines on screen now, top to bottom.
function TR.Rows()
    local out = {}
    for _, ln in ipairs(lines and lines.active or {}) do if ln:IsShown() then out[#out + 1] = ln end end
    return out
end

--- What a line shows: { kind = "header", recipeID } or { kind = "leaf", itemID, have, need, leafKind }.
function TR.Info(line) return lineInfo[line] end

-- ── wiring ──────────────────────────────────────────────────────────────────────────────────

-- The bags or the known recipes moved: one re-check and repaint, in one `tracker` bracket (nothing
-- to do with nothing tracked).
local function checkAndPaint()
    TR.Check()
    TR.Refresh()
end
local function recheck()
    if #store() == 0 and not TR.IsShown() then return end
    bracket("tracker", checkAndPaint)
end

local target = NS.NewBusTarget()
if target then
    target:RegisterMessage(NS.MSG.TRACK_ADD, function(_, recipeID, qty) TR:Add(recipeID, qty) end)
    target:RegisterMessage(NS.MSG.BAGS_CHANGED, recheck)
    target:RegisterMessage(NS.MSG.KNOWN_CHANGED, recheck)
    target:RegisterMessage(NS.MSG.TEST_MODE_CHANGED, function() TR.Refresh() end)
end

-- An item the painted list waits on loaded: one repaint next frame (a failed load repaints nothing).
NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "ITEM_DATA_LOAD_RESULT", "OnTrackerItemData" }

function NS.addon:OnTrackerItemData(_, itemID, success)
    if success ~= true or not pending[itemID] or queued then return end
    queued = true
    NS.addon:ScheduleTimer(function()
        queued = false
        TR.Refresh()
    end, 0)
end

NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    queued = false
    pending = {}
    if frame then frame:Hide() end
    if toast then toast:Clear() end
end
NS.STAND_UP = NS.STAND_UP or {}
NS.STAND_UP[#NS.STAND_UP + 1] = function() TR.Refresh() end
