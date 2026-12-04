local addonName, NS = ...
-- modules/TreeRows.lua — NS.TreeRows, a tree view's node rows (v0.2.0's M3, out of modules/TreeView.lua):
-- building a pooled row, painting it from a node, and what its tooltip says.
--
-- A ROW is a plain frame holding two sibling buttons: a toggle (the chevron, only on a node with
-- children) and a select button (icon, name, one-line note, then one cell per fixed column, right
-- to left, under the chrome's column labels). The row itself takes no click, so no button sits
-- inside another. A third sibling, the hover mark (`row.mark`), names the other tree (`Mats tree` on the
-- Recipe tree, `Recipe tree` on the Mats tree) on the row under the pointer alone, and only when the
-- node has a target there (NS.TreeNav.Target) and the view is live (NS.TreeNav.Live: never on test
-- mode's sample). It is as wide as its text (at most C.TREE.MARK_W) and the name is cut before it, the
-- note hiding while it shows, so it covers no name. It is part of the row: entering it keeps the row's
-- wash and tooltip, a plain click on it opens the other tree, and a right-click, Shift-click or
-- Ctrl-click there does what it does on the rest of the row. A repaint follows the row's new node.
--
-- THE CLICKS on the select button (v0.2.0's M4, its spec 7): a plain click selects the node, Ctrl-click
-- opens it in the other tree, Shift-click links its item to chat (opening nothing), and a right-click
-- opens the row menu (NS.TreeNav.OpenMenu). The view's `nav` ("recipe" or "mats") says which tree the
-- row is in. On a view that is not live (test mode) only the plain click works.
--
-- THE WASHES come from the skin's list rows (S.ListRow on the row frame): the stripe on every other
-- row of the list, the hover while the pointer is on the row, the selection on the selected node.
-- The state is a table, re-sent on every paint and every enter and leave, so a skin switch repaints
-- the latest one.
--
-- THE TOOLTIP (LibKa0s-Tooltip-1.0's body placement, beside the window: standalone-windows *Tooltip
-- placement*). A recipe row (the Recipe tree's recipe root, a Mats tree recipe row) keeps the Ka0s line
-- tooltip: it names the node and gives its note, its source kind, its count and the click hint. A
-- reagent or mat row (TR.IsItemRow) is the game's item tooltip since v0.2.0's M7 (owner ruling 8,
-- NS.Tooltip.ShowItem), carrying TradeCraft's block and other addons' lines, with the row's extras
-- after it (TR.ItemExtras): `Need N · Have N` (the Mats tree's mat: what is held), the note and the
-- Source while the block is off, then the click hints.
-- The tooltip handle is file-local and nil-safe, as the mats bar's is (there is no NS.Tip). Its
-- `skin` is our registered skin OWNER NAME (the library resolves the facade from it), never NS.Skin.
-- A paint under a pointer that has not moved (a wheel scroll, a rebuild) re-shows it for the node
-- now under the pointer.
--
-- THE NAME is bounded: it never runs under the fixed cells. It takes its own width up to what the
-- tree pane leaves after the indent, the toggle, the icon and the cells (the view tells the pane's
-- width, `view.treeWidth`) and the hover mark while it shows, one line, cut with an ellipsis; the
-- note takes what is left, or hides.
--
-- THE RECIPE TREE'S COLUMNS (NS.TreeRows.RecipeColumns): Reagent (flex) / Source / Have. The Source
-- cell is the node's kind word in its `tc.badge*` token; the Have cell is v0.1.0's count text.
-- THE MATS TREE'S (NS.TreeRows.MatsColumns): Used in (flex) / Uses (a craft's count of the mat) /
-- Status (Known in `sem.good`, Not learned in `text.muted`; the root reads what the bags hold) / Can
-- (NS.Craft:Possible for a known recipe, else `-`). The Mats tree has no right pane, so its row
-- tooltip carries the same facts.

NS.TreeRows = NS.TreeRows or {}
local TR = NS.TreeRows
local L, C = NS.L, NS.Constants
local TREE, MATS = C.TREE, C.MATS_COLS
local Tip = LibStub and LibStub("LibKa0s-Tooltip-1.0", true)

local KIND = {
    crafted  = { word = L["Crafted"], token = "tc.badgeCrafted" },
    gathered = { word = L["Gathered"], token = "tc.badgeGathered" },
    vendor   = { word = L["Vendor"], token = "tc.badgeVendor" },
    unknown  = { word = L["Unknown"], token = "tc.badgeUnknown" },
}

local function tint(fs, token)
    local r, g, b, a = NS.SkinColor(token)
    if r then fs:SetTextColor(r, g, b, a) end
end

--- A node's count as the Have cell reads it.
--- @param node table
--- @return string
function TR.CountText(node)
    if node.usedIn then return L["Held: %d"]:format(node.have or 0) end
    if node.unknownNeed then return L["%d/?"]:format(node.have or 0) end
    if node.root and node.depth == -1 then return L["×%d"]:format(node.need or 1) end
    return L["%d/%d"]:format(node.have or 0, node.need or 0)
end

--- A node's source kind: its word and its badge token.
--- @param node table
--- @return string, string
function TR.KindText(node)
    local k = KIND[node.kind or "unknown"] or KIND.unknown
    return k.word, k.token
end

local function sourceCell(node) return TR.KindText(node) end

local function haveCell(node)
    return TR.CountText(node), (node.satisfied or node.root) and "tc.pipFull" or "tc.pipPartial"
end

--- The Recipe tree's columns, each fixed one with its cell(node) -> text, token.
--- @return table
function TR.RecipeColumns()
    return {
        { key = "name", title = L["Reagent"], justify = "LEFT" },
        { key = "source", title = L["Source"], width = TREE.COL_SOURCE, justify = "LEFT", cell = sourceCell },
        { key = "have", title = L["Have"], width = TREE.COL_HAVE, justify = "RIGHT", cell = haveCell },
    }
end

-- The Mats tree's cells: a recipe row's, the root's blank (its Status cell reads what is held).
local function usesCell(node)
    if node.usedIn then return "" end
    if node.unknownNeed then return L["?"] end
    return tostring(node.need or 0)
end

--- A Mats tree node's status: its word and its token.
--- @return string, string
function TR.StatusText(node)
    if node.usedIn then return L["Held: %d"]:format(node.have or 0), "text.muted" end
    if node.known then return L["Known"], "sem.good" end
    return L["Not learned"], "text.muted"
end

--- A Mats tree recipe row's craft count: NS.Craft:Possible for a known recipe (the sample's own
--- `can` in test mode), else `-`.
--- @return string
function TR.CanText(node)
    if node.usedIn then return "" end
    if not node.known then return L["-"] end
    return tostring(node.can or NS.Craft:Possible(node.recipeID) or 0)
end

local function statusCell(node) return TR.StatusText(node) end
local function canCell(node) return TR.CanText(node) end

--- The Mats tree's columns, each fixed one with its cell(node) -> text, token.
--- @return table
function TR.MatsColumns()
    return {
        { key = "name", title = L["Used in"], justify = "LEFT" },
        { key = "uses", title = L["Uses"], width = MATS.USES, justify = "RIGHT", cell = usesCell },
        { key = "status", title = L["Status"], width = MATS.STATUS, justify = "LEFT", cell = statusCell },
        { key = "can", title = L["Can"], width = MATS.CAN, justify = "RIGHT", cell = canCell },
    }
end

-- ── the washes and the tooltip ──────────────────────────────────────────────────────────────

local function wash(view, row)
    local node = row.node
    NS.Skin.ListRow(row.frame, {
        stripe = (row.index or 0) % 2 == 0,
        hover = row.hover == true,
        selected = node ~= nil and view.selected == node.key,
    })
end

-- The Mats tree's tooltip facts (it has no right pane): Uses, Status and Can, or the root's holding.
local function matsLines(node, lines)
    if node.usedIn then
        lines[#lines + 1] = { left = L["Have"], right = TR.CountText(node) }
        return
    end
    lines[#lines + 1] = { left = L["Uses"], right = usesCell(node) }
    local word, token = TR.StatusText(node)
    lines[#lines + 1] = { left = L["Status"], right = word, rightToken = token }
    lines[#lines + 1] = { left = L["Can"], right = TR.CanText(node) }
end

-- The click hints of `node`'s row, each made by `wrap` (a plain string, or a hint-token line).
local function hints(view, node, lines, wrap)
    local first
    if view and view.nav == "mats" then
        first = L["Click: select it"]
    else
        first = #(node.children or {}) > 0 and L["Click: show its sources · the arrow opens or closes it"]
            or L["Click: show its sources"]
    end
    lines[#lines + 1] = wrap(first)
    lines[#lines + 1] = wrap(L["Ctrl-click: the other tree · Shift-click: link · Right-click: menu"])
end

local function plain(text) return text end
local function hint(text) return { left = text, token = "gtip.muted" } end

--- What a recipe row's Ka0s tooltip shows for `node`: its title and its lines (the view's tree decides
--- which).
--- @return string, table
function TR.Tooltip(view, node)
    local lines = {}
    if node.note and node.note ~= "" then lines[#lines + 1] = node.note end
    if view and view.nav == "mats" then
        matsLines(node, lines)
    else
        local word, token = TR.KindText(node)
        lines[#lines + 1] = { left = L["Source"], right = word, rightToken = token }
        lines[#lines + 1] = { left = L["Have"], right = TR.CountText(node) }
    end
    hints(view, node, lines, plain)
    return node.name or "", lines
end

--- Whether `node`'s row shows the game's item tooltip (owner ruling 8): an item of either tree, never
--- the Recipe tree's recipe root nor a Mats tree recipe row.
--- @return boolean
function TR.IsItemRow(view, node)
    if type(node) ~= "table" or type(node.itemID) ~= "number" then return false end
    if view and view.nav == "mats" then return node.usedIn == true end
    return not (node.depth == -1 and node.recipeID ~= nil and not node.usedIn)
end

--- The lines a reagent or mat row adds after the game's item tooltip: `Need N · Have N` (the mat root:
--- `Held: N`), then, only while the TradeCraft block is not on it (`blockWrote` false), the row's note
--- and its Source, then the click hints last, in the hint token.
--- @return table lines
function TR.ItemExtras(view, node, blockWrote)
    local lines = {}
    if node.usedIn then
        lines[1] = L["Held: %d"]:format(node.have or 0)
    elseif node.unknownNeed then
        lines[1] = L["Need ? · Have %d"]:format(node.have or 0)
    else
        lines[1] = L["Need %d · Have %d"]:format(node.need or 0, node.have or 0)
    end
    if not blockWrote then
        if node.note and node.note ~= "" then lines[#lines + 1] = { left = node.note, token = "gtip.muted" } end
        local word, token = TR.KindText(node)
        lines[#lines + 1] = { left = L["Source"], right = word, rightToken = token }
    end
    hints(view, node, lines, hint)
    return lines
end

-- ── the hover mark and the clicks ───────────────────────────────────────────────────────────

local function overMark(row) return row.mark ~= nil and row.mark:IsMouseOver() == true end
local function overSelect(row) return row.select ~= nil and row.select:IsMouseOver() == true end

local function textWidth(fs)
    local fn = fs.GetUnboundedStringWidth or fs.GetStringWidth
    return tonumber(fn and fn(fs)) or 0
end

local function hideMark(view, row)
    if not row.mark:IsShown() and not row.markW then return end
    row.mark:Hide()
    row.markW = nil
    TR.FitName(view, row)
end

local function showMark(view, row)
    local target = row.node and NS.TreeNav.Live(view) and NS.TreeNav.Target(row.node, view.nav)
    if not target then return hideMark(view, row) end
    row.mark.text:SetText(target.tree == "mats" and L["Mats tree"] or L["Recipe tree"])
    local w = textWidth(row.mark.text)
    w = (w > 0) and math.min(TREE.MARK_W, w + TREE.GAP) or TREE.MARK_W
    row.mark:SetWidth(w)
    row.markW = w
    row.mark:Show()
    TR.FitName(view, row)
end

local function click(view, row, button)
    local node = row.node
    if not node then return end
    if button == "RightButton" then return NS.TreeNav.OpenMenu(view, row) end
    local _, shift, ctrl = NS.Compat.Modifiers()
    local live = NS.TreeNav.Live(view)
    if ctrl and live then return NS.TreeNav.OpenOther(node, view.nav) end
    if shift and live then return NS.TreeNav.Link(node) end
    view:Select(node.key)
end

-- The mark's own click: a plain left-click opens the other tree; anything else is the row's click.
local function markClick(view, row, button)
    local _, shift = NS.Compat.Modifiers()
    if button == "RightButton" or shift then return click(view, row, button) end
    if row.node and NS.TreeNav.Live(view) then NS.TreeNav.OpenOther(row.node, view.nav) end
end

local function enter(view, row, tip)
    row.hover = true
    if row.node then wash(view, row) end
    if tip and row.mark then showMark(view, row) end
    if not (tip and row.node) then return end
    local node, group = row.node, view.tipGroup or view.frame
    if TR.IsItemRow(view, node) then
        row.tipOn = true
        NS.Tooltip.ShowItem(row.select, node.itemID, function(wrote) return TR.ItemExtras(view, node, wrote) end, group)
        return
    end
    if not (Tip and type(Tip.ShowLines) == "function") then return end
    row.tipOn = true
    local title, lines = TR.Tooltip(view, node)
    Tip.ShowLines(row.select, title, lines, "body", { skin = addonName, group = group })
end

local function leave(view, row)
    row.hover, row.tipOn = false, false
    if row.mark and not overMark(row) then hideMark(view, row) end
    if row.node then wash(view, row) end
    NS.Tooltip.HideItem(row.select)   -- either tooltip: both are GameTooltip, owned by the row
end

local function buildMark(view, row)
    local m = CreateFrame("Button", nil, row.frame)
    m:SetHeight(TREE.ROW_H)
    m:SetWidth(TREE.MARK_W)
    m:SetFrameLevel((tonumber(row.frame:GetFrameLevel()) or 0) + C.LAYERS.LEVEL.CHROME)
    m.text = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    m.text:SetPoint("RIGHT", m, "RIGHT", 0, 0)
    m.text:SetJustifyH("RIGHT")
    NS.Skin.Text(m.text, "link")
    m:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    m:SetScript("OnClick", function(_, button) markClick(view, row, button) end)
    m:SetScript("OnEnter", function() enter(view, row, true) end)
    m:SetScript("OnLeave", function() if not overSelect(row) then leave(view, row) end end)
    m:Hide()
    row.mark = m
end

-- ── building and painting ───────────────────────────────────────────────────────────────────

local function buildCells(view, row)
    row.cells = {}
    local right = 0
    local columns = view.columns or {}
    for i = #columns, 1, -1 do
        local col = columns[i]
        if col.width and col.cell then
            local fs = row.select:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            fs:SetPoint("RIGHT", row.frame, "RIGHT", -right - TREE.GAP, 0)
            fs:SetWidth(col.width - TREE.GAP)
            fs:SetJustifyH(col.justify or "LEFT")
            row.cells[col.key] = fs
            right = right + col.width
        end
    end
    return right
end

local function buildSelect(view, row)
    local f = row.frame
    row.select = CreateFrame("Button", nil, f)
    row.select:SetHeight(TREE.ROW_H)
    row.select:SetPoint("LEFT", row.toggle, "RIGHT", 2, 0)
    row.select:SetPoint("RIGHT", f, "RIGHT", 0, 0)
    row.select:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.select:SetScript("OnClick", function(_, button) click(view, row, button) end)
    row.select:SetScript("OnEnter", function() enter(view, row, true) end)
    row.select:SetScript("OnLeave", function() if not overMark(row) then leave(view, row) end end)
    row.icon = row.select:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(TREE.ICON, TREE.ICON)
    row.icon:SetPoint("LEFT", row.select, "LEFT", 0, 0)
    local right = buildCells(view, row)
    row.fixedRight = right
    row.name = row.select:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.name:SetPoint("LEFT", row.icon, "RIGHT", TREE.GAP, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.note = row.select:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    row.note:SetPoint("LEFT", row.name, "RIGHT", TREE.GAP, 0)
    row.note:SetPoint("RIGHT", f, "RIGHT", -right - TREE.GAP, 0)
    row.note:SetJustifyH("LEFT")
    NS.Skin.Text(row.note, "muted")
    buildMark(view, row)
    row.mark:SetPoint("RIGHT", f, "RIGHT", -right - TREE.GAP, 0)
end

--- Build row `i` of `view`'s tree pane (pooled by index).
--- @return table row
function TR.Build(view, i)
    local row = {}
    local f = CreateFrame("Frame", nil, view.treePane)
    f:SetHeight(TREE.ROW_H)
    f:SetPoint("TOPLEFT", view.treePane, "TOPLEFT", 0, -(i - 1) * TREE.ROW_H)
    f:SetPoint("TOPRIGHT", view.treePane, "TOPRIGHT", 0, -(i - 1) * TREE.ROW_H)
    row.frame = f
    row.toggle = CreateFrame("Button", nil, f)
    row.toggle:SetSize(TREE.TOGGLE, TREE.TOGGLE)
    row.chevron = row.toggle:CreateTexture(nil, "ARTWORK")
    row.chevron:SetAllPoints(row.toggle)
    row.toggle:SetScript("OnClick", function() if row.node then view:Toggle(row.node.key) end end)
    row.toggle:SetScript("OnEnter", function() enter(view, row, false) end)
    row.toggle:SetScript("OnLeave", function() leave(view, row) end)
    buildSelect(view, row)
    return row
end

--- Bound `row`'s name to what the tree pane leaves it at its depth, less the hover mark while it
--- shows (see the header); a no-op until the view has told the pane's width. Answers the room the
--- name had.
--- @return number|nil
function TR.FitName(view, row)
    local paneW = tonumber(view.treeWidth)
    if not paneW then return end
    local avail = paneW - (row.depth or 0) * TREE.INDENT - TREE.TOGGLE - 2 - TREE.ICON - TREE.GAP - (row.fixedRight or 0) - TREE.GAP
    avail = math.max(0, avail - (row.markW or 0))
    local w = textWidth(row.name)
    if w <= 0 or w > avail then w = avail end
    row.name:SetWidth(w)
    row.note:SetShown(not row.markW and avail - w > 2 * TREE.GAP)
    return avail
end

--- Hide `row` (no node at its place in the list), closing its tooltip if it had one open.
function TR.Hide(view, row)
    if row.tipOn then leave(view, row) end
    row.hover, row.node = false, nil
    row.mark:Hide()
    row.markW = nil
    row.frame:Hide()
end

--- Paint `row` from `node`, the `i`th of the visible list (the stripe on every other one).
function TR.Paint(view, row, node, i)
    row.node, row.index = node, i
    local depth = (tonumber(node.depth) or -1) + 1
    row.depth = depth
    row.toggle:ClearAllPoints()
    row.toggle:SetPoint("LEFT", row.frame, "LEFT", depth * TREE.INDENT, 0)
    local open = view:IsExpanded(node.key)
    row.chevron:SetTexture(NS.Icon(open and "chevron-down" or "chevron-right"))
    row.toggle:SetShown(#(node.children or {}) > 0)
    row.icon:SetTexture(node.icon or NS.TreeModel.PLACEHOLDER_ICON)
    row.name:SetText(node.name or "")
    row.note:SetText(node.note or "")
    TR.FitName(view, row)
    for _, col in ipairs(view.columns or {}) do
        local fs = row.cells[col.key]
        if fs then
            local text, token = col.cell(node)
            fs:SetText(text or "")
            if token then tint(fs, token) end
        end
    end
    wash(view, row)
    row.frame:Show()
    if overMark(row) then showMark(view, row) else hideMark(view, row) end
    if row.tipOn then enter(view, row, true) end
end
