local addonName, NS = ...
-- modules/Tracker.lua — NS.Tracker, the recipe tracker (the plan's M7, the design's §6.6): recipes
-- tracked ×N per character (db.char.tracked), each with a progress bar per leaf of its Recipe tree
-- (NS.TreeModel:Leaves: what is gathered, bought, or a crafted reagent already held), in a small list
-- that moves by its title band and locks (the `tracker.locked` row, written through NS.SetByPath from
-- the title band's lock mark), and one toast (LibKa0s-Toast-1.0) when a tracked recipe becomes
-- craftable.
--
-- THE KA0S HUD LOOK (the window redo's R4, spec 7): the title band `TradeCraft - Tracker` with its
-- marks lock · settings · close (NS.TreeChrome.BuildHud; the settings mark opens the Shopping and
-- tracker page, owed by the standard on a display that is not a companion), then per tracked recipe a
-- header band (fold chevron, name, ×N) and, unless the band is folded, a row per mat with its
-- Character Ledger-style bar (NS.TrackerRows paints both). A plain left click on a band folds or opens
-- that band alone (a modified click does nothing); the fold is session state per recipe (`folded`),
-- never stored, and cleared when the recipe is untracked or tracked anew.
--
-- STOCK PER RECIPE: each tracked recipe's tree is built from the whole bags, so two tracked recipes
-- sharing a mat each show the same held stock as theirs (progress per recipe, not a plan across
-- them; the shopping list is the one that counts a stack once across recipes).
--
-- MINIMIZE (MIN-TC, the M6 minimize rollout, ruling D8: a HUD with a permanent title band takes the
-- mark): the stock minimize mark sits inward of settings (lock · minimize · settings · close), and the
-- chrome's one Fold folds the list to its title band: no recipe band and no mat row is laid while
-- folded, and the height is the band's. Folded is the `tracker.minimized` profile row (like the lock),
-- written by the mark alone; existing profiles start expanded. The fold sets no height of its own
-- (`resize = false`): `lay` sizes the list from its rows or the fold, so a Track, a bag change or a
-- repaint keeps a folded list folded. It writes no saved point: a folded list opening at its saved
-- point stands by its top edge (NS.TreeChrome.FoldPoint). With four marks the title is fitted left of
-- them (the chrome's SetTitleFit). Nothing here is secure, so it folds in combat.
--
-- THE TRACKER IS A HUD ELEMENT (frame-layering-§1, like the mats bar), not a standalone window: no
-- Escape close; its drop point persists per character. Round 5b (the owner: above the Recipe tree):
-- HIGH (LAYERS.STRATA.TRACKER, an accepted deviation from T1's MEDIUM), toplevel so a click lifts
-- it, and raised again by the tree's window each time that shows (TR.Raise).
--
-- TRACK_ADD (the Recipe tree footer's "Add to tracker ×N", recipeID and qty) tracks a recipe, or sets the count
-- of one already tracked. CRAFTABLE is NS.Craft:Possible's answer: the crafts possible with known
-- sub-recipes included reach N. The toast fires once on the edge into craftable (`done`, kept
-- with the entry so a reload does not repeat it) and is armed again when the recipe falls short.
-- The bags (BAGS_CHANGED) and the known recipes (KNOWN_CHANGED) re-check and repaint it, inside
-- one `tracker` perf bracket.
--
-- THE FADE (FF-2, LibKa0s#98): the list shows and hides through LibKa0s-Widgets-1.0's fader
-- (core/WidgetsSetup.lua NS.FadeShow / NS.FadeHide), with the General > Window tab's switch and
-- durations; TR.IsShown is the logical state, so `/tc track` pressed during a fade-out brings it back.
-- Its bands and rows are parts of the display and never fade on their own (C8).
--
-- TEST MODE (preview-mode, the plan's M8): the list shows test mode's sample (modules/TestMode.lua,
-- the mockup's Bronze Tube x3) in place of the tracked recipes, under LibKa0s-Widgets' test strip
-- docked on its top edge (`dock = "hud"`), and goes back to the real list when test mode ends. The
-- sample is never stored, never re-checked and never toasts on an edge. Instead, turning test mode on
-- previews the toast once (Toast:Preview, with `tracker.toast` on: the test-sim re-look's TS-7) with the
-- sample's recipe, its line led by the test marker (a toast is neither a window nor a HUD display, so
-- the marker is a line prefix, as the tooltip block's is); ending test mode removes Toast.PREVIEW.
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

local frame, bands, leaves                            -- the frame and its two row pools (NS.TrackerRows)
local shown = {}                                     -- the bands and mat rows on screen, top to bottom
local lineInfo = setmetatable({}, { __mode = "k" })   -- line -> { kind = "header" | "leaf", recipeID, itemID }
local folded = {}                                    -- recipeID -> true: its band is folded (this session)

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

--- A toast's line for `payload`: "Ready to craft: <recipe> ×N", led by the test marker for test mode's
--- preview.
--- @param payload table { recipeID, qty, name (the English stand-in), test }
--- @return string
function TR.ToastText(payload)
    local text = L["Ready to craft: %s ×%d"]:format(recipeName(payload.recipeID, payload.name), payload.qty)
    if payload.test then text = L["%s · %s"]:format(L["Test mode: sample data"], text) end
    return text
end

local function buildToast(f, payload)
    if not f.line then
        f.line = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        f.line:SetPoint("LEFT", f, "LEFT", 12, 0)
        f.line:SetPoint("RIGHT", f, "RIGHT", -28, 0)
        NS.Skin.Text(f.line, "body")
    end
    f.line:SetText(TR.ToastText(payload))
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
    return (NS.Craft:Possible(entry.recipeID) or 0) >= entry.qty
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
local function minimized() return NS.GetSetting("tracker.minimized") == true end
local laidH                    -- the list's expanded height at the last lay (a folded list's anchor)

local function savePoint()
    local ch = charStore()
    local pt = NS.TreeChrome.ScreenPoint(frame, frame.chrome:IsFolded())   -- folded: by its top (TC-M6REV)
    if ch and pt then ch.trackerPoint = pt end
end

-- The saved drop, else the screen's right side; folded, by its top edge where the expanded list's
-- would be (NS.TreeChrome.FoldPoint: the saved point is never written).
local function applyPoint()
    local ch = charStore()
    local pt = ch and ch.trackerPoint
    if not (type(pt) == "table" and type(pt[1]) == "string") then pt = { "RIGHT", "RIGHT", -80, 80 } end
    if frame.chrome:IsFolded() then pt = NS.TreeChrome.FoldPoint(pt, laidH) end
    frame:ClearAllPoints()
    frame:SetPoint(pt[1], UIParent, pt[2] or pt[1], tonumber(pt[3]) or 0, tonumber(pt[4]) or 0)
end

-- The lock mark's art and its tooltip (what a click does), from the `tracker.locked` row: the mark
-- keeps no state of its own (standalone-windows, *A primary window carries close, settings and lock*).
local function paintLock()
    local lock = frame and frame.headerButtons and frame.headerButtons.extras.lock
    if not lock then return end
    if type(lock.SetArt) == "function" then lock:SetArt(locked() and "lock" or "unlock") end
    lock.__tip = locked() and L["Unlock the tracker"] or L["Lock the tracker"]
    -- A tooltip on screen over the mark follows the click (the library reads `__tip` on hover only).
    local tip = GameTooltip
    if tip and type(tip.IsOwned) == "function" and tip:IsOwned(lock) == true then
        local enter = lock:GetScript("OnEnter")
        if enter then enter(lock) end
    end
end

local pending = {}     -- item ids the painted list waits on
local queued = false  -- a repaint waits for the next frame

-- An item's name, "Loading item <id>" while the client has not cached it (the Recipe tree's model
-- asked for its data once a session when it built the progress; ITEM_DATA_LOAD_RESULT repaints the
-- list once: Review Focus 2), "Unknown item <id>" once its load failed.
local function itemName(itemID)
    local name = Compat.ItemName(itemID)
    if name then return name end
    if NS.TreeModel:IsFailed(itemID) then return L["Unknown item %d"]:format(itemID) end
    pending[itemID] = true
    return L["Loading item %d"]:format(itemID)
end

local function place(ln, y)
    ln:ClearAllPoints()
    ln:SetPoint("TOPLEFT", frame.top, "BOTTOMLEFT", TRK.INSET, -y)
    ln:SetPoint("TOPRIGHT", frame.top, "BOTTOMRIGHT", -TRK.INSET, -y)
end

-- A band's fill spans the frame's inner width (the bands touch the shell's sides, the mockup's look).
local function placeBand(band, y)
    band:ClearAllPoints()
    band:SetPoint("TOPLEFT", frame.top, "BOTTOMLEFT", 0, -y)
    band:SetPoint("TOPRIGHT", frame.top, "BOTTOMRIGHT", 0, -y)
end

local function onBandClick(band)
    local info = lineInfo[band]
    if not info then return end
    folded[info.recipeID] = (not folded[info.recipeID]) or nil
    TR.Refresh()
end

-- A band's − + × (round 5): the crafts by one (1..C.TREE.QTY_MAX, TR:Add clamps), or stop tracking.
local function bandRecipe(band)
    local info = lineInfo[band]
    if not info or NS.IsTestMode() then return nil end   -- test mode's sample is not the player's list
    return find(info.recipeID)
end

local BAND_CONTROLS = {
    onMinus = function(band)
        local entry = bandRecipe(band)
        if entry and entry.qty > 1 then TR:Add(entry.recipeID, entry.qty - 1) end
    end,
    onPlus = function(band)
        local entry = bandRecipe(band)
        if entry then TR:Add(entry.recipeID, entry.qty + 1) end
    end,
    onRemove = function(band)
        local entry = bandRecipe(band)
        if entry then TR:Remove(entry.recipeID) end
    end,
}

local function newBand() return NS.TrackerRows.NewBand(frame, onBandClick, BAND_CONTROLS) end
-- A Shift left-click on a mat row: its link, or the open auction house's search (NS.TreeNav.LinkItem).
local function onLeafShiftClick(row)
    local info = lineInfo[row]
    if info and info.itemID then NS.TreeNav.LinkItem(info.itemID) end
end

local function newLeaf() return NS.TrackerRows.NewLeaf(frame, onLeafShiftClick) end

-- One recipe's band and, unless it is folded, a row per leaf, from `y`; answers the y under them.
local function layEntry(entry, y)
    local band = Pool.Acquire(bands, newBand)
    local open = not folded[entry.recipeID]
    NS.TrackerRows.PaintBand(band, recipeName(entry.recipeID, entry.name), entry.qty, open, entry.done)
    lineInfo[band] = { kind = "header", recipeID = entry.recipeID }
    placeBand(band, y)
    shown[#shown + 1] = band
    y = y + TRK.BAND_H
    if not open then return y end
    for _, leaf in ipairs(entry.leaves or TR:Progress(entry.recipeID)) do
        local ln = Pool.Acquire(leaves, newLeaf)
        NS.TrackerRows.PaintLeaf(ln, itemName(leaf.itemID), leaf.have, leaf.need)
        lineInfo[ln] = { kind = "leaf", itemID = leaf.itemID, have = leaf.have, need = leaf.need, leafKind = leaf.kind }
        place(ln, y)
        shown[#shown + 1] = ln
        y = y + TRK.LEAF_H
    end
    return y
end

-- How tall the list's rows stand, laid or not (a folded list's anchor reads it).
local function measure()
    local y = 0
    for _, entry in ipairs(entries()) do
        y = y + TRK.BAND_H
        if not folded[entry.recipeID] then y = y + #(entry.leaves or TR:Progress(entry.recipeID)) * TRK.LEAF_H end
    end
    return y
end

-- The bands and rows from the top, or none while the list is folded to its title band (MIN-TC); the
-- height from them, or the band's.
local function lay()
    Pool.ReleaseAll(bands)
    Pool.ReleaseAll(leaves)
    pending, shown = {}, {}
    local chrome = frame.chrome
    if chrome:IsFolded() then
        laidH = chrome:HeightFor(measure() + TRK.INSET)
        frame:SetHeight(chrome:FoldedHeight())
        return
    end
    local y = 0
    for _, entry in ipairs(entries()) do y = layEntry(entry, y) end
    laidH = chrome:HeightFor(y + TRK.INSET)
    frame:SetHeight(laidH)
end

-- The title-bar extras (standalone-windows, *Title-bar controls*), inward of settings and close: the
-- lock (the `tracker.locked` row, the `/tc` lock verb's and the settings row's one seam).
local function extras()
    return {
        { key = "lock", icon = "unlock", glyph = L["L"], onClick = function() TR.SetLocked(not locked()) end,
          tip = L["Lock the tracker"] },
    }
end

local function build()
    local f = CreateFrame("Frame", TRK.NAME, UIParent, "BackdropTemplate")
    f:SetFrameStrata(LAYERS.STRATA.TRACKER)   -- over the Recipe tree (see TR.Raise)
    f:SetToplevel(true)                        -- a click on it lifts it among its strata
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:SetWidth(TRK.WIDTH)
    f:Hide()
    frame = f
    bands, leaves = Pool.New(), Pool.New()
    -- The title band and its marks (spec 7): lock · settings · close. The settings mark opens the
    -- Shopping and tracker page; the standard owes it on a display that is not a companion.
    f.chrome = NS.TreeChrome.BuildHud(f, {
        title = NS.TreeChrome.Title(L["Tracker"]),
        close = function() TR.Toggle(false) end,
        settings = function() NS.OpenOptionsPanel("shop") end,
        extras = extras(),
        onDragStart = function() if not locked() then f:StartMoving() end end,
        onDragStop = function()
            f:StopMovingOrSizing()
            savePoint()
        end,
        -- MIN-TC: the stock minimize mark and the chrome's Fold. The mark's write reaches the row's
        -- onChange (TR.Refresh), which applies the fold and lays the rows and the height (lay).
        minimize = {
            get = minimized,
            set = function(down) NS.SetByPath("tracker.minimized", down) end,
        },
    })
    f.chrome:SetTitleFit(true)   -- left of the four marks (see MINIMIZE above)
    f.header = f.titleBar
    -- The test-mode marker (preview-mode): on the list's top edge, outside it, flipped under it
    -- near the screen's top; born hidden, shown while test mode draws the sample.
    f.strip = NS.Widgets.TestStrip(f, {
        text = L["Test mode: the tracker shows a sample recipe."], owner = addonName, icon = NS.Icon("info"),
        dock = "hud", target = f,
    })
    if f.strip then f.strip:Hide() end
    paintLock()
    return f
end

-- On screen: standing up, and test mode (its sample), or something tracked the player has not put
-- away.
local function wanted()
    if NS.IsStoodDown() then return false end
    if NS.IsTestMode() then return true end
    return NS.GetSetting("char.trackerOpen") ~= false and #store() > 0
end

-- Remember the tracker open or closed for this character (char.trackerOpen; its onChange repaints).
local function setOpen(v)
    if NS.GetSetting("char.trackerOpen") == v then return TR.Refresh() end
    NS.SetByPath("char.trackerOpen", v)
end

--- Repaint the list from the tracked recipes, or hide it (nothing tracked, put away, stood down).
function TR.Refresh()
    if not wanted() then
        if frame then NS.FadeHide(frame) end   -- FF-2: fades out, then the real Hide
        return
    end
    local first = not frame
    if first then build() end
    paintLock()
    frame.chrome:ApplyFold()
    lay()
    if first then applyPoint() end   -- after the rows: a folded list stands by the top they give it
    NS.FadeShow(frame)   -- FF-2: fades in, or reverses a fade-out under way
    if frame.strip then frame.strip:SetShown(NS.IsTestMode()) end
end

-- ── the surface ─────────────────────────────────────────────────────────────────────────────

-- The list changed: say so, check the crafts, and repaint once. `open` (a Track, − or +) brings a
-- closed list back too, its row's onChange doing the one repaint.
local function changed(open)
    NS.bus:SendMessage(NS.MSG.TRACK_CHANGED)
    TR.Check()
    if open and NS.GetSetting("char.trackerOpen") == false then
        NS.SetByPath("char.trackerOpen", true)
    else
        TR.Refresh()
    end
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
        folded[recipeID] = nil
    end
    changed(true)
    return true
end

--- Stop tracking `recipeID`.
function TR:Remove(recipeID)
    local _, i = find(recipeID)
    if not i then return false end
    table.remove(store(), i)
    folded[recipeID] = nil
    changed()
    return true
end

--- The tracked recipes, { { recipeID, qty, done } } (the stored table: read only).
function TR:List() return store() end

--- `/tc track`, the list's close mark and the Recipe tree's tracker mark: put the list away or bring
--- it back, remembered for this character (char.trackerOpen), so a reload keeps it as it was left.
--- While test mode draws its sample this does nothing: the sample stays up (preview-mode), and the
--- player's own choice is left as it was for when test mode ends.
--- @param on boolean|nil nil flips it
function TR.Toggle(on)
    if NS.IsTestMode() then return end
    if on == nil then on = not TR.IsShown() end
    if on and #store() == 0 then NS.Print(L["Nothing is tracked. Track a recipe from the Recipe tree's footer."]) end
    setOpen(on == true)
end

--- Lock the list where it is (the `tracker.locked` row, through NS.SetByPath), or let its title
--- bar drag it.
function TR.SetLocked(on)
    NS.SetByPath("tracker.locked", on and true or false)
    if frame then paintLock() end
end

function TR.Frame() return frame end

--- Lift the list over its strata peers: the Recipe tree calls it each time its window shows, since
--- the tree, a toplevel window at the same HIGH strata, comes up over it (round 5b, the owner).
function TR.Raise()
    if frame and frame:IsShown() then frame:Raise() end
end
--- Whether the list is on screen: the LOGICAL state (FF-2), false from the start of a fade-out, so
--- `/tc track` pressed while it fades out brings it back (the fade reverses).
function TR.IsShown() return frame ~= nil and NS.FadeShown(frame) end

--- The bands and mat rows on screen now, top to bottom.
function TR.Rows()
    local out = {}
    for _, ln in ipairs(shown) do if ln:IsShown() then out[#out + 1] = ln end end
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
    target:RegisterMessage(NS.MSG.TEST_MODE_CHANGED, function(_, on)
        TR.Refresh()
        if not toast then return end
        if on and NS.GetSetting("tracker.toast") == true then
            local s = NS.TestMode.Tracked()[1]
            toast:Preview({ recipeID = s.recipeID, qty = s.qty, name = s.name, test = true })
        elseif not on then
            toast:Remove(Toast.PREVIEW)
        end
    end)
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
    if frame then NS.FadeHide(frame) end
    if toast then toast:Clear() end
end
NS.STAND_UP = NS.STAND_UP or {}
NS.STAND_UP[#NS.STAND_UP + 1] = function() TR.Refresh() end
