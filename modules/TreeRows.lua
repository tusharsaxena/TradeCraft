local addonName, NS = ...
-- modules/TreeRows.lua — NS.TreeRows, a tree view's node rows (v0.2.0's M3, out of modules/TreeView.lua):
-- building a pooled row, painting it from a node, and what its tooltip says.
--
-- A ROW is a plain frame holding two sibling buttons: a toggle (the chevron, only on a node with
-- children) and a select button (icon, name, one-line note, then one cell per fixed column, right
-- to left, under the chrome's column labels). The row itself takes no click, so no button sits
-- inside another.
--
-- THE WASHES come from the skin's list rows (S.ListRow on the row frame): the stripe on every other
-- row of the list, the hover while the pointer is on the row, the selection on the selected node.
-- The state is a table, re-sent on every paint and every enter and leave, so a skin switch repaints
-- the latest one.
--
-- THE TOOLTIP (LibKa0s-Tooltip-1.0's body placement, beside the window: standalone-windows *Tooltip
-- placement*) names the node and gives its note, its source kind, its count and the click hint.
-- The tooltip handle is file-local and nil-safe, as the mats bar's is (there is no NS.Tip). Its
-- `skin` is our registered skin OWNER NAME (the library resolves the facade from it), never NS.Skin.
-- A paint under a pointer that has not moved (a wheel scroll, a rebuild) re-shows it for the node
-- now under the pointer.
--
-- THE NAME is bounded: it never runs under the fixed cells. It takes its own width up to what the
-- tree pane leaves after the indent, the toggle, the icon and the cells (the view tells the pane's
-- width, `view.treeWidth`), one line, cut with an ellipsis; the note takes what is left, or hides.
--
-- THE RECIPE TREE'S COLUMNS (NS.TreeRows.RecipeColumns): Reagent (flex) / Source / Have. The Source
-- cell is the node's kind word in its `tc.badge*` token; the Have cell is v0.1.0's count text.

NS.TreeRows = NS.TreeRows or {}
local TR = NS.TreeRows
local L, C = NS.L, NS.Constants
local TREE = C.TREE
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

-- ── the washes and the tooltip ──────────────────────────────────────────────────────────────

local function wash(view, row)
    local node = row.node
    NS.Skin.ListRow(row.frame, {
        stripe = (row.index or 0) % 2 == 0,
        hover = row.hover == true,
        selected = node ~= nil and view.selected == node.key,
    })
end

--- What a row's tooltip shows for `node`: its title and its lines.
--- @return string, table
function TR.Tooltip(_, node)
    local lines = {}
    if node.note and node.note ~= "" then lines[#lines + 1] = node.note end
    local word, token = TR.KindText(node)
    lines[#lines + 1] = { left = L["Source"], right = word, rightToken = token }
    lines[#lines + 1] = { left = L["Have"], right = TR.CountText(node) }
    lines[#lines + 1] = #(node.children or {}) > 0 and L["Click: show its sources · the arrow opens or closes it"]
        or L["Click: show its sources"]
    return node.name or "", lines
end

local function enter(view, row, tip)
    row.hover = true
    if row.node then wash(view, row) end
    if not (tip and row.node and Tip and type(Tip.ShowLines) == "function") then return end
    row.tipOn = true
    local title, lines = TR.Tooltip(view, row.node)
    Tip.ShowLines(row.select, title, lines, "body", { skin = addonName, group = view.tipGroup or view.frame })
end

local function leave(view, row)
    row.hover, row.tipOn = false, false
    if row.node then wash(view, row) end
    if Tip and type(Tip.HideFor) == "function" then Tip.HideFor(nil, row.select) end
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
    row.select:SetScript("OnClick", function() if row.node then view:Select(row.node.key) end end)
    row.select:SetScript("OnEnter", function() enter(view, row, true) end)
    row.select:SetScript("OnLeave", function() leave(view, row) end)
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

local function textWidth(fs)
    local fn = fs.GetUnboundedStringWidth or fs.GetStringWidth
    return tonumber(fn and fn(fs)) or 0
end

--- Bound `row`'s name to what the tree pane leaves it at its depth (see the header); a no-op until
--- the view has told the pane's width. Answers the room the name had.
--- @return number|nil
function TR.FitName(view, row)
    local paneW = tonumber(view.treeWidth)
    if not paneW then return end
    local avail = paneW - (row.depth or 0) * TREE.INDENT - TREE.TOGGLE - 2 - TREE.ICON - TREE.GAP - (row.fixedRight or 0) - TREE.GAP
    avail = math.max(0, avail)
    local w = textWidth(row.name)
    if w <= 0 or w > avail then w = avail end
    row.name:SetWidth(w)
    row.note:SetShown(avail - w > 2 * TREE.GAP)
    return avail
end

--- Hide `row` (no node at its place in the list), closing its tooltip if it had one open.
function TR.Hide(view, row)
    if row.tipOn then leave(view, row) end
    row.hover, row.node = false, nil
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
    if row.tipOn then enter(view, row, true) end
end
