local _, NS = ...
-- modules/MatsTree.lua — NS.MatsTree, the Mats tree (v0.2.0's M4, its spec 3 and 7): a floating window
-- on one mat and the recipes that use it (NS.TreeModel's "used in" root), opened by a mats-bar slot's
-- click (NS.MatsBar.ClickItem) and by cross-tree navigation (NS.TreeNav). No slash verb opens it.
--
-- THE WINDOW is a child of UIParent, HIGH (LAYERS.STRATA.WINDOW), toplevel, clamped and in
-- UISpecialFrames (Escape closes it), at tree.matsPoint: drag-only state no control sets, written by
-- the title bar's drag stop alone, and never while tree.locked holds.
--
-- THE CHROME is NS.TreeChrome's: the title `TradeCraft - Mats Tree`, the marks back · forward · swap ·
-- lock · settings · close, the test strip, the column header Used in / Uses / Status / Can, the action
-- bar (Track and + Shopping list on the selected recipe row: NS.TreeView's `actOn = "selected"`) and
-- the library Footer ("Used in N recipes · K known" left, the version right). There is no right pane:
-- each row's tooltip carries its facts.
--
-- THE MARKS. Back and forward step through the roots this window opened (NS.TreeNav's history, capped
-- at C.NAV.HISTORY_MAX); swap opens the selected row (the root when none) in the Recipe tree. Each is
-- disabled and dimmed with nowhere to go, and swap in test mode too (NS.TreeChrome.SetMarkEnabled),
-- repainted after every paint of the view. The lock mark is the Recipe tree's, over the same shared row (tree.locked, through
-- NS.SetByPath): while locked the title bar does not drag and the frame is not movable.
--
-- TEST MODE (preview-mode): while the window is up it shows test mode's used-in sample
-- (NS.TestMode.MatsRoot) under the strip; test mode does not open it. The sample acts on nothing.
--
-- THE ROW MENU closes with the window (the frame's OnHide: Escape, the close mark, the stand-down),
-- since the library's shared menu outlives it (NS.TreeNav.CloseMenu).

NS.MatsTree = NS.MatsTree or {}
local MT = NS.MatsTree
local L, C = NS.L, NS.Constants
local WIN, LAYERS = C.MATS_TREE, C.LAYERS
local Compat = NS.Compat

local frame, view, chrome, root
local history

local function running() return not NS.IsStoodDown() end
-- A positive whole id (an item or a recipe); 0, a negative or a fraction names nothing.
local function isId(n) return type(n) == "number" and n > 0 and n % 1 == 0 end
local function locked() return NS.GetSetting("tree.locked") == true end
local function art(name) return NS.TreeChrome.Art(name) end

local function hist()
    history = history or NS.TreeNav.NewHistory(C.NAV.HISTORY_MAX)
    return history
end

-- A refusal while stood down, printed: true when refused (before any state moves).
local function refused()
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) end
    return refusal ~= nil
end

local function treeStore()
    local p = NS.db and NS.db.profile
    return type(p) == "table" and type(p.tree) == "table" and p.tree or nil
end

-- ── the placement and the marks ─────────────────────────────────────────────────────────────

local function place()
    local store = treeStore()
    local pt = store and store.matsPoint
    frame:ClearAllPoints()
    if type(pt) == "table" and type(pt[1]) == "string" then
        frame:SetPoint(pt[1], UIParent, pt[2] or pt[1], tonumber(pt[3]) or 0, tonumber(pt[4]) or 0)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

local function paintMarks()
    if not frame then return end
    local extras = chrome and chrome.hb and chrome.hb.extras or {}
    local h = hist()
    NS.TreeChrome.SetMarkEnabled(extras.back, h:CanBack())
    NS.TreeChrome.SetMarkEnabled(extras.forward, h:CanForward())
    local node = view and view:SelectedNode()
    local live = view ~= nil and NS.TreeNav.Live(view)
    NS.TreeChrome.SetMarkEnabled(extras.swap, live and NS.TreeNav.Target(node, "mats") ~= nil)
    if extras.lock and type(extras.lock.SetArt) == "function" then
        extras.lock:SetArt(locked() and "lock" or "unlock")
    end
    frame:SetMovable(not locked())
end

local function toggleLock() NS.SetByPath("tree.locked", not locked()) end

-- The title-bar extras, inward of settings and close: back · forward · swap · lock (catalog art names).
local function extras()
    return {
        { key = "back", icon = art("chevron-left"), glyph = L["‹"], tip = L["Back"], onClick = function() MT.Back() end },
        { key = "forward", icon = art("chevron-right"), glyph = L["›"], tip = L["Forward"],
          onClick = function() MT.Forward() end },
        { key = "swap", icon = art("transfer"), glyph = L["‹›"], tip = L["Open in the other tree"],
          onClick = function() NS.TreeNav.Swap(view, "mats") end },
        { key = "lock", icon = "unlock", glyph = L["L"], onClick = toggleLock, tip = L["Lock or unlock the window"] },
    }
end

-- ── building ────────────────────────────────────────────────────────────────────────────────

local function dragStart()
    if locked() then return end
    frame:StartMoving()
end

-- tree.matsPoint is the one saved position: the client's own layout cache keeps none.
local function dragStop()
    frame:StopMovingOrSizing()
    if type(frame.SetUserPlaced) == "function" then pcall(frame.SetUserPlaced, frame, false) end
    if locked() then return end
    local store = treeStore()
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    if store and point then store.matsPoint = { point, relativePoint, x, y } end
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
    chrome = NS.TreeChrome.Build(f, {
        title = NS.TreeChrome.Title(L["Mats Tree"]), close = function() MT.Hide() end,
        extras = extras(), columns = NS.TreeRows.MatsColumns(), actions = true,
        testText = L["Test mode: the Mats tree shows a sample mat, not your recipes."],
        onDragStart = dragStart, onDragStop = dragStop,
    })
    view = NS.TreeView:Create(chrome.body, {
        width = WIN.WIDTH, isOpen = function() return MT.IsShown() and running() end,
        columns = NS.TreeRows.MatsColumns(), actionBar = chrome.actionBar, tipGroup = f,
        nav = "mats", noDetail = true, actOn = "selected",
        onStatus = function(text) chrome:SetStatus(text) end,
        onLayout = function(w) chrome:SetColumnsWidth(w) end,
        onPaint = function() paintMarks() end,
    })
    f.body = view.empty
    f:SetScript("OnHide", function() NS.TreeNav.CloseMenu(view) end)
    if type(UISpecialFrames) == "table" then tinsert(UISpecialFrames, WIN.NAME) end
    place()
    paintMarks()
    return f
end

local function ensureFrame() return frame or build() end

-- ── the body ────────────────────────────────────────────────────────────────────────────────

local function paint()
    if NS.IsTestMode() then return view:ShowNode(NS.TestMode.MatsRoot(), NS.TestMode.MatsStatus()) end
    if not root then return view:Clear(L["Click a mat on the mats bar to see the recipes that use it."]) end
    if view:Root() ~= root then return view:SetRoot(root) end
    view:Refresh()
end

--- Repaint the window from the current state (a no-op while it is closed); the view brackets its own
--- rebuild (one `tree` sample).
function MT.Refresh()
    if chrome and chrome.strip then chrome.strip:SetShown(NS.IsTestMode()) end
    if not (frame and frame:IsShown()) then return end
    paint()
    paintMarks()
end

-- ── the surface ─────────────────────────────────────────────────────────────────────────────

function MT.Frame() return frame end
function MT.View() return view end
function MT.Chrome() return chrome end
function MT.IsShown() return frame ~= nil and frame:IsShown() == true end
function MT.CanBack() return hist():CanBack() end
function MT.CanForward() return hist():CanForward() end
function MT.ShownItem() return root and root.itemID or nil end

--- Show the window on what it had. Refused while stood down.
--- @return boolean shown
function MT.Show()
    if refused() then return false end
    local f = ensureFrame()
    f:Show()
    MT.Refresh()
    return true
end

function MT.Hide()
    if frame then frame:Hide() end
end

--- @return boolean shown
function MT.Toggle()
    if MT.IsShown() then
        MT.Hide()
        return false
    end
    return MT.Show()
end

--- The window on one item (a positive whole id, or a link) and the recipes that use it, pushed onto
--- the history. Anything else (a word, 0, a negative or fractional id), or a refusal, moves nothing.
--- @param item number|string
--- @return boolean shown
function MT.ShowItem(item)
    local id = tonumber(item) or Compat.ItemFromLink(item)
    if not isId(id) or refused() then return false end
    hist():Push({ itemID = id, usedIn = true })
    root = hist():Current()
    return MT.Show()
end

local function step(to)
    if not to then return false end
    root = to
    MT.Refresh()
    return true
end

--- Back to the root opened before this one. False (nothing moves) at the start.
--- @return boolean
function MT.Back()
    if not hist():CanBack() then return false end
    return step(hist():Back())
end

--- Forward to the root stepped back from. False (nothing moves) at the end.
--- @return boolean
function MT.Forward()
    if not hist():CanForward() then return false end
    return step(hist():Forward())
end

--- Re-place and repaint (a setting changed: the shared lock; a profile switch; the stand-up).
function MT.ApplySettings()
    if not frame then return end
    place()
    MT.Refresh()
    if not frame:IsShown() then paintMarks() end   -- Refresh paints them while the window is up
end

--- The stand-down: the window comes down with the addon (slash-commands-§7).
function MT.StandDown()
    if frame then frame:Hide() end
end
