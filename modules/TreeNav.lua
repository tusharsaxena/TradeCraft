local addonName, NS = ...
-- modules/TreeNav.lua — NS.TreeNav, moving between the two trees (v0.2.0's M4, its spec 7): a node's
-- target in the other tree, the jump itself, a row's ↗ in the Recipe tree (TN.ShowUsedIn, round 3 R3), the Mats tree's history (‹ ›), the row menu and Show in
-- Professions. The rows (modules/TreeRows.lua) call it, and so does the Mats tree's swap mark (the
-- Recipe tree's left with round 3 R2; TN.Swap stays for the Mats tree until R4).
--
-- THE TARGET (TreeNav.Target(node, from)):
--   from "recipe"  any node with an item (a reagent, or the recipe root's made item) opens that item's
--                  "used in" in the Mats tree; a recipe root that makes no item (an enchant) has none.
--   from "mats"    a recipe row opens that recipe in the Recipe tree; the item root opens the item's
--                  crafting tree only when some recipe makes it (NS.RecipeFacts:MakersOf), else none.
-- With no target the Mats tree's swap mark and the menu's first row are disabled and nothing opens (Review Focus
-- 2). A jump pins the Recipe tree (it stops following the selection, as ShowItem does); a jump to the
-- Mats tree pushes its history.
--
-- THE MENU (TreeNav.MenuRows, opened by a right-click through LibKa0s-Widgets' ContextMenu at the
-- pointer): open in the other tree · Show in Professions · Link to chat · + Shopping list · Track.
-- Show in Professions is offered only for a known recipe, with C_TradeSkillUI.OpenRecipe present,
-- out of combat and while C.NAV.SHOW_IN_PROFESSIONS holds (the kill switch, plan D9); it is the one
-- documented selection call (NS.Compat.OpenRecipe) and nothing else. Shopping and tracking are
-- offered on a recipe row only (the Recipe tree's root, a Mats tree recipe row), disabled where the
-- tree's action bar would be (an unlearned recipe in the Mats tree). Without the library the
-- degraded ContextMenu answers nil and a right-click does nothing. The menu is the library's shared
-- popup, which outlives the window that opened it: TreeNav.CloseMenu(view) closes it when that window
-- hides (Escape, /tc hide, the binding, the host's hide) and at the stand-down, and every row's pick is
-- a no-op once the addon stands down.
--
-- TEST MODE (and any static view, a sample shown with View:ShowNode) acts on nothing: no menu, no
-- Ctrl-click, no go mark, no swap (TreeNav.Live). The sample is not the player's data.
--
-- THE HISTORY (TreeNav.NewHistory): the roots a window opened, newest last, capped (oldest dropped);
-- a new open drops the forward entries, and opening the root already current adds nothing.

NS.TreeNav = NS.TreeNav or {}
local TN = NS.TreeNav
local L, C = NS.L, NS.Constants
local Compat = NS.Compat

local function running() return not NS.IsStoodDown() end

--- Whether `view` acts on the player's data: running, not in test mode and not showing a static
--- sample. The row's moves, the menu and the swap ask it first.
--- @param view table|nil
--- @return boolean
function TN.Live(view)
    return type(view) == "table" and not view.static and not NS.IsTestMode() and running()
end

-- ── the target and the jump ─────────────────────────────────────────────────────────────────

--- `node`'s target in the other tree, or nil (see the header).
--- @param node table|nil
--- @param from string "recipe" | "mats"
--- @return table|nil { tree = "mats"|"recipe", root = table }
function TN.Target(node, from)
    if type(node) ~= "table" then return nil end
    if from == "recipe" then
        if not node.itemID then return nil end
        return { tree = "mats", root = { itemID = node.itemID, usedIn = true } }
    end
    if from ~= "mats" then return nil end
    if node.usedIn then
        local makers = node.itemID and NS.RecipeFacts:MakersOf(node.itemID) or {}
        if #makers == 0 then return nil end
        return { tree = "recipe", root = { itemID = node.itemID } }
    end
    if node.recipeID then return { tree = "recipe", root = { recipeID = node.recipeID } } end
    return nil
end

--- Open `target` (TreeNav.Target's answer): the Mats tree on its item (history pushed), or the
--- Recipe tree on its recipe or item, pinned. False with no target.
--- @param target table|nil
--- @return boolean
function TN.Open(target)
    local root = type(target) == "table" and target.root
    if type(root) ~= "table" then return false end
    if target.tree == "mats" then return NS.MatsTree.ShowItem(root.itemID) end
    if root.recipeID then return NS.RecipeTree.PinRecipe(root.recipeID) end
    return NS.RecipeTree.ShowItem(root.itemID)
end

--- Open `node` in the other tree (Ctrl-click, the row's go mark).
--- @return boolean
function TN.OpenOther(node, from)
    return TN.Open(TN.Target(node, from))
end

--- A row's ↗ (round 3 R3, spec decision 4): where `node`'s item is used. A reagent (or the mat view's
--- root) is selected and its card opens on Used in (the already-selected one switches to it); the
--- recipe root, whose card has no tabs, opens the mat view of its made item (NS.RecipeTree.ShowUsedIn).
--- The ↗ asks for the card, so a Recipe tree folded to its tree pane unfolds first (RT.Fold, the fold
--- mark's own seam; a plain row selection still never unfolds). False with no item or a view that is
--- not live.
--- @param view table
--- @param node table|nil
--- @return boolean
function TN.ShowUsedIn(view, node)
    if not (TN.Live(view) and type(node) == "table" and node.itemID) then return false end
    if node.depth == -1 and node.recipeID and not node.mat then return NS.RecipeTree.ShowUsedIn(node.itemID) end
    local RT = NS.RecipeTree
    if view == RT.View() and not view:DetailShown() then RT.Fold(false) end
    view:Select(node.key)
    NS.TreeCard.SetTab(view, "usedIn")
    return true
end

--- The title bar's swap mark: the view's selected node (its root when none) in the other tree.
--- @param view table|nil
--- @param from string
--- @return boolean
function TN.Swap(view, from)
    if not TN.Live(view) or type(view.SelectedNode) ~= "function" then return false end
    return TN.OpenOther(view:SelectedNode(), from)
end

-- ── linking, Show in Professions, shopping and tracking ─────────────────────────────────────

--- `itemID`'s link into the open chat box (Shift-click). Says why when it cannot: the item is not
--- cached yet (its data is asked for), or no chat box is open.
--- @param itemID number
--- @return boolean
function TN.LinkItem(itemID)
    if type(itemID) ~= "number" then return false end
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
        NS.Print(L["Show in Professions waits until combat ends."])
        return false
    end
    return Compat.OpenRecipe(recipeID)
end

--- Whether `node` is a recipe row of its tree: the Recipe tree's root (a recipe, or an item with a
--- maker), or a Mats tree recipe row.
--- @return boolean
function TN.IsRecipeRow(node, from)
    if type(node) ~= "table" or not node.recipeID then return false end
    if from == "recipe" then return node.depth == -1 or node.root == true end
    return from == "mats" and not node.usedIn
end

--- The recipe `node`'s Track and + Shopping list act on, or nil, as that tree's action bar does: a
--- Recipe tree recipe root always; an item root's maker, or a Mats tree recipe row, only while learned.
--- @return number|nil
function TN.Action(node, from)
    if not TN.IsRecipeRow(node, from) then return nil end
    if from == "recipe" and node.depth == -1 then return node.recipeID end
    if not NS.Known:IsKnown(node.recipeID) then return nil end
    return node.recipeID
end

local function send(msg, id)
    if id and running() then NS.bus:SendMessage(msg, id, 1) end
end

-- ── the menu ────────────────────────────────────────────────────────────────────────────────

local function otherRow(node, from)
    local target = TN.Target(node, from)
    return {
        value = "other", label = from == "recipe" and L["Open in the Mats tree"] or L["Open in the Recipe tree"],
        disabled = target == nil, tooltip = target == nil and L["Nothing to open in the other tree"] or nil,
        onClick = function() if running() then TN.Open(target) end end,
    }
end

--- The row menu's rows for `node` (LibKa0s-Widgets' ContextMenu rows, each with a `value` key), in
--- order: other · professions · link · shop · track (see the header for when each is offered).
--- @param node table
--- @param from string
--- @return table
function TN.MenuRows(node, from)
    local rows = { otherRow(node, from) }
    if TN.CanShowInProfessions(node) then
        rows[#rows + 1] = { value = "professions", label = L["Show in Professions"],
                            onClick = function() TN.ShowInProfessions(node.recipeID) end }
    end
    rows[#rows + 1] = { value = "link", label = L["Link to chat"], disabled = node.itemID == nil,
                        onClick = function() TN.Link(node) end }
    if TN.IsRecipeRow(node, from) then
        local id = TN.Action(node, from)
        rows[#rows + 1] = { value = "shop", label = L["+ Shopping list"], disabled = id == nil,
                            onClick = function() send(NS.MSG.SHOP_ADD, id) end }
        rows[#rows + 1] = { value = "track", label = L["Track"], disabled = id == nil,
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
    local menu = NS.Widgets.ContextMenu(row.frame, TN.MenuRows(row.node, view.nav),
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

-- ── the history ─────────────────────────────────────────────────────────────────────────────

local History = {}
History.__index = History

local function same(a, b)
    return type(a) == "table" and type(b) == "table" and a.itemID == b.itemID and a.recipeID == b.recipeID
end

--- Push `root`: the forward entries go, the oldest past the cap goes; the current root again adds
--- nothing.
function History:Push(root)
    if same(root, self.list[self.pos]) then return end
    for i = #self.list, self.pos + 1, -1 do self.list[i] = nil end
    self.list[#self.list + 1] = root
    while #self.list > self.max do table.remove(self.list, 1) end
    self.pos = #self.list
end

function History:Current() return self.list[self.pos] end
function History:CanBack() return self.pos > 1 end
function History:CanForward() return self.pos < #self.list end
function History:Size() return #self.list end

--- Step back: the root now current, or nil at the start (nothing moves).
function History:Back()
    if not self:CanBack() then return nil end
    self.pos = self.pos - 1
    return self.list[self.pos]
end

--- Step forward: the root now current, or nil at the end (nothing moves).
function History:Forward()
    if not self:CanForward() then return nil end
    self.pos = self.pos + 1
    return self.list[self.pos]
end

--- A new, empty history keeping at most `max` roots (C.NAV.HISTORY_MAX by default).
--- @param max number|nil
--- @return table
function TN.NewHistory(max)
    return setmetatable({ list = {}, pos = 0, max = tonumber(max) or C.NAV.HISTORY_MAX }, History)
end
