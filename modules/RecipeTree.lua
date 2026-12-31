local _, NS = ...
-- modules/RecipeTree.lua — NS.RecipeTree, the Recipe tree: ONE window with two placements (v0.2.0's
-- M2, its spec 6), the RECIPE_SELECTED sender, the item link's Alt+click and the Show window
-- binding's button and label (launcher-§6: one module owns the binding globals).
--
-- ONE FRAME, TWO PLACEMENTS. `TradeCraftRecipeTree` is always a child of UIParent.
--   docked    anchored TOPLEFT / BOTTOMLEFT to ProfessionsFrame's TOPRIGHT / BOTTOMRIGHT, past the
--             side tabs other addons hang there (Compat.RightEdgeTabs, re-read now and on the next
--             frame on every host show), W wide, at the host's strata (Compat.FrameStrata).
--   floating  at tree.point (drag-only state, written by the title bar's drag stop alone),
--             W x FLOAT_H, HIGH (LAYERS.STRATA.WINDOW).
-- ONE WIDTH (the window redo's decision 1): C.RECIPE_TREE.W (820 since round 3 R2) in both placements,
-- the tree pane C.RECIPE_TREE.TREE_W (330) and the card pane the rest; RT.Width() answers the width
-- laid out. FOLDED (round 3 R2, the fold mark): C.RECIPE_TREE.FOLD_W (342, the tree pane and its two
-- margins) in both placements, the right pane off (the view's SetDetailShown) and the title fitted
-- between the left edge and the marks (the chrome's SetTitleFit). The fold is char.treeFolded, a
-- char-scope bool row drawn by no control and written here alone, so a profile switch, copy or reset
-- never reaches it and a /reload keeps it. A selection while folded does not unfold it. Every write
-- of the row (the fold mark, the page's Defaults, the CLI) re-places the window through its onChange
-- (RT.ApplyFold), so the window and the setting never disagree. Folding a floating window re-anchors
-- it TOPLEFT where it stands first (as RT.Float does), so its left edge stays; docked, the window's
-- left edge is anchored to the host either way. Test mode's sample window (testShown) is laid out
-- unfolded, so the skin picker previews the card, and its fold mark moves no state. The panes are
-- laid out in the body's width (the chrome's BodyWidth), and unfolded the column header spans the
-- tree pane alone (the chrome's SetHeaderSpan) while the right pane's fill rises through it.
-- MINIMIZED (MIN-TC, the M6 minimize rollout, rulings D2 and D6): the stock minimize mark sits inward of
-- settings and shows only while the window FLOATS (hidden docked: a window docked to its host folds
-- nothing); the chrome's one Fold folds the floating window to its title bar (the column header, the
-- panes, the action bar and the Footer hide). Folded is the `tree.minimized` profile row (like the
-- lock), written by the mark alone (RT.Minimize), re-placing the window through its onChange
-- (RT.ApplyMinimize); existing profiles start expanded. A docked window is always laid out expanded
-- and folds again when it floats. A fold writes no saved point: a folded window stands by its top
-- edge where the expanded one's would be (NS.TreeChrome.FoldPoint). The details fold above keeps its
-- own chevron mark beside it; its tooltips read Hide details / Show details (D6). Test mode's sample
-- window is laid out expanded and its minimize mark moves no state, as its details fold does.
-- Placement() is "docked" exactly when tree.dock is true and the follower IsVisible(); otherwise
-- "floating". THE FOLLOWER is a 1x1 frame of ours parented to ProfessionsFrame: its OnShow / OnHide
-- drive the docked window (RT.OnHostShown). Nothing is hooked on ProfessionsFrame and no field is
-- ever written to it; the window only anchors to it. Its shown flag never changes, so only its
-- IsVisible tracks the host.
--
-- THE FADE (FF-2, LibKa0s#98): every show goes through LibKa0s-Widgets-1.0's fader (NS.FadeShow, quiet
-- ones too, so a show during a fade-out reverses it), and the player's close (RT.Hide) fades out, its
-- real Hide and onWindowHide landing at the fade's end; RT.IsShown is the logical state. The quiet
-- hides (the host's close, the stand-down, test mode's) land at once through NS.HideNow, inside the
-- quiet bracket, so they never read as the player's. A player's close still fading when the host
-- closes completes at once as the player's (char.treeOpen written). Escape still hides at once.
--
-- THE OPENERS. The `Recipe tree ›` button (TREE_TOGGLE: RT.ToggleFromButton), the side button in the
-- Professions window's side-tab column while the tree is closed (NS.TreeReopen, modules/TreeReopen.lua:
-- RT.ShowRecipe on the current recipe, else RT.Show), the launcher's Show window,
-- `/tc show|hide|toggle`, the binding, `/tc tree <item>`, an item link's Alt+click, test mode, the
-- mat view (RT.ShowUsedIn, round 3 R3: the recipe root's Ctrl-click and the menu's first row, and
-- since R4 a mats-bar slot's click: an item alone with the card on Used in, pinned) and a Used in
-- row's click on the reagent card (PinRecipe). The side button
-- follows this file's window and follower: their OnShow / OnHide, ApplySettings and the stand-down
-- call NS.TreeReopen (Update, Hide) at call time.
--
-- OPENING WITH THE HOST (round 5, the owner: "the recipe tree window should open by default whenever
-- I open a profession window"): tree.open is a drawn preference on the Recipe Tree page, `Open
-- with the Professions window` (default on), and nothing in this file writes it. While it
-- holds, every show of the Professions window docks the tree (while tree.dock). A hide the player
-- makes (the close mark, Escape, `/tc hide`, the button, the side button) is remembered for this
-- character (char.treeOpen = false, round 5d, the owner: "if i closed it; next time i reopen the
-- professions tab it should stay closed"): no setting change and no later host show brings it back.
-- A show the player asks for writes char.treeOpen = true. Escape closing the tree and the host in
-- one frame is the host's close: the same-frame close is taken back (Compat.FrameTime). The follower's hide
-- and the stand-down hide quietly; test mode's own show and hide are quiet too, and so is ANY hide of
-- the window test mode put up (testShown: Escape, the close mark, the skin picker's preview), until a
-- show the player asks for makes it the player's window again. Escape closes both windows in either
-- order: the host's hide ends the visit whichever hid first. Turning the preference off leaves an
-- open tree up; it says what the host's next show does.
--
-- FOLLOWING THE SELECTION. Every stand-up registers one EventRegistry callback for
-- "ProfessionsRecipeListMixin.Event.OnRecipeSelected" (owner NS.RecipeTree), the stand-down
-- unregisters it; the callback reads the recipeInfo in either shape, (owner, recipeInfo, list) or
-- (recipeInfo, list), and sends RECIPE_SELECTED(recipeID). The tree follows it in both placements
-- while IsFollowing(); ShowItem, ShowUsedIn and PinRecipe pin it, ShowRecipe and the button
-- un-pin it. A re-fired selection of the same recipe keeps its folds.
--
-- THE CHROME (v0.2.0's M3) is NS.TreeChrome's: the title `TradeCraft - Recipe Tree` in both
-- placements, the marks shop · fold · dock · lock · settings · close (round 3 R2 removed the swap mark;
-- R4 retired the second tree it opened), the test strip, the column header
-- Reagent / Source / Have (modules/TreeRows.lua), the action bar (Add to tracker and
-- Add to shopping list; round 4 took the stepper off it) and the library Footer (the roll-up left, the version right). The shop
-- mark (the window redo's decision 10) opens or closes the shopping list (NS.ShoppingWindow.Toggle);
-- its art is `cart`, restored from the vendored tag; its `$` glyph shows only if the art were pending.
-- The fold mark (round 3 R2) folds the right pane away and back (RT.Fold); its art is the declared
-- `chevron-left` while open and `chevron-right` while folded (the mockup's split-pane icon is not in
-- the catalog: pending the owner, docs/known-limitations.md), its glyph `«`.
--
-- THE TITLE BAR. Dragging the docked title bar floats the window where it was (RT.Float) and keeps
-- moving it; the dock mark (a HeaderButtons extra, `external-link`, turned 180 degrees while
-- floating) docks and undocks it; the lock mark (tree.locked) stops both drags. Docking while the
-- Professions window is closed writes tree.dock and leaves the window where it floats: it docks on
-- the host's next show.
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

local frame, view, chrome, follower, pf
local root            -- what the window shows: { recipeID = } or { itemID = }, nil for none
local itemShown       -- the item ShowItem asked for (diagnostics, the suites)
local following = true
local offset = 0      -- how far past the host's edge other addons' tabs reach
local placed          -- the placement the last place() laid out
local laidW           -- the width the last place() gave the window (RT.Width)
local laidFolded      -- whether the last place() laid the window out folded
local quiet = false   -- a hide or show in progress is not the player's (no closedVisit)
local testShown = false   -- test mode put the window up (RT.Show{quiet}): its hide is not the player's
local closedVisit = false -- the player hid the tree during this visit of the Professions window
local requested, registered, hooked = false, false, false

local function running() return not NS.IsStoodDown() end
-- A positive whole id (an item or a recipe); 0, a negative or a fraction names nothing.
local function isId(n) return type(n) == "number" and n > 0 and n % 1 == 0 end
local function dockWanted() return NS.GetSetting("tree.dock") == true end
-- The host brings the tree up while the preference holds and the player did not leave it closed
-- (char.treeOpen, round 5d: a close is remembered across visits and reloads, per character).
local function openWanted()
    return NS.GetSetting("tree.open") == true and NS.GetSetting("char.treeOpen") ~= false
end

-- Remember the player's open or close (char.treeOpen), written only on a change.
local closedAt                -- Compat.FrameTime() of the player's last close with the host up
local function rememberOpen(v)
    if NS.GetSetting("char.treeOpen") ~= v then NS.SetByPath("char.treeOpen", v) end
end
local function locked() return NS.GetSetting("tree.locked") == true end
local function folded() return NS.GetSetting("char.treeFolded") == true end
-- Folded on screen: the player's fold, except on test mode's sample window (the skin preview's card).
local function shownFolded() return folded() and not testShown end
local function minimized() return NS.GetSetting("tree.minimized") == true end
-- Minimized on screen (MIN-TC): the player's, while the window floats, except on test mode's sample.
local function shownMinimized() return minimized() and placed == "floating" and not testShown end

-- A refusal while stood down, printed: true when refused (before any state moves).
local function refused()
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) end
    return refusal ~= nil
end

-- A catalog art name, nil while its file waits on D6; NS.TreeChrome is read at call time.
local function art(name) return NS.TreeChrome.Art(name) end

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
    local pt = NS.TreeChrome.ScreenPoint(frame, chrome:IsFolded())   -- folded: by its top (TC-M6REV)
    if store and pt then store.point = pt end
end

-- Floating at tree.point, else the screen's center; minimized, by its top edge where the expanded
-- window's would be, and only its title bar tall (MIN-TC: the saved point is never written).
local function placeFloating(w)
    local store = treeStore()
    local pt = store and store.point
    if not (type(pt) == "table" and type(pt[1]) == "string") then pt = { "CENTER", "CENTER", 0, 0 } end
    local down = shownMinimized()
    frame:ClearAllPoints()
    NS.TreeChrome.PlaceAt(frame, pt, down and WIN.FLOAT_H or nil)
    frame:SetSize(w, down and chrome:FoldedHeight() or WIN.FLOAT_H)
    laidW = w
    frame:SetClampedToScreen(true)
    frame:SetFrameStrata(LAYERS.STRATA.WINDOW)
    if view then view:Layout(chrome:BodyWidth(w)) end
end

--- How far past ProfessionsFrame's right edge a docked surface starts: other addons' side tabs (the
--- follower skipped), re-read now, plus C.RECIPE_TREE.GAP. The docked window stands there, and so
--- does the side button (NS.TreeReopen) when the side-tab column has no slot for it. 0 + GAP with no host.
--- `skip` is one more frame left out of the read (the side button placing itself past the others).
--- @param skip table|nil
--- @return number
function RT.DockX(skip)
    local without = { [follower] = true }
    if skip then without[skip] = true end
    local reach = pf and Compat.RightEdgeTabs(pf, without) or 0
    if not skip then offset = reach end   -- RT.Offset reads the docked window's read
    return reach + WIN.GAP
end

local function placeDocked(w)
    local x = NS.TreeChrome.Unscaled(frame, RT.DockX())   -- the same gap on screen at any scale
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", pf, "TOPRIGHT", x, 0)
    frame:SetPoint("BOTTOMLEFT", pf, "BOTTOMRIGHT", x, 0)
    frame:SetWidth(w)
    laidW = w
    frame:SetClampedToScreen(false)   -- clamped, a narrow screen would push it over the host
    frame:SetFrameStrata(Compat.FrameStrata(pf))
    if view then view:Layout(chrome:BodyWidth(w)) end
end

--- The width the window was laid out at: C.RECIPE_TREE.W in both placements (decision 1), or
--- C.RECIPE_TREE.FOLD_W while folded (round 3 R2).
--- @return number
function RT.Width() return laidW or WIN.W end

--- Whether the right pane is folded away (char.treeFolded).
--- @return boolean
function RT.IsFolded() return folded() end

local paintMarks   -- defined with the marks below

-- Lay the window out for its placement, and the marks' faces for it.
local function place()
    if not frame then return end
    NS.TreeChrome.ApplyScale(frame, "tree.scale")   -- D-1: before the points, which are in its units
    placed = RT.Placement()
    local fold = shownFolded()
    laidFolded = fold
    local w = fold and WIN.FOLD_W or WIN.W
    if placed == "docked" then placeDocked(w) else placeFloating(w) end
    if view then view:SetDetailShown(not fold) end
    chrome:SetHeaderSpan((not fold and view) and C.TREE.PAD + view.treeWidth or nil)
    chrome:SetTitleFit(fold)
    paintMarks()
    chrome:SetMinimizeShown(placed == "floating")   -- D2: the mark only while the window floats
    chrome:ApplyFold()
end

-- Re-read the edge now and once more on the next frame (a tab another addon places from its OnShow).
local function placeSoon()
    place()
    NS.addon:ScheduleTimer(function() place() end, 0)
end

-- ── the marks: shop, fold, dock, lock, settings, close ─────────────────────────────────────

local function marks() return chrome and chrome.hb end

local function dockTip()
    if RT.Placement() == "docked" then return L["Undock"] end
    if Compat.Shown(pf) then return L["Dock beside the Professions window"] end
    return L["Docks beside the Professions window when it opens"]
end

-- The fold mark's face: the chevron that points the pane away while open, back while folded.
local function paintFold(fold)
    if not fold then return end
    local isFolded = laidFolded == true
    local foldArt = isFolded and art("chevron-right") or art("chevron-left")
    if foldArt and type(fold.SetArt) == "function" then fold:SetArt(foldArt) end
    fold.__tip = isFolded and L["Show details"] or L["Hide details"]   -- ruling D6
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
    if dock then dock.__tip = dockTip() end   -- the fold mark's alike (paintFold), the same register row
    if lock and type(lock.SetArt) == "function" then lock:SetArt(locked() and "lock" or "unlock") end
    paintFold(extras.fold)
    frame:SetMovable(not locked())
end

local function toggleLock() NS.SetByPath("tree.locked", not locked()) end

local function dockClick()
    if RT.Placement() == "docked" then RT.Float() else RT.Dock() end
end

-- The title-bar extras (standalone-windows, *Title-bar controls*), inward of settings and close:
-- shop · fold · dock · lock, catalog art names resolved by LibKa0s-Media.
local function extras()
    return {
        { key = "shop", icon = art("cart"), glyph = L["$"], onClick = function() NS.ShoppingWindow.Toggle() end,
          tip = L["Show or hide the shopping list"] },
        { key = "track", icon = art("task"), glyph = L["T"], onClick = function() NS.Tracker.Toggle() end,
          tip = L["Show or hide the tracker"] },
        { key = "fold", icon = art("chevron-left"), glyph = L["«"], onClick = function() RT.Fold() end,
          tip = L["Hide details"] },
        { key = "dock", icon = art("external-link"), glyph = L["D"], onClick = dockClick, tip = L["Undock"] },
        { key = "lock", icon = "unlock", glyph = L["L"], onClick = toggleLock, tip = L["Lock or unlock the window"] },
    }
end

-- ── building ────────────────────────────────────────────────────────────────────────────────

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
    if locked() then return end   -- a locked window saves no point
    if placed == "floating" then savePoint() end
end

-- What a row's tooltip opens beside: the window, and docked the Professions window with it, so a
-- tooltip with no room on the right never lands over ProfessionsFrame (nothing is written onto it).
local function tipGroup()
    if RT.Placement() == "docked" and pf then return { main = frame, panels = { pf } } end
    return frame
end

local function buildBody(f)
    view = NS.TreeView:Create(chrome.body, {
        width = WIN.W, treeWidth = WIN.TREE_W, isOpen = function() return RT.IsShown() and running() end,
        columns = NS.TreeRows.RecipeColumns(), actionBar = chrome.actionBar, tipGroup = tipGroup,
        detail = function(v, pane, node) NS.TreeCard.Paint(v, pane, node) end,   -- the card (M5), read at call time
        onPaint = function() paintMarks() end,
        onStatus = function(text) chrome:SetStatus(text) end,
        onLayout = function(w) chrome:SetColumnsWidth(w) end, paneRise = chrome:HeaderRise(),
        paneDrop = chrome:BodyDrop(),
    })
    f.body = view.empty
end

-- The window's own hide: a hide the player made keeps the tree closed for the rest of this visit of
-- the Professions window (see the header). Still flagged shown, an ancestor hid it (UIParent: Alt+Z,
-- a cinematic), not the player.
local function onWindowHide()
    NS.TreeNav.CloseMenu(view)   -- the shared row menu outlives the window (every hide, quiet ones too)
    if frame:IsShown() then return end
    local sample = testShown
    testShown = false
    if quiet or sample then return end   -- test mode's sample window is not the player's (F-001)
    if not Compat.Shown(pf) then return rememberOpen(false) end   -- floating, the host closed
    closedVisit = true
    closedAt = Compat.FrameTime()
    rememberOpen(false)
end

local function build()
    local f = CreateFrame("Frame", WIN.NAME, UIParent, "BackdropTemplate")
    f:SetFrameStrata(LAYERS.STRATA.WINDOW)
    f:SetToplevel(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetSize(WIN.W, WIN.FLOAT_H)
    f:Hide()
    frame = f
    chrome = NS.TreeChrome.Build(f, {
        title = NS.TreeChrome.Title(L["Recipe Tree"]), close = function() RT.Hide() end,
        extras = extras(), columns = NS.TreeRows.RecipeColumns(), actions = true,
        testText = L["Test mode: the Recipe tree shows a sample recipe, not your mats."],
        onDragStart = dragStart, onDragStop = dragStop,
        -- MIN-TC: built hidden, shown while floating (place); the click is RT.Minimize's, through
        -- the row; the window's height is placeFloating's.
        minimize = {
            get = shownMinimized, shown = false,
            set = function(down) NS.SetByPath("tree.minimized", down) end,
            onClick = function() RT.Minimize() end,
        },
    })
    buildBody(f)
    f:SetScript("OnShow", function()
        NS.TreeReopen.Update()
        NS.Tracker.Raise()   -- the tracker stays over the tree (round 5b)
    end)
    f:SetScript("OnHide", function()
        onWindowHide()
        NS.TreeReopen.Update()   -- the way back in (modules/TreeReopen.lua)
    end)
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
    if NS.IsTestMode() then return view:ShowNode(NS.TestMode.TreeRoot(), NS.TestMode.TreeStatus()) end
    if not root then return view:Clear(L["Select a recipe in the Professions window to see its mats."]) end
    if view:Root() ~= root then return view:SetRoot(root) end
    view:Refresh()
end

--- Repaint the window from the current state (a no-op while it is closed). The view brackets its
--- own rebuild (one `tree` sample each).
function RT.Refresh()
    if chrome then chrome:ShowStrip(NS.IsTestMode()) end
    if not RT.IsShown() then return end
    paint()
end

-- ── the openers ─────────────────────────────────────────────────────────────────────────────

function RT.Frame() return frame end
function RT.View() return view end
function RT.Chrome() return chrome end
function RT.Follower() return follower end
function RT.Offset() return offset end
--- Whether the window is on screen: the LOGICAL state (THE FADE), false from the start of a fade-out.
function RT.IsShown() return frame ~= nil and NS.FadeShown(frame) end
function RT.IsFollowing() return following end
function RT.Current() return root and root.recipeID or nil end
--- What the window shows: { recipeID = }, { itemID = } or the mat view's { itemID =, mat = true }.
function RT.Root() return root end
function RT.ShownItem() return itemShown end
function RT.IsAttached() return follower ~= nil end

--- Show the window, placed for where it is. Refused while stood down. `opts.quiet` (test mode): no
--- later hide of the window it put up is the player's; otherwise the player asked for it, which ends
--- this visit's close.
--- @param opts table|nil
--- @return boolean shown
function RT.Show(opts)
    if refused() then return false end
    local wasShown = RT.IsShown()
    -- one TIMING line per show (NS.OpenTimer): an open's budget is 50 ms, a re-show's (a new root
    -- while open) 16 ms
    local timer = NS.OpenTimer(wasShown and "Recipe tree show" or "Recipe tree open", wasShown and "transition" or "open")
    local f = ensureFrame()
    local asked = not (opts and opts.quiet)
    if asked then testShown = false elseif not wasShown then testShown = true end
    place()   -- after testShown: the sample is laid out unfolded
    NS.FadeShow(f)   -- THE FADE: fades in, or reverses a fade-out under way
    if asked then
        closedVisit = false
        rememberOpen(true)
    end
    RT.Refresh()
    timer:Done()
    return true
end

--- Hide the window. `opts.quiet` (test mode) is not the player's; otherwise the tree stays closed for
--- the rest of this visit of the Professions window.
--- @param opts table|nil
function RT.Hide(opts)
    if not frame then return end
    if opts and opts.quiet then return quietly(function() NS.HideNow(frame) end) end
    NS.FadeHide(frame)   -- THE FADE: the real Hide (and onWindowHide, the player's close) at its end
    NS.TreeReopen.Update()   -- the way back in shows from the start of the fade-out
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

-- An item id from `item` (an id or a link), or nil after printing the usage line.
local function itemArg(item)
    local id = tonumber(item) or Compat.ItemFromLink(item)
    if isId(id) then return id end
    NS.Debug("Tree", "%s names no item", item)
    NS.Print(L["Usage: /tc tree <item id or item link>"])
    return nil
end

--- `/tc tree [item]` and an item link's Alt+click: the window on one item
--- (id or link), pinned (it stops following the selection). No item shows the window on what it had;
--- a word that names no item prints the usage line.
--- @param item number|string|nil
--- @return boolean shown
function RT.ShowItem(item)
    if item == nil or (type(item) == "string" and item:match("^%s*$")) then return RT.Show() end
    local id = itemArg(item)
    if not id or refused() then return false end   -- a refused open pins nothing
    itemShown, following = id, false
    root = { itemID = id }
    return RT.Show()
end

--- The mat view (round 3 R3): the window on one item alone, its only header band, with the card on
--- its Used in tab, pinned. The recipe root's Ctrl-click opens it (NS.TreeNav.ShowUsedIn); clicking a recipe
--- in the card's Used in list opens that recipe's full tree. Its argument and refusals are ShowItem's.
--- A mats-bar slot's click opens it too (round 3 R4, NS.MatsBar.ClickItem: the retired used-in window's
--- job). It asks for the card, so a folded window unfolds (RT.Fold, after the show: the sample's testShown
--- is cleared by then). In test mode it only shows the sample: the real root, pin and item stay as they
--- were (test mode acts on nothing). The mat view holds its pin until the next recipe picked in the
--- Professions list (follow, below), so a casual slot click never keeps the tree off the list.
--- @param item number|string|nil
--- @return boolean shown
function RT.ShowUsedIn(item)
    if item == nil or (type(item) == "string" and item:match("^%s*$")) then return RT.Show() end
    local id = itemArg(item)
    if not id or refused() then return false end
    if NS.IsTestMode() then return RT.Show() end
    itemShown, following = id, false
    root = { itemID = id, mat = true }
    if not RT.Show() then return false end
    if folded() then RT.Fold(false) end
    view:Select("m" .. id)
    NS.TreeCard.SetTab(view, "usedIn")
    return true
end

--- The window on one recipe, following the selection again.
--- @param recipeID number
--- @return boolean shown
function RT.ShowRecipe(recipeID)
    if refused() then return false end
    local id = tonumber(recipeID)
    if id then
        NS.DebugForget("treePin")   -- following again: a later pin says so afresh
        following = true
        if not (root and root.recipeID == id) then root = { recipeID = id } end
    end
    return RT.Show()
end

--- A Used in row's click on the reagent card: the window on one recipe, pinned (it stops following the
--- selection until ShowRecipe or the button).
--- @param recipeID number
--- @return boolean shown
function RT.PinRecipe(recipeID)
    local id = tonumber(recipeID)
    if not isId(id) or refused() then return false end
    itemShown, following = nil, false
    if not (root and root.recipeID == id) then root = { recipeID = id } end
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

-- tree.point takes the window's current screen spot by its top left (a window not yet on screen
-- has none to take, and keeps its point).
local function keepTopLeft(f)
    local store = treeStore()
    local pt = store and NS.TreeChrome.TopLeft(f)
    if pt then store.point = pt end
end

--- Float the window where it is now (the docked title bar's drag, the dock mark): tree.point takes
--- its current screen spot, then tree.dock = false through the seam.
function RT.Float()
    local f = ensureFrame()
    keepTopLeft(f)
    NS.SetByPath("tree.dock", false)
    place()
end

--- Lay the window out for char.treeFolded (the row's onChange, settings/Pages.lua: every write of it,
--- the fold mark's, the page's Defaults, the CLI). A floating window whose fold changes keeps its left
--- edge (re-anchored TOPLEFT where it stands first). A no-op before the window exists.
function RT.ApplyFold()
    if not frame then return end
    if placed == "floating" and laidFolded ~= shownFolded() then keepTopLeft(frame) end
    place()
end

--- Fold the right pane away (true), bring it back (false) or toggle it (nil): the fold mark. Writes
--- char.treeFolded through the seam, whose onChange re-places the window (RT.ApplyFold). Refused
--- while stood down; on test mode's sample window it moves nothing (test mode stores no state).
--- @param on boolean|nil
--- @return boolean folded
function RT.Fold(on)
    if refused() or testShown then return folded() end
    if on == nil then on = not folded() end
    on = on == true
    NS.SetByPath("char.treeFolded", on)
    return on
end

--- Lay the window out for tree.minimized (the row's onChange: the minimize mark, a profile switch,
--- the page's Defaults, the CLI). A no-op before the window exists.
function RT.ApplyMinimize()
    if not frame then return end
    place()
end

--- Fold the floating window to its title bar (true), expand it (false) or toggle it (nil): the
--- minimize mark (MIN-TC). Writes tree.minimized through the seam, whose onChange re-places the
--- window (RT.ApplyMinimize). Refused while stood down; on test mode's sample window it moves nothing.
--- @param on boolean|nil
--- @return boolean minimized
function RT.Minimize(on)
    if refused() or testShown then return minimized() end
    if on == nil then on = not minimized() end
    on = on == true
    NS.SetByPath("tree.minimized", on)
    return on
end

--- Whether the floating window is folded to its title bar on screen now (MIN-TC).
--- @return boolean
function RT.IsMinimized() return frame ~= nil and shownMinimized() end

--- Dock the window (the dock mark): tree.dock = true through the seam. With the Professions window
--- closed it stays where it floats and docks on the host's next show.
function RT.Dock()
    NS.SetByPath("tree.dock", true)
    place()
end

local hostShown   -- defined below: the docked window follows its host

--- The follower's OnShow (true) and OnHide (false): the docked window follows its host, then the
--- side button follows both (now, and on the next frame with the edge re-read, as placeSoon does).
--- @param shown boolean
function RT.OnHostShown(shown)
    if shown then NS.TreeReopen.Update() end   -- the button first: the tree's edge read counts it
    hostShown(shown)
    NS.TreeReopen.Update()
    -- no timer while stood down (slash-commands-§7): the button is down with the addon anyway
    if shown and running() then NS.addon:ScheduleTimer(function() NS.TreeReopen.Update() end, 0) end
end

-- The host hid: the visit ends, and a docked tree goes down with it (see hostShown).
local function hostHidden()
    closedVisit = false   -- the visit is over: the next show docks the tree unless char.treeOpen is off
    -- Escape closes the tree, then the host, in one frame: the host's close, not the player's,
    -- so a close made this same frame is taken back (both times read, Compat.FrameTime).
    local now = Compat.FrameTime()
    if closedAt and now and closedAt == now then rememberOpen(true) end
    closedAt = nil
    if frame and NS.FadeIsFading(frame) == "out" then
        -- THE FADE: the player's own close, still fading, lands now as the player's (char.treeOpen
        -- written); the visit is over all the same.
        NS.HideNow(frame)
        closedVisit, closedAt = false, nil
    elseif frame and frame:IsShown() and placed == "docked" then
        quietly(function() NS.HideNow(frame) end)
    end
end

-- Why the host's show brings no tree up: the first thing that keeps it closed.
local function closedWhy()
    if not dockWanted() then return "set not to dock" end
    if NS.GetSetting("tree.open") ~= true then return "set not to open" end
    if closedVisit then return "closed this visit" end
    return "closed by the player"
end

hostShown = function(shown)
    if frame then paintMarks() end   -- the dock mark's tooltip follows the host on both edges
    if not shown then
        hostHidden()
        return
    end
    if not running() then return end
    local up = RT.IsShown()
    if not (dockWanted() and ((openWanted() and not closedVisit) or up)) then
        if not up then NS.Debug("Tree", "stays closed: %s", closedWhy()) end
        return
    end
    local f = ensureFrame()
    placeSoon()
    if not up then
        quietly(function() NS.FadeShow(f) end)
        NS.Debug("Tree", "opened with Professions (docked)")
    end
    RT.Refresh()
end

--- Re-place the shown window (the side button moved, NS.TreeReopen): the docked edge read again.
function RT.Replace()
    if frame and frame:IsShown() then place() end
end

--- Re-place and repaint (a setting changed, a profile switch, the stand-up): a docked tree the host
--- wants (tree.open, not closed this visit) comes up with it; an open tree is never taken down here.
--- The side button follows (NS.TreeReopen.Update), window or none.
function RT.ApplySettings()
    local wanted = openWanted() and not closedVisit
    if running() and RT.Placement() == "docked" and wanted then ensureFrame() end
    if not frame then return NS.TreeReopen.Update() end
    place()
    local docked = running() and placed == "docked"
    if docked and wanted and not RT.IsShown() then
        quietly(function() NS.FadeShow(frame) end)
    end
    RT.Refresh()
    NS.TreeReopen.Update()
end

--- The stand-down: the window comes down with the addon (slash-commands-§7), writing nothing.
function RT.StandDown()
    if frame then quietly(function() NS.HideNow(frame) end) end
    NS.TreeReopen.Hide()
end

-- ── the follower ────────────────────────────────────────────────────────────────────────────

--- Build the follower on ProfessionsFrame. Once; true when built.
--- @return boolean
function RT.BuildFollower()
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
        if not RT.BuildFollower() then requested = false end
    end)
    if not queued then
        requested = false
        RT.BuildFollower()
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

-- RECIPE_SELECTED's subscriber: the tree follows the list, and a recipe picked there also takes the
-- tree back from a mat view (round 3 R4 review: the mats bar's click must not pin it against the list).
local function follow(_, recipeID)
    if not recipeID then return end
    if not (following or (root and root.mat)) then
        local item = root and root.itemID
        NS.DebugChanged("treePin", "Tree", "not following the list: pinned to %s %s", item and "item" or "recipe",
            item or RT.Current())
        return
    end
    NS.DebugForget("treePin")
    following = true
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
        if not ok then NS.Debug("Tree", "Alt+click failed: %s", err) end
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
