local addonName, NS = ...
-- modules/TreeWindow.lua — NS.TreeWindow, the standalone Recipe tree window (the plan's M5): the one
-- surface the `show` / `hide` / `toggle` / `tree` verbs, the launcher's Show window entry, test
-- mode and the key binding open; and the Show window binding's button and label (launcher-§6: one
-- module owns the binding globals).
--
-- THE BODY is NS.TreeView (modules/TreeView.lua) over NS.TreeModel: the recipe or item the window was
-- opened on (ShowRecipe: the schematic's "Recipe tree ›" button with the dock off; ShowItem: `/tc tree
-- <item>` and an item link's Alt+click, and in "used in" mode a mats-bar slot's click), test mode's
-- sample while test mode is on, and one line saying what to do otherwise.
--
-- ALT+CLICK (the plan's M5): a hooksecurefunc post-hook on the global HandleModifiedItemClick, never
-- a replacement, made once on the first stand-up. It opens the window only for Alt alone with
-- tree.altClick on: Shift is the chat-link insert (and Shift+Alt too), Ctrl the dressing room, and
-- neither ever opens it. While stood down the hook returns at once (the Lifecycle latch).
--
-- THE BINDING (Bindings.xml, in this addon's category): Show window,
-- `CLICK TradeCraftToggleTree:LeftButton` (launcher-§6): one toggle per press, TW.Toggle, the
-- handler `/tc toggle` and the launcher's Show window run. No default key. The button is plain (no
-- secure template), hidden, and named for good: the client stores the player's key against the
-- name, so a rename unbinds every player's key. A press while stood down refuses on the one
-- refusal line, as `/tc toggle` does.
--
-- LOAD-BEARING: creates the binding button and publishes NS.BINDINGS at FILE SCOPE, read by
-- settings/General.lua's Keybindings tab at FILE SCOPE (the # Modules -> # Settings order).

NS.TreeWindow = NS.TreeWindow or {}
local TW = NS.TreeWindow
local L, C = NS.L, NS.Constants
local WIN, LAYERS = C.TREE_WINDOW, C.LAYERS
local Compat = NS.Compat

local frame, view
local itemShown   -- the item ShowItem asked for (diagnostics, the suites)
local root        -- the root the window shows: { recipeID = } or { itemID = }, nil for none
local hooked = false   -- the Alt+click post-hook is in

-- ── position: drag-only state, written here alone (profile.tree.point, no default) ──────────

local function treeStore()
    local p = NS.db and NS.db.profile
    return type(p) == "table" and type(p.tree) == "table" and p.tree or nil
end

local function savePoint()
    local store = treeStore()
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    if store and point then store.point = { point, relativePoint, x, y } end
end

local function applyPoint()
    local store = treeStore()
    local pt = store and store.point
    frame:ClearAllPoints()
    if type(pt) == "table" and type(pt[1]) == "string" then
        frame:SetPoint(pt[1], UIParent, pt[2] or pt[1], tonumber(pt[3]) or 0, tonumber(pt[4]) or 0)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

-- ── building ────────────────────────────────────────────────────────────────────────────────

-- What a centered title keeps clear of at each edge, the table S.TitleBar's `place` is given.
local TITLE_PLACE = { left = 8, right = 8 }

-- The title-bar marks (standalone-windows, *Title-bar controls*): settings · close, the library's
-- HeaderButtons (the settings mark opens this addon's panel, the launcher's opener). With no
-- library, a plain close through the one wrapper and no other mark.
local function buildMarks(f, bar)
    local hb = NS.Widgets.HeaderButtons(bar, {
        owner = addonName, frame = f, point = "RIGHT", y = 0,
        makeClose = NS.MakeCloseButton, close = function() TW.Hide() end,
        settingsTip = L["Open the settings panel"],
    })
    if not hb then
        local close = NS.MakeCloseButton(bar, function() TW.Hide() end)
        if close then close:SetPoint("RIGHT", bar, "RIGHT", -6, 0) end
        hb = { close = close, right = {} }
    end
    f.closeButton, f.settingsButton = hb.close, hb.settings
    local level = f:GetFrameLevel() + LAYERS.LEVEL.CHROME
    for _, e in ipairs(hb.right or {}) do e.frame:SetFrameLevel(level) end
end

-- Where the body starts: directly under the title bar, or under the test strip while it shows
-- (the strip's BodyOffset, told through onOffset). Every body anchor hangs from it.
local function placeTop(f, offset)
    f.top:ClearAllPoints()
    f.top:SetPoint("TOPLEFT", f.titleBar, "BOTTOMLEFT", 0, -(offset or 0))
    f.top:SetPoint("TOPRIGHT", f.titleBar, "BOTTOMRIGHT", 0, -(offset or 0))
end

local function buildTitle(f)
    local bar = CreateFrame("Frame", nil, f)
    bar:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    bar:SetHeight(WIN.TITLE_H)
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", function() f:StartMoving() end)
    bar:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
        savePoint()
    end)
    f.titleBar = bar
    f.title = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.title:SetPoint("CENTER", bar, "CENTER", 0, 0)
    f.title:SetText(L["Recipe tree"])
    NS.Skin.TitleBar(bar, { text = f.title, place = TITLE_PLACE })
    buildMarks(f, bar)
    f.top = CreateFrame("Frame", nil, f)
    f.top:SetHeight(1)
    placeTop(f, 0)
    -- The test-mode marker (preview-mode): a localized text band, readable without hovering, docked
    -- by the library directly under the title bar, full width; its menu ends test mode.
    f.strip = NS.Widgets.TestStrip(f, {
        text  = L["Test mode: the Recipe tree shows a sample recipe, not your mats."],
        owner = addonName, icon = NS.Icon("info"),
        onEnd = function() NS.ToggleTestMode() end,
        dock = "title", titleBar = bar, window = f,
        onOffset = function(offset) placeTop(f, offset) end,
    })
    if f.strip then
        f.strip:SetFrameLevel(f:GetFrameLevel() + LAYERS.LEVEL.OVERLAY)
        f.strip:Hide()
    end
end

-- The body: a host frame under the title bar (or the test strip) holding the tree view; its empty
-- line is the window's `body`.
local function buildBody(f)
    f.bodyHost = CreateFrame("Frame", nil, f)
    f.bodyHost:SetPoint("TOPLEFT", f.top, "BOTTOMLEFT", 0, 0)
    f.bodyHost:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
    view = NS.TreeView:Create(f.bodyHost, { width = WIN.WIDTH, isOpen = function() return TW.IsShown() end })
    f.body = view.empty
end

local function build()
    local f = CreateFrame("Frame", WIN.NAME, UIParent, "BackdropTemplate")
    f:SetFrameStrata(LAYERS.STRATA.WINDOW)
    f:SetToplevel(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetSize(WIN.WIDTH, WIN.HEIGHT)
    f:Hide()
    frame = f
    applyPoint()
    buildTitle(f)
    buildBody(f)
    NS.ApplySkin(f)
    NS.Skin.Shell(f, { noTopBar = true })
    NS.Skin.Header(f, { bars = { f.titleBar } })
    if type(UISpecialFrames) == "table" then tinsert(UISpecialFrames, WIN.NAME) end
    return f
end

local function ensureFrame()
    return frame or build()
end

-- ── the body ────────────────────────────────────────────────────────────────────────────────

-- The body: test mode's sample, the window's root (a new one is set, so the first open's loads run),
-- or the one line.
local function paint()
    if NS.IsTestMode() then return view:ShowNode(NS.TestMode.TreeRoot()) end
    if not root then return view:Clear(L["Select a recipe in the Professions window to see its mats."]) end
    if view:Root() ~= root then return view:SetRoot(root) end
    view:Refresh()
end

--- Repaint the window from the current state (a no-op while it is closed). The view brackets its
--- own rebuild (one `tree` sample each), so nothing is bracketed here.
function TW.Refresh()
    if frame and frame.strip then frame.strip:SetShown(NS.IsTestMode()) end
    if not (frame and frame:IsShown()) then return end
    paint()
end

-- ── the openers ─────────────────────────────────────────────────────────────────────────────

--- The window frame, or nil before the first show (the suites and the skin-switch test read it).
function TW.Frame() return frame end

--- The window's tree view, nil before the first show.
function TW.View() return view end

function TW.IsShown() return frame ~= nil and frame:IsShown() == true end

--- Show the window. Refused while stood down, through the one refusal helper.
--- @return boolean shown
function TW.Show()
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) return false end
    local f = ensureFrame()
    f:Show()
    TW.Refresh()
    return true
end

function TW.Hide()
    if frame then frame:Hide() end
end

--- `/tc toggle`, the launcher's Show window entry (toggleWindow) and the Show window key binding.
--- @return boolean shown
function TW.Toggle()
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) return false end
    if TW.IsShown() then
        TW.Hide()
        return false
    end
    return TW.Show()
end

--- `/tc tree [item]` and an item link's Alt+click: the window on one item, given by id or by item
--- link. No item shows the window on what it had; a word that names no item prints the usage line
--- and leaves the window as it was. `mode` "usedIn" (a mats-bar slot's click, the plan's M6) shows
--- the recipes using the item instead of how it is made.
--- @param item number|string|nil
--- @param mode string|nil
--- @return boolean shown
function TW.ShowItem(item, mode)
    if item == nil or (type(item) == "string" and item:match("^%s*$")) then return TW.Show() end
    local id = tonumber(item) or Compat.ItemFromLink(item)
    if not id then
        NS.Print(L["Usage: /tc tree <item id or item link>"])
        return false
    end
    itemShown = id
    root = { itemID = id, usedIn = mode == "usedIn" or nil }
    return TW.Show()
end

--- The window on one recipe (the schematic's "Recipe tree ›" button while the dock is off).
--- @param recipeID number
--- @return boolean shown
function TW.ShowRecipe(recipeID)
    local id = tonumber(recipeID)
    if id then root = { recipeID = id } end
    return TW.Show()
end

--- The item ShowItem last asked for, or nil (the suites and diagnostics read it).
function TW.ShownItem() return itemShown end

--- Re-apply the stored position and repaint an open window (a profile switch).
function TW.ApplySettings()
    if not frame then return end
    applyPoint()
    TW.Refresh()
end

--- The stand-down: the window comes down with the addon (slash-commands-§7).
function TW.StandDown() TW.Hide() end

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
    if id then TW.ShowItem(id) end
end

--- Post-hook HandleModifiedItemClick once (hooksecurefunc). True once hooked.
--- @return boolean
function TW.HookItemClicks()
    if hooked then return true end
    hooked = Compat.PostHookGlobal("HandleModifiedItemClick", function(link, itemLocation)
        local ok, err = pcall(onItemClick, link, itemLocation)
        if not ok then NS.Debug("Tree", "Alt+click failed: %s", tostring(err)) end
    end)
    return hooked
end

NS.STAND_UP = NS.STAND_UP or {}
NS.STAND_UP[#NS.STAND_UP + 1] = function() TW.HookItemClicks() end

-- ---------------------------------------------------------------------------------------------
-- The Show window key binding (see the header), filed under its permanent name.
-- ---------------------------------------------------------------------------------------------
TW.TOGGLE_BUTTON = "TradeCraftToggleTree"
do
    local toggle = CreateFrame("Button", TW.TOGGLE_BUTTON, UIParent)   -- plain, not a secure template
    toggle:RegisterForClicks("AnyDown")                                -- one press, one toggle
    toggle:SetScript("OnClick", function() TW.Toggle() end)            -- the handler itself, never a copy
    toggle:Hide()
    TW.__toggleButton = toggle   -- the binding suites drive it by reference

    BINDING_HEADER_TRADECRAFT = C.BRAND
    local toggleCommand = ("CLICK %s:LeftButton"):format(TW.TOGGLE_BUTTON)
    -- The label's global name holds a space and a colon, so no identifier can spell it: rawset.
    rawset(_G, "BINDING_NAME_" .. toggleCommand, L["Toggle Recipe tree"])
    NS.BINDINGS = {
        { command = toggleCommand, tooltip = L["Shows or hides the Recipe tree window."] },
    }
end
