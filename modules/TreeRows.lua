local addonName, NS = ...
-- modules/TreeRows.lua — NS.TreeRows, a tree view's node rows (v0.2.0's M3, out of modules/TreeView.lua):
-- building a pooled row, painting it from a node, and what its tooltip says.
--
-- A ROW is a plain frame holding two sibling buttons: a toggle (the chevron, only on a node with
-- children) and a select button (icon, name, then one cell per fixed column, right to left, under the
-- chrome's column labels). The row itself takes no click, so no button sits inside another. No row
-- carries sub-text under or beside its name (the window redo's decision 3): the Source column says
-- what v0.2.0's gray note said, and the detail is in the tooltip. A third sibling, the GO MARK
-- (`row.mark`, the window redo's decision 4), opens the node in the other tree. It sits in its own
-- go column (C.TREE.GO_W, 22 px) at the row's far right, after every cell, so it never covers the
-- name or the Source text: an `external-link` header mark (LibKa0s-Widgets' HeaderButton) with a
-- glyph when its art is pending. Round 3 R1 (spec 4) keeps it ALWAYS UP on every row whose node has
-- a target in the other tree (NS.TreeNav.Target: in the Recipe tree, every node with an item, so an
-- enchant's root has none) while the view is live (NS.TreeNav.Live: never on test mode's sample).
-- AT REST it is dimmed (`SetTint("icon.dim")`); HOT, while the pointer is on the row, the band or the
-- mark, it takes the title-bar marks' hot color (`SetTint("text.link")`, the header mark's own paint
-- with the pointer on it, so all three read alike) and a soft ADD-blend glow lights behind it
-- (`row.markGlow`, the same art a little larger, in `tc.markGlow`). TR.MarkState reads which. Its
-- visibility in the Recipe tree is read as `node.itemID ~= nil` (no target table built on each paint).
-- In the Recipe tree the mark has its own tooltip,
-- "Show where it's used" (the HeaderButton spec's `tip`): on the mark the row's item tooltip is not
-- shown, and a repaint under a pointer resting on the mark leaves the mark's tooltip up (Review
-- Focus 1). A plain click on it shows where the item is used (round 3 R3, NS.TreeNav.ShowUsedIn: a
-- reagent's card on its Used in tab, the recipe root's made item in the mat view; the Mats tree's mark
-- still opens the Recipe tree until R4), and a right-click or
-- Shift-click there does what it does on the rest of the row. The Mats tree's mark keeps the row's
-- tooltip (it retires in R4). A repaint follows the row's new node.
--
-- HEADER BANDS (the window redo's decision 2, Character Ledger's buildHeader): in the Recipe tree the
-- root row, and every crafted reagent with children (TR.IsBand), draws as a band: a fill in
-- `tc.headerBg` (which follows `list.header.bg`; no hairline, no stripe, no hover wash), inset by the
-- band's depth so a nested band indents; the chevron at its left; the name in the `heading` text token
-- on its own GameFontNormal string (`row.bandName`, a size up from a plain row's, as Character Ledger's
-- header reads); the Have cell (the root's craft count `×N`, a reagent's have/need) and the go mark at
-- its right. The Source cell is hidden on a band and the name runs up to the count. The band's fill is
-- a NS.SkinPaint target, so a skin switch repaints it with no rebuild. A band can be selected (its card
-- shows), so a selected band takes the list's selection (S.ListRow's `selected`: the wash and the
-- `list.selOutline` edge), and nothing else of the row washes.
--
-- THE CLICKS on the select button (v0.2.0's M4, its spec 7): a plain click selects the node (on a
-- nested band it also folds or unfolds it: the view's expand state, View:Toggle), Ctrl-click opens it
-- in the other tree, Shift-click links its item to chat (opening nothing), and a right-click opens the
-- row menu (NS.TreeNav.OpenMenu). Only a plain click folds. The ROOT band's plain click only selects
-- it (its recipe card shows, the tree stays open): it is the way back to the recipe card, and folding
-- the root would empty the tree; its chevron folds it (R1 review ruling, pending the owner). The
-- view's `nav` ("recipe" or "mats") says which tree the row is in. On a view that is not live (test
-- mode) only the plain click works.
--
-- THE WASHES come from the skin's list rows (S.ListRow on the row frame): the stripe on every other
-- row of the list, the hover while the pointer is on the row, the selection on the selected node. A
-- band takes the selection alone (Character Ledger's headers take no stripe or hover either). The
-- state is a table, re-sent on every paint and every enter and leave, so a skin switch repaints the
-- latest one.
--
-- THE TOOLTIP (LibKa0s-Tooltip-1.0's body placement, beside the window: standalone-windows *Tooltip
-- placement*). A recipe row (the Recipe tree's recipe root, a Mats tree recipe row) keeps the Ka0s line
-- tooltip: it names the node and gives its note, its source kind, its count and the click hint. A
-- reagent or mat row (TR.IsItemRow) is the game's item tooltip since v0.2.0's M7 (owner ruling 8,
-- NS.Tooltip.ShowItem), with other addons' lines but never TradeCraft's block (the window redo's spec
-- 6), then the row's extras (TR.ItemExtras): one need line, `Need N · Have N` (the Mats tree's mat
-- and the Recipe tree's mat view root: `Held: N`), then one hint line (none in a view that is not live). The note ("not learned", a cycle, the depth cap) is on the card,
-- the Source in its column.
-- The tooltip handle is file-local and nil-safe, as the mats bar's is (there is no NS.Tip). Its
-- `skin` is our registered skin OWNER NAME (the library resolves the facade from it), never NS.Skin.
-- A paint under a pointer that has not moved (a wheel scroll, a rebuild) re-shows it for the node
-- now under the pointer.
--
-- THE NAME is bounded: it never runs under the fixed cells or the go column. It takes its own width up
-- to what the tree pane leaves after the indent, the toggle, the icon and the cells (the view tells the
-- pane's width, `view.treeWidth`; a band's cells are the count and the go column alone), one line, cut
-- with an ellipsis. `row.name` is the string in use: `row.plainName` (GameFontHighlightSmall, `body`)
-- on a plain row, `row.bandName` (GameFontNormal, `heading`) on a band; the other is hidden.
--
-- THE SELECT BUTTON spans the row to its right edge, under the go column, so a pointer that enters the
-- row from the card pane's side gets the hover, the tooltip and the mark at once; the mark sits a
-- frame level above it and takes its own clicks while it shows.
--
-- THE RECIPE TREE'S COLUMNS (NS.TreeRows.RecipeColumns): Reagent (flex) / Source / Have / the go
-- column (no label). The Source cell is the node's kind word in its `tc.badge*` token; the Have cell is
-- v0.1.0's count text.
-- THE MATS TREE'S (NS.TreeRows.MatsColumns): Used in (flex) / Uses (a craft's count of the mat) /
-- Status (Known in `sem.good`, Not learned in `text.muted`; the root reads what the bags hold) / Can
-- (NS.Craft:Possible for a known recipe, else `-`) / the go column. The Mats tree draws no bands. It
-- has no right pane, so its row tooltip carries the same facts.

NS.TreeRows = NS.TreeRows or {}
local TR = NS.TreeRows
local L, C = NS.L, NS.Constants
local TREE, MATS = C.TREE, C.MATS_COLS
local Tip = LibStub and LibStub("LibKa0s-Tooltip-1.0", true)

--- The go column's width (C.TREE.GO_W): the "open in the other tree" mark's own column.
TR.GO_W = TREE.GO_W

-- The go column, last in both trees' columns: no label and no cell (the mark sits in it).
local GO_COLUMN = { key = "go", title = "", width = TREE.GO_W, justify = "CENTER" }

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
        GO_COLUMN,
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
        GO_COLUMN,
    }
end

-- ── the washes and the tooltip ──────────────────────────────────────────────────────────────

local function wash(view, row)
    local node, plainRow = row.node, not row.isBand
    NS.Skin.ListRow(row.frame, {
        stripe = plainRow and (row.index or 0) % 2 == 0,
        hover = plainRow and row.hover == true,
        selected = node ~= nil and view.selected == node.key,   -- a band too: its card is up
    })
end

--- Whether `node` draws as a header band in `view` (the window redo's decision 2): the Recipe tree's
--- root, and a crafted reagent with children. The Mats tree draws none.
--- @return boolean
function TR.IsBand(view, node)
    if type(node) ~= "table" or (view and view.nav == "mats") then return false end
    if node.depth == -1 then return true end
    return node.kind == "crafted" and #(node.children or {}) > 0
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
    elseif node.depth == -1 then
        first = L["Click: show its card · the arrow folds or unfolds it"]
    elseif TR.IsBand(view, node) then
        first = L["Click: fold or unfold it, and show its card"]
    else
        first = #(node.children or {}) > 0 and L["Click: show its sources · the arrow opens or closes it"]
            or L["Click: show its sources"]
    end
    lines[#lines + 1] = wrap(first)
    lines[#lines + 1] = wrap(L["Ctrl-click: the other tree · Shift-click: link · Right-click: menu"])
end

local function plain(text) return text end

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
        lines[2] = { left = L["Ctrl-click: the other tree · Shift-click: link · Right-click: menu"],
                     token = "gtip.muted", wrap = false }
    end
    return lines
end

-- ── the go mark and the clicks ──────────────────────────────────────────────────────────────

local function overMark(row) return row.mark ~= nil and row.mark:IsMouseOver() == true end
local function overSelect(row) return row.select ~= nil and row.select:IsMouseOver() == true end

-- The mark's own tooltip, in the Recipe tree only (the Mats tree's mark keeps the row's tooltip).
local function markTips(view) return view == nil or view.nav ~= "mats" end

-- Light the mark (hot: the title-bar marks' hot color, `text.link`, the glow up) or put it to rest
-- (dimmed, no glow). The tint carries the lit color, so a row or band under the pointer lights the
-- mark exactly as the pointer on the mark does (spec decision 4).
local function lightMark(row, hot)
    row.markHot = hot == true
    local m = row.mark
    if m.SetTint then m:SetTint(row.markHot and "text.link" or "icon.dim") end
    row.markGlow:SetShown(row.markHot and m:IsShown())
end

--- The ↗ mark's state on `row`: "hot" under the pointer, "rest" otherwise, nil with no mark shown (the
--- suites read it).
--- @return string|nil
function TR.MarkState(row)
    if not (row.mark and row.mark:IsShown()) then return nil end
    return row.markHot and "hot" or "rest"
end

local function textWidth(fs)
    local fn = fs.GetUnboundedStringWidth or fs.GetStringWidth
    return tonumber(fn and fn(fs)) or 0
end

-- Whether `node` has a target in the other tree. In the Recipe tree that is exactly "the node has an
-- item", read without building the target (this runs for every visible row on every paint).
local function hasTarget(view, node)
    if view.nav == "recipe" then return node.itemID ~= nil end
    return NS.TreeNav.Target(node, view.nav) ~= nil
end

-- Show or hide the go mark: up when the node has a target in the other tree and the view is live,
-- lit while `hot`.
local function syncMark(view, row, hot)
    local want = row.node ~= nil and NS.TreeNav.Live(view) and hasTarget(view, row.node)
    row.mark:SetShown(want == true)
    lightMark(row, hot)
end

local function click(view, row, button)
    local node = row.node
    if not node then return end
    if button == "RightButton" then return NS.TreeNav.OpenMenu(view, row) end
    local _, shift, ctrl = NS.Compat.Modifiers()
    local live = NS.TreeNav.Live(view)
    if ctrl and live then return NS.TreeNav.OpenOther(node, view.nav) end
    if shift and live then return NS.TreeNav.Link(node) end
    -- a plain click folds a nested band and selects it; the root band's only selects (see the header)
    if row.isBand and node.depth ~= -1 then return view:Toggle(node.key, true) end
    view:Select(node.key)
end

-- The mark's own click: a plain left-click shows where the item is used (the Recipe tree: its Used in
-- tab or the mat view, NS.TreeNav.ShowUsedIn, round 3 R3) or opens the other tree (the Mats tree's,
-- until R4); anything else is the row's click.
local function markClick(view, row, button)
    local _, shift = NS.Compat.Modifiers()
    if button == "RightButton" or shift then return click(view, row, button) end
    if not (row.node and NS.TreeNav.Live(view)) then return end
    if view.nav == "mats" then return NS.TreeNav.OpenOther(row.node, view.nav) end
    NS.TreeNav.ShowUsedIn(view, row.node)
end

local function enter(view, row, tip)
    row.hover = true
    if row.node then wash(view, row) end
    if row.mark then lightMark(row, true) end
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
    if row.mark and not overMark(row) then lightMark(row, false) end
    if row.node then wash(view, row) end
    NS.Tooltip.HideItem(row.select)   -- either tooltip: both are GameTooltip, owned by the row
end

-- The mark's face: the `external-link` header mark (its own tip in the Recipe tree, see the header),
-- or, with no library, a plain button with the glyph.
local function markButton(view, row, onClick)
    local art = NS.TreeChrome.Art("external-link")
    local tip = markTips(view) and L["Show where it's used"] or nil
    local m = NS.Widgets.HeaderButton and NS.Widgets.HeaderButton(row.frame, {
        owner = addonName, icon = art, glyph = L[">"], onClick = onClick, tip = tip,
    })
    if m then
        row.markTip = tip ~= nil
        return m
    end
    row.markTip = false
    m = CreateFrame("Button", nil, row.frame)
    m.label = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    m.label:SetPoint("CENTER", m, "CENTER", 0, 0)
    m.label:SetText(L[">"])
    NS.Skin.Text(m.label, "link")
    m:SetScript("OnClick", onClick)
    return m
end

-- Onto the mark: in the Recipe tree its own tooltip is up (the header mark's OnEnter ran first and
-- owns the game tooltip), so the row washes and lights the mark with no item tooltip, and drops its
-- claim on one (a repaint does not show it again over the mark's). The Mats tree shows the row's, and
-- so does the plain fallback mark (no library: no tip of its own), keeping the row's claim tracked.
local function markEnter(view, row)
    if not row.markTip then return enter(view, row, true) end
    row.tipOn = false
    enter(view, row, false)
end

-- The glow behind the mark: the same art, C.TREE.GLOW square (1 px past the header mark's 12 px art
-- each side, so it haloes the arrow rather than drawing a second, larger one), in `tc.markGlow`,
-- additive (a square of the token with no art). `glowArt` says which a glow is (weak-keyed).
local glowArt = setmetatable({}, { __mode = "k" })

local function paintGlow(tex)
    local r, g, b, a = NS.SkinColor("tc.markGlow")
    if not r then return end
    if glowArt[tex] then tex:SetVertexColor(r, g, b, a or 1) else tex:SetColorTexture(r, g, b, a or 1) end
end

local function buildGlow(row)
    local glow = row.frame:CreateTexture(nil, "OVERLAY")
    glow:SetSize(TREE.GLOW, TREE.GLOW)
    glow:SetPoint("CENTER", row.mark, "CENTER", 0, 0)
    local art = NS.Icon("external-link")
    if art then glow:SetTexture(art) end
    glow:SetBlendMode("ADD")
    glow:Hide()
    row.markGlow = glow
    glowArt[glow] = art ~= nil
    NS.SkinPaint(glow, paintGlow)
end

-- The mark's click goes through the header mark's own spec (onClick), and its enter and leave run
-- after the header mark's own (its hover paint and its tip), by HookScript: nothing the widget set is
-- replaced.
local function buildMark(view, row)
    local m = markButton(view, row, function(_, button) markClick(view, row, button) end)
    m:SetSize(TREE.GO_W, TREE.ROW_H)
    m:SetPoint("RIGHT", row.frame, "RIGHT", 0, 0)
    m:SetFrameLevel((tonumber(row.frame:GetFrameLevel()) or 0) + C.LAYERS.LEVEL.CHROME)
    m:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    m:HookScript("OnEnter", function() markEnter(view, row) end)
    m:HookScript("OnLeave", function() if not overSelect(row) then leave(view, row) end end)
    m:Hide()
    row.mark = m
    buildGlow(row)
    lightMark(row, false)
end

-- ── building and painting ───────────────────────────────────────────────────────────────────

-- One cell per fixed column with a cell, right to left from the row's right edge; the go column takes
-- its width and no cell. The rightmost cell is the band's count (`row.countKey`), and `row.countRight`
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

local function paintBandFill(tex)
    local r, g, b, a = NS.SkinColor("tc.headerBg")
    if r then tex:SetColorTexture(r, g, b, a or 1) end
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
    row.select:SetPoint("RIGHT", f, "RIGHT", 0, 0)   -- under the go column too (see the header)
    row.select:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.select:SetScript("OnClick", function(_, button) click(view, row, button) end)
    row.select:SetScript("OnEnter", function() enter(view, row, true) end)
    row.select:SetScript("OnLeave", function() if not overMark(row) then leave(view, row) end end)
    row.icon = row.select:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(TREE.ICON, TREE.ICON)
    row.icon:SetPoint("LEFT", row.select, "LEFT", 0, 0)
    row.fixedRight = buildCells(view, row)
    row.plainName = nameString(row, "GameFontHighlightSmall", "body")
    row.bandName = nameString(row, "GameFontNormal", "heading")
    row.bandName:Hide()
    row.name = row.plainName
    buildMark(view, row)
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
    row.bandBg = f:CreateTexture(nil, "BACKGROUND")
    row.bandBg:Hide()
    NS.SkinPaint(row.bandBg, paintBandFill)   -- a skin switch repaints the band's fill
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
    paintBandFill(row.bandBg)
    row.bandBg:Show()
    useName(row, row.bandName, node)
    for key, fs in pairs(row.cells) do fs:SetShown(key == row.countKey) end
end

-- Paint `row` as `node`'s plain row: no fill, the name on the plain string (`body`), every cell.
local function paintPlain(row, node)
    row.isBand = false
    row.bandBg:Hide()
    useName(row, row.plainName, node)
    for _, fs in pairs(row.cells) do fs:Show() end
end

--- Hide `row` (no node at its place in the list), closing its tooltip if it had one open.
function TR.Hide(view, row)
    if row.tipOn then leave(view, row) end
    row.hover, row.node = false, nil
    row.mark:Hide()
    lightMark(row, false)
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
    syncMark(view, row, row.hover == true or overMark(row))
    if row.tipOn then enter(view, row, true) end
end
