local addonName, NS = ...
-- modules/TreeRows.lua — NS.TreeRows, the Recipe tree view's node rows (v0.2.0's M3, out of
-- modules/TreeView.lua): building a pooled row, painting it from a node, and what its tooltip says.
--
-- A ROW is a plain frame holding two sibling buttons: a toggle (the chevron, only on a node with
-- children) and a select button (icon, name, then one cell per fixed column, right to left, under the
-- chrome's column labels). The row itself takes no click, so no button sits inside another. No row
-- carries sub-text under or beside its name (the window redo's decision 3): the Source column says
-- what v0.2.0's gray note said, and the detail is in the tooltip. Round 4 (the owner's feedback)
-- took the row's ↗ mark and its go column away: Ctrl-click and the row menu's first row show where
-- the item is used, and a reagent card's Used in tab lists it.
--
-- HEADER BANDS (the window redo's decision 2, Character Ledger's buildHeader): the root row (the mat
-- view's mat too), and every crafted reagent with children (TR.IsBand), draws as a band: a fill in
-- `tc.headerBg` (which follows `list.header.bg`; no hairline, no stripe, no hover wash), inset by the
-- band's depth so a nested band indents; the chevron at its left; the name in the `heading` text token
-- on its own GameFontNormal string (`row.bandName`, a size up from a plain row's, as Character Ledger's
-- header reads); the Have cell (the root's craft count `×N`, a reagent's have/need) at its right. The Source cell is hidden on a band and the name runs up to the count. The band's fill is
-- a NS.SkinPaint target, so a skin switch repaints it with no rebuild. A band can be selected (its card
-- shows), so a selected band takes the selection's wash and edge (below), and no stripe or hover.
--
-- THE CLICKS on the select button (v0.2.0's M4, its spec 7): a plain click selects the node (on a
-- nested band it also folds or unfolds it: the view's expand state, View:Toggle), Ctrl-click shows
-- where its item is used (NS.TreeNav.ShowUsedIn; round 3 R4), Shift-click links its
-- item to chat (opening nothing), and a right-click opens the row menu (NS.TreeNav.OpenMenu). Only a
-- plain click folds. The ROOT band's plain click only selects it (its recipe card shows, the tree stays
-- open): it is the way back to the recipe card, and folding the root would empty the tree; its chevron
-- folds it (R1 review ruling), and so does a double-click on it (round 4, the owner). The client sends
-- a double-click's second click as OnDoubleClick in place of OnClick, so on a nested band, whose
-- first click already folded it, a double-click does nothing more. On a view that is not live (test mode) only the plain
-- click works.
--
-- THE WASHES. The stripe on every other plain row is the skin's (S.ListRow on the row frame, its
-- state re-sent on every paint, enter and leave, so a skin switch repaints the latest one). Round 4
-- (the owner: "make it more obvious which one is selected and which one is hovered") draws the hover
-- and the selection itself, so the two never read alike: the hover is a light wash in `tc.rowHover`
-- (`row.hoverFill`, the skin's `list.hover` elsewhere) on a plain row; the selection is a stronger
-- wash in `tc.rowSel` (`row.selFill`, gold under Ka0s Default, `list.sel` elsewhere) with a
-- C.TREE.SEL_EDGE px accent at its left edge in `tc.rowSelEdge` (`row.selEdge`, gold, the selected
-- tab's line, `tab.onLine`, elsewhere) on a plain row. A selected row under the pointer shows both. A
-- band takes the selection's wash alone, inset with its depth: no edge (the owner, round 4: "the
-- yellow bar on the left of the section header looks weird"), and no stripe or hover (Character
-- Ledger's headers take neither). TR.WashState reads which a row shows.
--
-- THE TOOLTIP (LibKa0s-Tooltip-1.0's body placement, beside the window: standalone-windows *Tooltip
-- placement*). The recipe root keeps the Ka0s line tooltip: it names the node and gives its note, its
-- source kind, its count and the click hint. A reagent or mat row (TR.IsItemRow) is the game's item
-- tooltip since v0.2.0's M7 (owner ruling 8, NS.Tooltip.ShowItem), with other addons' lines but never
-- TradeCraft's block (the window redo's spec 6), then the row's extras (TR.ItemExtras): one need line,
-- `Need N · Have N` (the mat view's root: `Held: N`), then one hint line (none in a view that is not
-- live). The note ("not learned", a cycle, the depth cap) is on the card, the Source in its column.
-- The tooltip handle is file-local and nil-safe, as the mats bar's is (there is no NS.Tip). Its
-- `skin` is our registered skin OWNER NAME (the library resolves the facade from it), never NS.Skin.
-- A paint under a pointer that has not moved (a wheel scroll, a rebuild) re-shows it for the node
-- now under the pointer.
--
-- THE NAME is bounded: it never runs under the fixed cells. It takes its own width up
-- to what the tree pane leaves after the indent, the toggle, the icon and the cells (the view tells the
-- pane's width, `view.treeWidth`; a band's cell is the count alone), one line, cut
-- with an ellipsis. `row.name` is the string in use: `row.plainName` (GameFontHighlightSmall, `body`)
-- on a plain row, `row.bandName` (GameFontNormal, `heading`) on a band; the other is hidden.
--
-- THE SELECT BUTTON spans the row to its right edge, so a pointer that enters the row from the card
-- pane's side gets the hover and the tooltip at once.
--
-- THE COLUMNS (NS.TreeRows.RecipeColumns): Reagent (flex) / Source / Have.
-- The Source cell is the node's kind word in its `tc.badge*` token; the Have cell is v0.1.0's count
-- text.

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
    if node.usedIn or node.mat then return L["Held: %d"]:format(node.have or 0) end
    if node.unknownNeed then return L["%d/?"]:format(node.have or 0) end
    if node.root and node.depth == -1 then return "" end   -- round 5b: no count since the stepper went
    local count = L["%d/%d"]:format(node.have or 0, node.need or 0)
    local bank, alts = node.bank or 0, node.alts or 0
    if (node.have or 0) >= (node.need or 0) or bank + alts <= 0 then return count end
    -- The chip (TradeCraft #1, #3, option A): where the rest is, how many, in tc.elsewhere.
    local mark = (bank > 0 and NS.Holdings.Mark("bank") or "") .. (alts > 0 and NS.Holdings.Mark("alts") or "")
    local r, g, b = NS.SkinColor("tc.elsewhere")
    local chip = L["%s %s"]:format(mark, bank + alts)
    if r then chip = ("|cff%02x%02x%02x%s|r"):format(r * 255, g * 255, b * 255, chip) end
    return L["%s %s"]:format(chip, count)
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
        { key = "have", title = L["Have"], justify = "RIGHT", cell = haveCell,
          -- the chip's room while NS.Holdings counts (read when a view is built)
          width = NS.Holdings:Active() and TREE.COL_HAVE_WIDE or TREE.COL_HAVE },
    }
end

-- ── the washes and the tooltip ──────────────────────────────────────────────────────────────

local function isSelected(view, row)
    return row.node ~= nil and view.selected == row.node.key   -- a band too: its card is up
end

local function wash(view, row)
    local plainRow = row.isBand ~= true
    NS.Skin.ListRow(row.frame, { stripe = plainRow and (row.index or 0) % 2 == 0 })
    local sel = isSelected(view, row)
    row.selFill:SetShown(sel)
    row.selEdge:SetShown(sel and plainRow)   -- a band takes the wash alone (the owner: no bar on a header)
    row.hoverFill:SetShown(plainRow and row.hover == true and row.node ~= nil)
end

--- What `row` shows of the hover and the selection: { selected = bool, hover = bool } (the suites read
--- it).
--- @return table
function TR.WashState(row)
    return { selected = row.selFill:IsShown() == true, hover = row.hoverFill:IsShown() == true }
end

--- Whether `node` draws as a header band (the window redo's decision 2): the root, and a crafted
--- reagent with children. `view` is kept for the callers' shape.
--- @return boolean
function TR.IsBand(_, node)
    if type(node) ~= "table" then return false end
    if node.depth == -1 then return true end
    return node.kind == "crafted" and #(node.children or {}) > 0
end

-- The click hints of `node`'s row, each made by `wrap` (a plain string, or a hint-token line).
local function hints(view, node, lines, wrap)
    local first
    if node.depth == -1 then
        first = L["Click: show its card · Double-click or the arrow: fold or unfold it"]
    elseif TR.IsBand(view, node) then
        first = L["Click: fold or unfold it, and show its card"]
    else
        first = #(node.children or {}) > 0 and L["Click: show its sources · the arrow opens or closes it"]
            or L["Click: show its sources"]
    end
    lines[#lines + 1] = wrap(first)
    -- Ctrl-click and Shift-click act on the row's item: a row with none (an enchant root) hints its menu only
    lines[#lines + 1] = wrap(NS.TreeNav.UsedInTarget(node)
        and L["Ctrl-click: where it's used · Shift-click: link · Right-click: menu"] or L["Right-click: menu"])
end

local function plain(text) return text end

--- What a recipe row's Ka0s tooltip shows for `node`: its title and its lines.
--- @return string, table
function TR.Tooltip(view, node)
    local lines = {}
    if node.note and node.note ~= "" then lines[#lines + 1] = node.note end
    local word, token = TR.KindText(node)
    lines[#lines + 1] = { left = L["Source"], right = word, rightToken = token }
    lines[#lines + 1] = { left = L["Have"], right = TR.CountText(node) }
    hints(view, node, lines, plain)
    return node.name or "", lines
end

--- Whether `node`'s row shows the game's item tooltip (owner ruling 8): any item row, never the
--- recipe root. `view` is kept for the callers' shape.
--- @return boolean
function TR.IsItemRow(_, node)
    if type(node) ~= "table" or type(node.itemID) ~= "number" then return false end
    return not (node.depth == -1 and node.recipeID ~= nil and not node.usedIn)
end

--- The two lines a reagent or mat row adds after the game's item tooltip (the window redo's spec 6):
--- the need, `Need N · Have N` (the mat root: `Held: N`), in the title token, then one hint line kept
--- to one line (wrap = false). A view that is not live (test mode, a static view) gets no hint line:
--- its Ctrl, Shift and Right-click do nothing. The row's note is on its card, its Source in its column.
--- @return table lines
function TR.ItemExtras(view, node)
    local need
    if node.usedIn or node.mat then
        need = L["Held: %d"]:format(node.have or 0)
    elseif node.unknownNeed then
        need = L["Need ? · Have %d"]:format(node.have or 0)
    else
        need = L["Need %d · Have %d"]:format(node.need or 0, node.have or 0)
    end
    local lines = { { left = need, token = "gtip.title" } }
    if NS.TreeNav.Live(view) then
        lines[2] = { left = L["Ctrl-click: where it's used · Shift-click: link · Right-click: menu"],
                     token = "gtip.muted", wrap = false }
    end
    return lines
end

-- ── the clicks ──────────────────────────────────────────────────────────────────────────────

local function textWidth(fs)
    local fn = fs.GetUnboundedStringWidth or fs.GetStringWidth
    return tonumber(fn and fn(fs)) or 0
end

local function click(view, row, button)
    local node = row.node
    if not node then return end
    if button == "RightButton" then return NS.TreeNav.OpenMenu(view, row) end
    local _, shift, ctrl = NS.Compat.Modifiers()
    local live = NS.TreeNav.Live(view)
    if ctrl and live then return NS.TreeNav.ShowUsedIn(view, node) end
    if shift and live then return NS.TreeNav.Link(node) end
    -- a plain click folds a nested band and selects it; the root band's only selects (see the header)
    if row.isBand and node.depth ~= -1 then return view:Toggle(node.key, true) end
    view:Select(node.key)
end

-- A double-click: the root band folds or unfolds (its first click selected it); anything else has
-- done its work on the first click.
local function doubleClick(view, row, button)
    local node = row.node
    if button ~= "LeftButton" or not node or node.depth ~= -1 or not row.isBand then return end
    local _, shift, ctrl = NS.Compat.Modifiers()
    if shift or ctrl then return end
    view:Toggle(node.key)
end

local function enter(view, row, tip)
    row.hover = true
    if row.node then wash(view, row) end
    if not (tip and row.node) then return end
    local node, group = row.node, view.tipGroup or view.frame
    if TR.IsItemRow(view, node) then
        row.tipOn = true
        NS.Tooltip.ShowItem(row.select, node.itemID, function() return TR.ItemExtras(view, node) end, group)
        return
    end
    if not (Tip and type(Tip.ShowLines) == "function") then return end
    row.tipOn = true
    local title, lines = TR.Tooltip(view, node)
    Tip.ShowLines(row.select, title, lines, "body", { skin = addonName, group = group })
end

local function leave(view, row)
    row.hover, row.tipOn = false, false
    if row.node then wash(view, row) end
    NS.Tooltip.HideItem(row.select)   -- either tooltip: both are GameTooltip, owned by the row
end

-- ── building and painting ───────────────────────────────────────────────────────────────────

-- One cell per fixed column with a cell, right to left from the row's right edge. The rightmost cell is the band's count (`row.countKey`), and `row.countRight`
-- what a band keeps clear of: that cell and everything right of it.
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
            if not row.countKey then row.countKey, row.countRight = col.key, right + col.width end
        end
        if col.width then right = right + col.width end
    end
    return right
end

-- Each fill texture's token (weak-keyed): the band's, the hover's, the selection's and its edge's.
local fillToken = setmetatable({}, { __mode = "k" })

local function paintFill(tex)
    local r, g, b, a = NS.SkinColor(fillToken[tex])
    if r then tex:SetColorTexture(r, g, b, a or 1) end
end

-- A fill of `row.frame` on `layer` in `token`, hidden, repainted on every skin switch.
local function fill(row, layer, sub, token)
    local tex = row.frame:CreateTexture(nil, layer, nil, sub)
    tex:Hide()
    fillToken[tex] = token
    NS.SkinPaint(tex, paintFill)
    return tex
end

-- Lay the hover and the selection's wash and edge from `x` px in (a band's depth inset).
local function placeWashes(row, x)
    for _, tex in ipairs({ row.hoverFill, row.selFill }) do
        tex:ClearAllPoints()
        tex:SetPoint("TOPLEFT", row.frame, "TOPLEFT", x, 0)
        tex:SetPoint("BOTTOMRIGHT", row.frame, "BOTTOMRIGHT", 0, 0)
    end
    row.selEdge:ClearAllPoints()
    row.selEdge:SetPoint("TOPLEFT", row.frame, "TOPLEFT", x, 0)
    row.selEdge:SetPoint("BOTTOMLEFT", row.frame, "BOTTOMLEFT", x, 0)
    row.selEdge:SetWidth(TREE.SEL_EDGE)
end

-- A name string in `font`, its text role set once (NS.Skin.Text keeps it across skin switches).
local function nameString(row, font, role)
    local fs = row.select:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint("LEFT", row.icon, "RIGHT", TREE.GAP, 0)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    NS.Skin.Text(fs, role)
    return fs
end

local function buildSelect(view, row)
    local f = row.frame
    row.select = CreateFrame("Button", nil, f)
    row.select:SetHeight(TREE.ROW_H)
    row.select:SetPoint("LEFT", row.toggle, "RIGHT", 2, 0)
    row.select:SetPoint("RIGHT", f, "RIGHT", 0, 0)
    row.select:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.select:SetScript("OnClick", function(_, button) click(view, row, button) end)
    row.select:SetScript("OnDoubleClick", function(_, button) doubleClick(view, row, button) end)
    row.select:SetScript("OnEnter", function() enter(view, row, true) end)
    row.select:SetScript("OnLeave", function() leave(view, row) end)
    row.icon = row.select:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(TREE.ICON, TREE.ICON)
    row.icon:SetPoint("LEFT", row.select, "LEFT", 0, 0)
    row.fixedRight = buildCells(view, row)
    row.plainName = nameString(row, "GameFontHighlightSmall", "body")
    row.bandName = nameString(row, "GameFontNormal", "heading")
    row.bandName:Hide()
    row.name = row.plainName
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
    row.bandBg = fill(row, "BACKGROUND", 0, "tc.headerBg")   -- a skin switch repaints the band's fill
    row.hoverFill = fill(row, "BORDER", 0, "tc.rowHover")
    row.selFill = fill(row, "BORDER", 1, "tc.rowSel")
    row.selEdge = fill(row, "BORDER", 2, "tc.rowSelEdge")
    placeWashes(row, 0)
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

--- Bound `row`'s name to what the tree pane leaves it at its depth (see the header); a no-op until the
--- view has told the pane's width. Answers the room the name had.
--- @return number|nil
function TR.FitName(view, row)
    local paneW = tonumber(view.treeWidth)
    if not paneW then return end
    local cells = row.isBand and (row.countRight or row.fixedRight or 0) or (row.fixedRight or 0)
    local avail = paneW - (row.depth or 0) * TREE.INDENT - TREE.TOGGLE - 2 - TREE.ICON - TREE.GAP - cells - TREE.GAP
    avail = math.max(0, avail)
    local w = textWidth(row.name)
    if w <= 0 or w > avail then w = avail end
    row.name:SetWidth(w)
    return avail
end

-- Put `node`'s name on `fs` (the band's or the plain row's string) and blank and hide the other.
local function useName(row, fs, node)
    local other = fs == row.bandName and row.plainName or row.bandName
    other:SetText("")
    other:Hide()
    fs:SetText(node.name or "")
    fs:Show()
    row.name = fs
end

--- Paint `row` as `node`'s header band at `depth` (its indent level, the root 0): the fill inset by the
--- depth, the name on the band's string (`heading`), and only the count cell of the row's cells.
function TR.PaintBand(row, node, depth)
    row.isBand = true
    row.bandBg:ClearAllPoints()
    row.bandBg:SetPoint("TOPLEFT", row.frame, "TOPLEFT", (depth or 0) * TREE.INDENT, 0)
    row.bandBg:SetPoint("BOTTOMRIGHT", row.frame, "BOTTOMRIGHT", 0, 0)
    paintFill(row.bandBg)
    row.bandBg:Show()
    placeWashes(row, (depth or 0) * TREE.INDENT)
    useName(row, row.bandName, node)
    for key, fs in pairs(row.cells) do fs:SetShown(key == row.countKey) end
end

-- Paint `row` as `node`'s plain row: no fill, the name on the plain string (`body`), every cell.
local function paintPlain(row, node)
    row.isBand = false
    row.bandBg:Hide()
    placeWashes(row, 0)
    useName(row, row.plainName, node)
    for _, fs in pairs(row.cells) do fs:Show() end
end

--- Hide `row` (no node at its place in the list), closing its tooltip if it had one open.
function TR.Hide(view, row)
    if row.tipOn then leave(view, row) end
    row.hover, row.node = false, nil
    row.frame:Hide()
end

local function paintCells(view, row, node)
    for _, col in ipairs(view.columns or {}) do
        local fs = row.cells[col.key]
        if fs then
            local text, token = col.cell(node)
            fs:SetText(text or "")
            if token then tint(fs, token) end
        end
    end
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
    if TR.IsBand(view, node) then TR.PaintBand(row, node, depth) else paintPlain(row, node) end
    TR.FitName(view, row)
    paintCells(view, row, node)
    wash(view, row)
    row.frame:Show()
    if row.tipOn then enter(view, row, true) end
end
