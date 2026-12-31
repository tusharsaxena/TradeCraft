local addonName, NS = ...
-- modules/TreeNav.lua — NS.TreeNav, a Recipe tree row's moves (v0.2.0's M4, its spec 7; round 3 R4
-- retired the used-in window): where a row's item is used (Ctrl-click and the menu's first row; round 4 took the row's ↗ away:
-- TN.ShowUsedIn), the row menu, linking and Show in Professions. The rows (modules/TreeRows.lua) call it.
--
-- WHERE IT'S USED (TreeNav.UsedInTarget(node), TreeNav.ShowUsedIn(view, node)): any node with an item
-- (a reagent, the recipe root's made item, the mat view's root) has its item as the target; a recipe
-- root that makes no item (an enchant) has none, and its menu row is disabled with "This row has no
-- item". A reagent is selected with its card on Used in; the recipe root opens the mat view of its made
-- item (NS.RecipeTree.ShowUsedIn, pinned). There is no back and forward: the Recipe tree has no history
-- marks (round 3 R4, pending the owner).
--
-- THE MENU (TreeNav.MenuRows, opened by a right-click through LibKa0s-Widgets' ContextMenu at the
-- pointer): Show where it's used · Show in Professions · Link to chat · Add to shopping list · Add to tracker.
-- Show in Professions is offered only for a known recipe, with C_TradeSkillUI.OpenRecipe present,
-- out of combat and while C.NAV.SHOW_IN_PROFESSIONS holds (the kill switch, plan D9); it is the one
-- documented selection call (NS.Compat.OpenRecipe) and nothing else. Shopping and tracking are
-- offered on a recipe row only (the recipe root, or an item root with a maker), disabled where the
-- action bar would be (an item root's unlearned maker). Without the library the degraded ContextMenu
-- answers nil and a right-click does nothing. The menu is the library's shared popup, which outlives
-- the window that opened it: TreeNav.CloseMenu(view) closes it when that window hides (Escape, /tc
-- hide, the binding, the host's hide) and at the stand-down, and every row's pick is a no-op once the
-- addon stands down.
--
-- TEST MODE (and any static view, a sample shown with View:ShowNode) acts on nothing: no menu, no
-- Ctrl-click (TreeNav.Live). The sample is not the player's data.

NS.TreeNav = NS.TreeNav or {}
local TN = NS.TreeNav
local L, C = NS.L, NS.Constants
local Compat = NS.Compat

local function running() return not NS.IsStoodDown() end

--- Whether `view` acts on the player's data: running, not in test mode and not showing a static
--- sample. The row's moves and the menu ask it first.
--- @param view table|nil
--- @return boolean
function TN.Live(view)
    return type(view) == "table" and not view.static and not NS.IsTestMode() and running()
end

-- ── where it's used ────────────────────────────────────────────────────────────────────────

--- What `node`'s "where it's used" shows: its item, or nil (no node, or an enchant root that makes no
--- item).
--- @param node table|nil
--- @return number|nil
function TN.UsedInTarget(node)
    if type(node) ~= "table" or type(node.itemID) ~= "number" then return nil end
    return node.itemID
end

--- Ctrl-click and the menu's first row (round 3 R3, spec decision 4; the row's ↗ until round 4): where `node`'s item is used. A reagent (or the mat view's
--- root) is selected and its card opens on Used in (the already-selected one switches to it); the
--- recipe root, whose card has no tabs, opens the mat view of its made item (NS.RecipeTree.ShowUsedIn).
--- It asks for the card, so a Recipe tree folded to its tree pane unfolds first (RT.Fold, the fold
--- mark's own seam; a plain row selection still never unfolds). False with no item or a view that is
--- not live.
--- @param view table
--- @param node table|nil
--- @return boolean
function TN.ShowUsedIn(view, node)
    if not (TN.Live(view) and TN.UsedInTarget(node)) then return false end
    if node.depth == -1 and node.recipeID and not node.mat then return NS.RecipeTree.ShowUsedIn(node.itemID) end
    local RT = NS.RecipeTree
    if view == RT.View() and not view:DetailShown() then RT.Fold(false) end
    view:Select(node.key)
    NS.TreeCard.SetTab(view, "usedIn")
    return true
end

-- ── linking, Show in Professions, shopping and tracking ─────────────────────────────────────

--- A Shift left-click alone (no Alt, no Ctrl): the click a tracker mat row and a shopping row answer
--- with LinkItem (owner feedback 2026-12-18).
--- @param button string
--- @return boolean
function TN.IsShiftLeft(button)
    if button ~= "LeftButton" then return false end
    local alt, shift, ctrl = Compat.Modifiers()
    return shift and not alt and not ctrl
end

local function loading(itemID)
    NS.Debug("Nav", "item %s not linked: still loading", itemID)
    Compat.RequestItem(itemID)
    NS.Print(L["Item %d is still loading. Shift-click it again in a moment."]:format(itemID))
    return false
end

--- Shift-click on `itemID`. With the auction house open, its name goes into the AH's search box and
--- the search runs (owner feedback 2026-12-18); else its link into the open chat box. Says why when
--- it cannot: the item is not cached yet (its data is asked for), or no chat box is open. With the AH
--- open but none of its search boxes visible (another addon's tab on top), the link goes the chat
--- way, which such an addon hooks, and no line is printed.
--- @param itemID number
--- @return boolean
function TN.LinkItem(itemID)
    if type(itemID) ~= "number" then return false end
    local ah = Compat.AuctionHouseOpen()
    if ah then
        local name = Compat.ItemName(itemID)
        if not name then return loading(itemID) end
        if Compat.AuctionSearch(name) then return true end
    end
    local link = Compat.ItemLink(itemID)
    if not link then return loading(itemID) end
    if Compat.InsertLink(link) then return true end
    NS.Debug("Nav", "item %s not linked: %s", itemID, ah and "nothing took its link" or "no chat box is open")
    if not ah then NS.Print(L["Open the chat box to link %s."]:format(link)) end
    return false
end

--- Link a node's item to chat (Shift-click, the menu).
--- @return boolean
function TN.Link(node)
    if not running() then return false end
    return type(node) == "table" and TN.LinkItem(node.itemID) or false
end

--- Whether the menu offers Show in Professions for `node` (see the header).
--- @return boolean
function TN.CanShowInProfessions(node)
    if not (C.NAV.SHOW_IN_PROFESSIONS and type(node) == "table" and node.recipeID) then return false end
    if not NS.Known:IsKnown(node.recipeID) or Compat.TradeSkillForeign() then return false end
    return Compat.CanOpenRecipe() and not Compat.InCombatLockdown()
end

--- Select `recipeID` in the Professions window (C_TradeSkillUI.OpenRecipe only). Refused in combat
--- with one line, with the kill switch off and while stood down.
--- @param recipeID number
--- @return boolean
function TN.ShowInProfessions(recipeID)
    if not (C.NAV.SHOW_IN_PROFESSIONS and running()) then return false end
    if Compat.InCombatLockdown() then
        NS.Debug("Nav", "Show in Professions refused: in combat (recipe %s)", recipeID)
        NS.Print(L["Show in Professions waits until combat ends."])
        return false
    end
    local opened = Compat.OpenRecipe(recipeID)
    NS.Debug("Nav", opened and "Show in Professions opened recipe %s" or "Show in Professions failed (recipe %s)", recipeID)
    return opened
end

--- Whether `node` is a recipe row: the Recipe tree's root (a recipe, or an item with a maker).
--- @return boolean
function TN.IsRecipeRow(node)
    if type(node) ~= "table" or not node.recipeID then return false end
    return node.depth == -1 or node.root == true
end

--- The recipe `node`'s Add to tracker and Add to shopping list act on, or nil, as the action bar does: a recipe root
--- always; an item root's maker only while learned.
--- @return number|nil
function TN.Action(node)
    if not TN.IsRecipeRow(node) then return nil end
    if node.depth == -1 then return node.recipeID end
    if not NS.Known:IsKnown(node.recipeID) then return nil end
    return node.recipeID
end

local function send(msg, id)
    if id and running() then NS.bus:SendMessage(msg, id, 1) end
end

-- ── the menu ────────────────────────────────────────────────────────────────────────────────

-- The menu's first row: where the row's item is used, on the view whose row opened the menu.
local function usedInRow(view, node)
    local none = TN.UsedInTarget(node) == nil
    return {
        value = "usedIn", label = L["Show where it's used"],
        disabled = none, tooltip = none and L["This row has no item"] or nil,
        onClick = function() if running() and view then TN.ShowUsedIn(view, node) end end,
    }
end

--- The row menu's rows for `node` (LibKa0s-Widgets' ContextMenu rows, each with a `value` key), in
--- order: usedIn · professions · link · shop · track (see the header for when each is offered).
--- `view` is the view the row is in (the first row acts on it).
--- @param node table
--- @param view table|nil
--- @return table
function TN.MenuRows(node, view)
    local rows = { usedInRow(view, node) }
    if TN.CanShowInProfessions(node) then
        rows[#rows + 1] = { value = "professions", label = L["Show in Professions"],
                            onClick = function() TN.ShowInProfessions(node.recipeID) end }
    end
    rows[#rows + 1] = { value = "link", label = L["Link to chat"], disabled = node.itemID == nil,
                        onClick = function() TN.Link(node) end }
    if TN.IsRecipeRow(node) then
        local id = TN.Action(node)
        rows[#rows + 1] = { value = "shop", label = L["Add to shopping list"], disabled = id == nil,
                            onClick = function() send(NS.MSG.SHOP_ADD, id) end }
        rows[#rows + 1] = { value = "track", label = L["Add to tracker"], disabled = id == nil,
                            onClick = function() send(NS.MSG.TRACK_ADD, id) end }
    end
    return rows
end

local menuFrom   -- the view whose row opened the shared menu last, until it is closed

--- A row's right-click: the menu at the pointer, on the row's frame. False when no menu opened (no
--- node, a view that is not live, or the degraded ContextMenu's nil).
--- @param view table
--- @param row table
--- @return boolean
function TN.OpenMenu(view, row)
    if not (row and row.node and TN.Live(view)) then return false end
    local menu = NS.Widgets.ContextMenu(row.frame, TN.MenuRows(row.node, view),
        { owner = addonName, cursor = true })
    menuFrom = menu ~= nil and view or nil
    return menu ~= nil
end

--- Close the shared menu if a row of `view` opened it (any of ours with no view): a window's hide and
--- the stand-down, the routes no outside press closes (LibKa0s-Widgets' CloseMenu). True when closed.
--- @param view table|nil
--- @return boolean
function TN.CloseMenu(view)
    if not menuFrom or (view ~= nil and view ~= menuFrom) then return false end
    menuFrom = nil
    if type(NS.Widgets.CloseMenu) == "function" then NS.Widgets.CloseMenu() end
    return true
end
