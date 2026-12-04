local addonName, NS = ...
-- modules/RecipeTree.lua — NS.RecipeTree, the Recipe tree: ONE window with two placements (v0.2.0's
-- M2, its spec 6), the RECIPE_SELECTED sender, the item link's Alt+click and the Show window
-- binding's button and label (launcher-§6: one module owns the binding globals).
--
-- ONE FRAME, TWO PLACEMENTS. `TradeCraftRecipeTree` is always a child of UIParent.
--   docked    anchored TOPLEFT / BOTTOMLEFT to ProfessionsFrame's TOPRIGHT / BOTTOMRIGHT, past the
--             side tabs other addons hang there (Compat.RightEdgeTabs, re-read now and on the next
--             frame on every host show), DOCK_W wide, at the host's strata (Compat.FrameStrata).
--   floating  at tree.point (drag-only state, written by the title bar's drag stop alone),
--             FLOAT_W x FLOAT_H, HIGH (LAYERS.STRATA.WINDOW).
-- Placement() is "docked" exactly when tree.dock is true and the follower IsVisible(); otherwise
-- "floating". THE FOLLOWER is a 1x1 frame of ours parented to ProfessionsFrame: its OnShow / OnHide
-- drive the docked window (RT.OnHostShown). Nothing is hooked on ProfessionsFrame and no field is
-- ever written to it; the window only anchors to it. Its shown flag never changes, so only its
-- IsVisible tracks the host.
--
-- THE OPENERS. The `Recipe tree ›` button (TREE_TOGGLE: RT.ToggleFromButton), the launcher's Show
-- window, `/tc show|hide|toggle`, the binding, `/tc tree <item>`, an item link's Alt+click, a
-- mats-bar slot's click (ShowItem(id, "usedIn") until the Mats Tree takes it) and test mode.
--
-- THE REMEMBERED OPEN STATE: tree.open, a bool schema row drawn by no control (skipRender), written
-- through NS.SetByPath by this file alone. A show the player asked for writes true; a hide the host
-- did not cause (the close mark, Escape, `/tc hide`, the button) writes false; the follower's hide
-- and the stand-down hide quietly and write nothing; test mode's own show and hide are quiet too.
-- Escape closes both windows: when ProfessionsFrame hides first, the tree is already hidden and its
-- own hide is a no-op; when the tree hides first in the same frame (GetTime()), the follower's OnHide
-- puts tree.open back. The host's next show brings a docked tree back only while tree.open holds.
--
-- FOLLOWING THE SELECTION. Every stand-up registers one EventRegistry callback for
-- "ProfessionsRecipeListMixin.Event.OnRecipeSelected" (owner NS.RecipeTree), the stand-down
-- unregisters it; the callback reads the recipeInfo in either shape, (owner, recipeInfo, list) or
-- (recipeInfo, list), and sends RECIPE_SELECTED(recipeID). The tree follows it in both placements
-- while IsFollowing(); ShowItem pins it, ShowRecipe and the button un-pin it. A re-fired selection
-- of the same recipe keeps its folds.
--
-- THE TITLE BAR. Dragging the docked title bar floats the window where it was (RT.Float) and keeps
-- moving it; the dock mark (a HeaderButtons extra, `external-link`, turned 180 degrees while
-- floating) docks and undocks it; the lock mark (tree.locked, shared with the Mats Tree) stops both
-- drags. Docking while the Professions window is closed writes tree.dock and leaves the window
-- where it floats: it docks on the host's next show.
--
-- ALT+CLICK: a hooksecurefunc post-hook on the global HandleModifiedItemClick, never a replacement,
-- made once on the first stand-up; Alt alone with tree.altClick on opens the tree on the item.
--
-- THE BINDING (Bindings.xml): Show window, `CLICK TradeCraftToggleTree:LeftButton` (launcher-§6),
-- one toggle per press (RT.Toggle). The button is plain (no secure template), hidden and named for
-- good: the client stores the player's key against the name.
--
-- LOAD-BEARING: creates the binding button and publishes NS.BINDINGS at FILE SCOPE, read by
-- settings/General.lua's Keybindings tab at FILE SCOPE; takes a bus target and appends stand-down
-- and stand-up steps at FILE SCOPE (after core/Bus.lua and core/TradeCraft.lua).

NS.RecipeTree = NS.RecipeTree or {}
local RT = NS.RecipeTree
local L, C = NS.L, NS.Constants
local WIN, LAYERS = C.RECIPE_TREE, C.LAYERS
local Compat = NS.Compat

RT.SELECTED_EVENT = "ProfessionsRecipeListMixin.Event.OnRecipeSelected"

local frame, view, follower, pf
local root            -- what the window shows: { recipeID = } or { itemID = [, usedIn = true] }, nil for none
local itemShown       -- the item ShowItem asked for (diagnostics, the suites)
local following = true
local offset = 0      -- how far past the host's edge other addons' tabs reach
local placed          -- the placement the last place() laid out
local quiet = false   -- a hide or show in progress writes no tree.open
local hostGoneAt      -- GetTime() of the follower's last OnHide
local closedAt        -- GetTime() of the last docked hide that wrote tree.open = false
local requested, registered, hooked = false, false, false

local function running() return not NS.IsStoodDown() end
local function dockWanted() return NS.GetSetting("tree.dock") == true end
local function openWanted() return NS.GetSetting("tree.open") == true end
local function locked() return NS.GetSetting("tree.locked") == true end
local function now() return Compat.FrameTime() end
local function setOpen(v) NS.SetByPath("tree.open", v) end

-- A refusal while stood down, printed: true when refused (before any state moves).
local function refused()
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) end
    return refusal ~= nil
end

-- A catalog art name, or nil while its file waits on the owner's restore under libs/ (plan D6,
-- C.ICONS_PENDING): LibKa0s-Media resolves a name with no file to a blank texture, so the mark
-- draws its glyph instead.
local function art(name)
    if type(C.ICONS_PENDING) == "table" and C.ICONS_PENDING[name] then return nil end
    return name
end

-- ── the placement ───────────────────────────────────────────────────────────────────────────

--- "docked" while tree.dock is on and the follower is visible (ProfessionsFrame on screen), else
--- "floating".
--- @return string
function RT.Placement()
    if dockWanted() and follower ~= nil and follower:IsVisible() == true then return "docked" end
    return "floating"
end

local function treeStore()
    local p = NS.db and NS.db.profile
    return type(p) == "table" and type(p.tree) == "table" and p.tree or nil
end

-- tree.point is drag-only state no control sets, written here alone.
local function savePoint()
    local store = treeStore()
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    if store and point then store.point = { point, relativePoint, x, y } end
end

local function placeFloating()
    local store = treeStore()
    local pt = store and store.point
    frame:ClearAllPoints()
    if type(pt) == "table" and type(pt[1]) == "string" then
        frame:SetPoint(pt[1], UIParent, pt[2] or pt[1], tonumber(pt[3]) or 0, tonumber(pt[4]) or 0)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
    frame:SetSize(WIN.FLOAT_W, WIN.FLOAT_H)
    frame:SetClampedToScreen(true)
    frame:SetFrameStrata(LAYERS.STRATA.WINDOW)
    if view then view:Layout(WIN.FLOAT_W) end
end

local function placeDocked()
    offset = Compat.RightEdgeTabs(pf, { [follower] = true })
    local x = offset + WIN.GAP
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", pf, "TOPRIGHT", x, 0)
    frame:SetPoint("BOTTOMLEFT", pf, "BOTTOMRIGHT", x, 0)
    frame:SetWidth(WIN.DOCK_W)
    frame:SetClampedToScreen(false)   -- clamped, a narrow screen would push it over the host
    frame:SetFrameStrata(Compat.FrameStrata(pf))
    if view then view:Layout(WIN.DOCK_W) end
end

local paintMarks   -- defined with the marks below

-- Lay the window out for its placement, and the marks' faces for it.
local function place()
    if not frame then return end
    placed = RT.Placement()
    if placed == "docked" then placeDocked() else placeFloating() end
    paintMarks()
end

-- Re-read the edge now and once more on the next frame (a tab another addon places from its OnShow).
local function placeSoon()
    place()
    NS.addon:ScheduleTimer(function() place() end, 0)
end

-- ── the marks: dock, lock, settings, close ─────────────────────────────────────────────────

local function marks() return frame and frame.headerButtons end

local function dockTip()
    if RT.Placement() == "docked" then return L["Undock"] end
    if Compat.Shown(pf) then return L["Dock beside the Professions window"] end
    return L["Docks beside the Professions window when it opens"]
end

paintMarks = function()
    local hb = marks()
    local extras = hb and hb.extras or {}
    local dock, lock = extras.dock, extras.lock
    local dockArt = art("external-link")
    if dock and dockArt and type(dock.SetArt) == "function" then
        dock:SetArt(dockArt, placed == "floating" and { 1, 0, 1, 0 } or nil)
    end
    -- The mark's tooltip, read on each hover: WidgetsHeader's private field (a register row in
    -- docs/ARCHITECTURE.md until LibKa0s publishes a setter).
    if dock then dock.__tip = dockTip() end
    if lock and type(lock.SetArt) == "function" then lock:SetArt(locked() and "lock" or "unlock") end
    frame:SetMovable(not locked())
end

local function toggleLock() NS.SetByPath("tree.locked", not locked()) end

local function dockClick()
    if RT.Placement() == "docked" then RT.Float() else RT.Dock() end
end

-- The title-bar marks (standalone-windows, *Title-bar controls*): dock · lock · settings · close, the
-- library's HeaderButtons (catalog art names, resolved by LibKa0s-Media). With no library, a plain
-- close through the one wrapper and no other mark.
local function buildMarks(f, bar)
    local hb = NS.Widgets.HeaderButtons(bar, {
        owner = addonName, frame = f, point = "RIGHT", y = 0,
        makeClose = NS.MakeCloseButton, close = function() RT.Hide() end,
        settingsTip = L["Open the settings panel"],
        extras = {
            { key = "dock", icon = art("external-link"), glyph = L["D"], onClick = dockClick, tip = L["Undock"] },
            { key = "lock", icon = "unlock", glyph = L["L"], onClick = toggleLock, tip = L["Lock or unlock the window"] },
        },
    })
    if not hb then
        local close = NS.MakeCloseButton(bar, function() RT.Hide() end)
        if close then close:SetPoint("RIGHT", bar, "RIGHT", -6, 0) end
        hb = { close = close, extras = {}, right = {} }
        f.headerButtons = hb
    end
    f.closeButton, f.settingsButton = hb.close, hb.settings
    local level = f:GetFrameLevel() + LAYERS.LEVEL.CHROME
    for _, e in ipairs(hb.right or {}) do e.frame:SetFrameLevel(level) end
end

-- ── building ────────────────────────────────────────────────────────────────────────────────

-- What a centered title keeps clear of at each edge, the table S.TitleBar's `place` is given.
local TITLE_PLACE = { left = 8, right = 8 }

-- Where the body starts: directly under the title bar, or under the test strip while it shows.
local function placeTop(f, top)
    f.top:ClearAllPoints()
    f.top:SetPoint("TOPLEFT", f.titleBar, "BOTTOMLEFT", 0, -(top or 0))
    f.top:SetPoint("TOPRIGHT", f.titleBar, "BOTTOMRIGHT", 0, -(top or 0))
end

-- The title bar's drag: the docked window tears off to float where it was, then moves; a floating
-- one moves. While tree.locked neither happens.
local function dragStart()
    if locked() then return end
    if placed == "docked" then RT.Float() end
    frame:StartMoving()
end

local function dragStop()
    frame:StopMovingOrSizing()
    -- tree.point is the one saved position: the client's own layout cache keeps none.
    if type(frame.SetUserPlaced) == "function" then pcall(frame.SetUserPlaced, frame, false) end
    if placed == "floating" then savePoint() end
end

local function buildStrip(f, bar)
    -- The test-mode marker (preview-mode): docked by the library directly under the title bar.
    f.strip = NS.Widgets.TestStrip(f, {
        text  = L["Test mode: the Recipe tree shows a sample recipe, not your mats."],
        owner = addonName, icon = NS.Icon("info"),
        onEnd = function() NS.ToggleTestMode() end,
        dock = "title", titleBar = bar, window = f,
        onOffset = function(top) placeTop(f, top) end,
    })
    if f.strip then
        f.strip:SetFrameLevel(f:GetFrameLevel() + LAYERS.LEVEL.OVERLAY)
        f.strip:Hide()
    end
end

local function buildTitle(f)
    local bar = CreateFrame("Frame", nil, f)
    bar:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    bar:SetHeight(WIN.TITLE_H)
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", dragStart)
    bar:SetScript("OnDragStop", dragStop)
    f.titleBar = bar
    f.title = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.title:SetPoint("CENTER", bar, "CENTER", 0, 0)
    f.title:SetText(L["Recipe tree"])
    NS.Skin.TitleBar(bar, { text = f.title, place = TITLE_PLACE })
    buildMarks(f, bar)
    f.top = CreateFrame("Frame", nil, f)
    f.top:SetHeight(1)
    placeTop(f, 0)
    buildStrip(f, bar)
end

local function buildBody(f)
    f.bodyHost = CreateFrame("Frame", nil, f)
    f.bodyHost:SetPoint("TOPLEFT", f.top, "BOTTOMLEFT", 0, 0)
    f.bodyHost:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
    view = NS.TreeView:Create(f.bodyHost, { width = WIN.FLOAT_W, isOpen = function() return RT.IsShown() and running() end })
    f.body = view.empty
end

-- The window's own hide: a hide the host did not cause remembers the tree closed (see the header).
-- Still flagged shown, an ancestor hid it (UIParent: Alt+Z, a cinematic), not the player.
local function onWindowHide()
    if quiet or frame:IsShown() then return end
    local t = now()
    local hostGone = t ~= nil and hostGoneAt == t
    if placed == "docked" and (hostGone or not Compat.Shown(pf)) then return end
    if placed == "docked" then closedAt = t end
    setOpen(false)
end

local function build()
    local f = CreateFrame("Frame", WIN.NAME, UIParent, "BackdropTemplate")
    f:SetFrameStrata(LAYERS.STRATA.WINDOW)
    f:SetToplevel(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetSize(WIN.FLOAT_W, WIN.FLOAT_H)
    f:Hide()
    frame = f
    buildTitle(f)
    buildBody(f)
    f:SetScript("OnHide", onWindowHide)
    NS.ApplySkin(f)
    NS.Skin.Shell(f, { noTopBar = true })
    NS.Skin.Header(f, { bars = { f.titleBar } })
    if type(UISpecialFrames) == "table" then tinsert(UISpecialFrames, WIN.NAME) end
    place()
    return f
end

local function ensureFrame() return frame or build() end

local function quietly(fn)
    quiet = true
    local ok, err = pcall(fn)
    quiet = false
    if not ok then error(err, 0) end
end

-- ── the body ────────────────────────────────────────────────────────────────────────────────

local function paint()
    if NS.IsTestMode() then return view:ShowNode(NS.TestMode.TreeRoot()) end
    if not root then return view:Clear(L["Select a recipe in the Professions window to see its mats."]) end
    if view:Root() ~= root then return view:SetRoot(root) end
    view:Refresh()
end

--- Repaint the window from the current state (a no-op while it is closed). The view brackets its
--- own rebuild (one `tree` sample each).
function RT.Refresh()
    if frame and frame.strip then frame.strip:SetShown(NS.IsTestMode()) end
    if not (frame and frame:IsShown()) then return end
    paint()
end

-- ── the openers ─────────────────────────────────────────────────────────────────────────────

function RT.Frame() return frame end
function RT.View() return view end
function RT.Follower() return follower end
function RT.Offset() return offset end
function RT.IsShown() return frame ~= nil and frame:IsShown() == true end
function RT.IsFollowing() return following end
function RT.Current() return root and root.recipeID or nil end
function RT.ShownItem() return itemShown end
function RT.IsAttached() return follower ~= nil end

--- Show the window, placed for where it is. Refused while stood down. `opts.quiet` (test mode)
--- writes no tree.open; otherwise the player asked for it and tree.open becomes true.
--- @param opts table|nil
--- @return boolean shown
function RT.Show(opts)
    if refused() then return false end
    local f = ensureFrame()
    place()
    f:Show()
    if not (opts and opts.quiet) then setOpen(true) end
    RT.Refresh()
    return true
end

--- Hide the window. `opts.quiet` (test mode) writes no tree.open; otherwise the window's OnHide
--- remembers it closed.
--- @param opts table|nil
function RT.Hide(opts)
    if not frame then return end
    if opts and opts.quiet then return quietly(function() frame:Hide() end) end
    frame:Hide()
end

--- `/tc toggle`, the launcher's Show window entry and the Show window key binding.
--- @return boolean shown
function RT.Toggle()
    if refused() then return false end
    if RT.IsShown() then
        RT.Hide()
        return false
    end
    return RT.Show()
end

--- `/tc tree [item]` and an item link's Alt+click: the window on one item (id or link), pinned (it
--- stops following the selection). No item shows the window on what it had; a word that names no
--- item prints the usage line. `mode` "usedIn" (a mats-bar slot's click) lists the recipes using it.
--- @param item number|string|nil
--- @param mode string|nil
--- @return boolean shown
function RT.ShowItem(item, mode)
    if item == nil or (type(item) == "string" and item:match("^%s*$")) then return RT.Show() end
    local id = tonumber(item) or Compat.ItemFromLink(item)
    if not id then
        NS.Print(L["Usage: /tc tree <item id or item link>"])
        return false
    end
    if refused() then return false end   -- a refused open pins nothing
    itemShown, following = id, false
    root = { itemID = id, usedIn = mode == "usedIn" or nil }
    return RT.Show()
end

--- The window on one recipe, following the selection again.
--- @param recipeID number
--- @return boolean shown
function RT.ShowRecipe(recipeID)
    if refused() then return false end
    local id = tonumber(recipeID)
    if id then
        following = true
        if not (root and root.recipeID == id) then root = { recipeID = id } end
    end
    return RT.Show()
end

--- TREE_TOGGLE's subscriber, the `Recipe tree ›` button: hides the tree only while it is shown,
--- following, on this recipe; otherwise shows this recipe.
--- @param recipeID number
--- @return boolean shown
function RT.ToggleFromButton(recipeID)
    if RT.IsShown() and following and RT.Current() == recipeID then
        RT.Hide()
        return false
    end
    return RT.ShowRecipe(recipeID)
end

--- Float the window where it is now (the docked title bar's drag, the dock mark): tree.point takes
--- its current screen spot, then tree.dock = false through the seam.
function RT.Float()
    local f = ensureFrame()
    local store = treeStore()
    local left, top = tonumber(f:GetLeft()), tonumber(f:GetTop())
    if store and left and top then store.point = { "TOPLEFT", "BOTTOMLEFT", left, top } end
    NS.SetByPath("tree.dock", false)
    place()
end

--- Dock the window (the dock mark): tree.dock = true through the seam. With the Professions window
--- closed it stays where it floats and docks on the host's next show.
function RT.Dock()
    NS.SetByPath("tree.dock", true)
    place()
end

--- The follower's OnShow (true) and OnHide (false): the docked window follows its host.
--- @param shown boolean
function RT.OnHostShown(shown)
    if frame then paintMarks() end   -- the dock mark's tooltip follows the host on both edges
    if not shown then
        local t = now()
        hostGoneAt = t
        if t ~= nil and closedAt == t then setOpen(true) end   -- Escape hid the tree first, this frame
        closedAt = nil
        if frame and frame:IsShown() and placed == "docked" then quietly(function() frame:Hide() end) end
        return
    end
    if not (running() and dockWanted()) then return end
    if not (openWanted() or RT.IsShown()) then return end
    local f = ensureFrame()
    placeSoon()
    if not f:IsShown() then quietly(function() f:Show() end) end
    RT.Refresh()
end

--- Re-place and repaint (a setting changed, a profile switch, the stand-up): a docked tree follows
--- tree.open, back with its host while it holds and down when it does not (test mode's own show
--- aside).
function RT.ApplySettings()
    if running() and RT.Placement() == "docked" and openWanted() then ensureFrame() end
    if not frame then return end
    place()
    local docked = running() and placed == "docked"
    if docked and openWanted() and not frame:IsShown() then
        quietly(function() frame:Show() end)
    elseif docked and not openWanted() and frame:IsShown() and not NS.IsTestMode() then
        quietly(function() frame:Hide() end)
    end
    RT.Refresh()
end

--- The stand-down: the window comes down with the addon (slash-commands-§7), writing nothing.
function RT.StandDown()
    if frame then quietly(function() frame:Hide() end) end
end

-- ── the follower ────────────────────────────────────────────────────────────────────────────

--- Build the follower on ProfessionsFrame. Once; true when built.
--- @return boolean
function RT.Hook()
    if follower then return true end
    pf = Compat.ProfessionsFrame()
    if not pf then
        NS.Debug("Tree", "ProfessionsFrame not found: the Recipe tree does not dock")
        return false
    end
    follower = CreateFrame("Frame", nil, pf)
    follower:SetSize(1, 1)
    follower:SetScript("OnShow", function() RT.OnHostShown(true) end)
    follower:SetScript("OnHide", function() RT.OnHostShown(false) end)
    NS.Debug("Tree", "follower attached")
    if follower:IsVisible() then RT.OnHostShown(true) end
    return true
end

--- Build the follower once Blizzard_Professions has loaded (at once if it has). Idempotent.
function RT.Attach()
    if follower or requested then return end
    requested = true
    local queued = Compat.ContinueOnAddOnLoaded("Blizzard_Professions", function()
        if not RT.Hook() then requested = false end
    end)
    if not queued then
        requested = false
        RT.Hook()
    end
end

-- ── the selection ───────────────────────────────────────────────────────────────────────────

-- The recipe id among a callback's arguments: the first table carrying a recipeID.
local function recipeIn(...)
    for i = 1, select("#", ...) do
        local v = select(i, ...)
        local id = type(v) == "table" and Compat.PlainNumber(Compat.Field(v, "recipeID"))
        if id then return id end
    end
    return nil
end

--- The list's OnRecipeSelected callback, in either shape: sends RECIPE_SELECTED(recipeID).
function RT.OnRecipeSelected(...)
    if not running() then return end
    local id = recipeIn(...)
    if id then NS.bus:SendMessage(NS.MSG.RECIPE_SELECTED, id) end
end

local function follow(_, recipeID)
    if not (following and recipeID) then return end
    if not (root and root.recipeID == recipeID) then root = { recipeID = recipeID } end
    RT.Refresh()
end

local function toggleFromButton(_, recipeID)
    if running() and recipeID then RT.ToggleFromButton(recipeID) end
end

-- ── Alt+click on an item link ───────────────────────────────────────────────────────────────

-- HandleModifiedItemClick's post-hook, (link, itemLocation): Alt alone opens the tree on the linked
-- item. While a merchant is open, a click with no item location (the merchant's own buttons, where
-- Alt+click buys a stack) is left alone; a bag item carries its location and still opens.
local function onItemClick(link, itemLocation)
    if NS.IsStoodDown() or NS.GetSetting("tree.altClick") ~= true then return end
    local alt, shift, ctrl = Compat.Modifiers()
    if not alt or shift or ctrl then return end
    if itemLocation == nil and Compat.MerchantOpen() then return end
    local id = Compat.ItemFromLink(link)
    if id then RT.ShowItem(id) end
end

--- Post-hook HandleModifiedItemClick once (hooksecurefunc). True once hooked.
--- @return boolean
function RT.HookItemClicks()
    if hooked then return true end
    hooked = Compat.PostHookGlobal("HandleModifiedItemClick", function(link, itemLocation)
        local ok, err = pcall(onItemClick, link, itemLocation)
        if not ok then NS.Debug("Tree", "Alt+click failed: %s", tostring(err)) end
    end)
    return hooked
end

-- ── wiring ──────────────────────────────────────────────────────────────────────────────────

local function selectionCallback(...) RT.OnRecipeSelected(...) end

local target = NS.NewBusTarget()
if target then
    target:RegisterMessage(NS.MSG.RECIPE_SELECTED, follow)
    target:RegisterMessage(NS.MSG.TREE_TOGGLE, toggleFromButton)
end

NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    if registered then Compat.UnregisterCallback(RT.SELECTED_EVENT, RT) end
    registered = false
end
NS.STAND_UP = NS.STAND_UP or {}
NS.STAND_UP[#NS.STAND_UP + 1] = function()
    if not registered then registered = Compat.RegisterCallback(RT.SELECTED_EVENT, selectionCallback, RT) end
    RT.HookItemClicks()
    RT.Attach()
end

-- ---------------------------------------------------------------------------------------------
-- The Show window key binding (see the header), filed under its permanent name.
-- ---------------------------------------------------------------------------------------------
RT.TOGGLE_BUTTON = "TradeCraftToggleTree"
do
    local toggle = CreateFrame("Button", RT.TOGGLE_BUTTON, UIParent)   -- plain, not a secure template
    toggle:RegisterForClicks("AnyDown")                                -- one press, one toggle
    toggle:SetScript("OnClick", function() RT.Toggle() end)            -- the handler itself, never a copy
    toggle:Hide()
    RT.__toggleButton = toggle   -- the binding suites drive it by reference

    BINDING_HEADER_TRADECRAFT = C.BRAND
    local toggleCommand = ("CLICK %s:LeftButton"):format(RT.TOGGLE_BUTTON)
    -- The label's global name holds a space and a colon, so no identifier can spell it: rawset.
    rawset(_G, "BINDING_NAME_" .. toggleCommand, L["Toggle Recipe tree"])
    NS.BINDINGS = {
        { command = toggleCommand, tooltip = L["Shows or hides the Recipe tree window."] },
    }
end
