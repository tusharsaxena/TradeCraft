local addonName, NS = ...
-- modules/TreeView.lua — NS.TreeView, the Recipe tree's view (the plan's M5, the design's §6.4): one
-- component, hosted by the Recipe tree window (modules/RecipeTree.lua) in both its placements, docked
-- beside the Professions window or floating.
--
-- LAYOUT (the mockup's 2A, on v0.2.0's chrome, modules/TreeChrome.lua). Left, the node rows of
-- NS.TreeModel's tree under the host's columns (opts.columns; the rows are modules/TreeRows.lua's), in
-- a tree pane of a fixed width (opts.treeWidth, C.RECIPE_TREE.TREE_W: 330 px in both placements, the
-- window redo's decision 1); the right pane takes the rest. Round 3 R2: the right pane is visibly
-- separate, behind one 1 px hairline (`view.paneHairline`, tc.paneHairline: the window border's
-- width and color) centered in a C.TREE.SPLIT_GAP px gap each side, from the column header's top to
-- the footer, an NS.SkinPaint target (round 4, the owner: "the same as the window border", "extends
-- until the footer", an equal gap both sides; R2's 2 px black divider and the pane's own darker fill
-- went with it: the pane sits on the window's fill, as the tree pane does); and it can be folded away (View:SetDetailShown, the Recipe
-- tree's fold mark): folded, the rows take the width, the selection still moves, nothing is painted
-- in the right pane, and the `Add to shopping list` button reads `Add to list`.
-- Right, the detail pane: the host's painter (opts.detail) or, without one, the selected node's
-- sources (the default pane: kept for a host with no detail painter; since round 3 R4 retired the
-- second tree window nothing in the addon uses it, only tests/test_tree_view.lua reaches it), grouped by kind with the best first: the makers, the vendors (NS.Classify:RankVendors:
-- unlimited, nearest, cheapest), then drops, nodes, skinning and containers by chance; a rate read
-- from the base ForeverDB carries "~" (the glyph-safe stand-in for the design's "≈"; ForeverDB_Full's
-- rates carry none). The Recipe tree's painter is the recipe card (modules/TreeCard.lua, v0.2.0's M5),
-- which paints its lines through the same pooled line list (TV.PaintLines) and carries the recipe's
-- craft counts under its name. In the host's action bar (opts.actionBar): "Add to tracker ×N" (TRACK_ADD) and
-- "Add to shopping list" (SHOP_ADD); round 4 took the qty stepper off the bar (the owner: "remove this
-- from the recipe tree window"), View:SetQty still scales the whole tree. The
-- roll-up goes to the host's status line (opts.onStatus, the chrome's Footer). A held reagent is
-- collapsed by default and a short one open; the root always is. A mat root (the mat view, round 3
-- R3; it took the retired used-in window's job in R4) stands alone as one band, its count reads what the
-- bags hold, and its status counts the recipes using it (the card's Used in tab lists them).
-- `opts.onPaint(view)` tells the host after every paint (its title marks follow).
--
-- ROWS are a simple pooled frame list (the vendored LibKa0s has no list widget): the rows that fit
-- are built once and reused by index, the list scrolls by the mouse wheel, and only the rows on
-- screen are painted (a row past the fit, after the pane shrank, is hidden). The source lines are
-- pooled the same way and scroll by the mouse wheel on their own offset.
--
-- FOREVERDB (the plan's M5 *First open*; performance-§14, PL-R-TradeCraft SCHED). A view with a root
-- that finds the base ForeverDB unloaded, or ForeverDB_Full unloaded while tree.fullDB is "tree",
-- ASKS for it (NS.Classify:RequestSources) and paints what it has: a reagent with no source reads
-- "Loading sources…". LibKa0s-ForeverDB-1.0's scheduler loads it on a later frame, out of combat
-- (in combat it waits for the fight's end and loads on a frame after it, never in the event), the
-- base and Full each in a frame of its own; FDB_LOADED then rebuilds every open view. Nothing loads
-- in an open's frame. A view asks on every rebuild while its host is on screen (a cheap no-op once
-- loaded or asked). A view with no root asks for nothing, and nothing here runs from a tooltip.
--
-- REFRESHES. BAGS_CHANGED, KNOWN_CHANGED and FDB_LOADED rebuild every open view; a successful
-- ITEM_DATA_LOAD_RESULT for an item a view is waiting on rebuilds that view once on the next frame
-- (Review Focus 2), and one the detail painter waits on (`view.cardWaiting`, the card's sell price)
-- repaints only the detail pane, once, on the next frame; an unsuccessful one marks the item failed
-- and rebuilds nothing. A rebuild is
-- one `tree` perf bracket; it computes the roll-up once, and a paint (scroll, toggle, select) reuses
-- it and the selected node's source lines.

NS.TreeView = NS.TreeView or {}
local TV = NS.TreeView
local L, C = NS.L, NS.Constants
local TREE, LAYERS = C.TREE, C.LAYERS
local Compat = NS.Compat
local bracket = NS.PerfBracket   -- one `key` perf bracket (core/PerfSetup.lua)

local views = {}                  -- every view Create made, in order

local View = {}
View.__index = View

local function running() return not NS.IsStoodDown() end

local function clampQty(n)
    return math.max(1, math.min(math.floor(tonumber(n) or 1), TREE.QTY_MAX))
end

-- ── ForeverDB, asked for on the first open ────────────────────────────────────────────────

local refreshOpen   -- forward: the wiring below

--- Ask for the sources a view with a root reads (see the header): the base, and Full while
--- tree.fullDB is "tree". Never loads in this frame.
function TV.EnsureSources()
    local C_ = NS.Classify
    local baseReady = C_:RequestSources()
    if baseReady and NS.GetSetting("tree.fullDB") == "tree" then C_:RequestSources(true) end
end

--- Whether a load the tree asked for is on its way, the base's or ForeverDB_Full's (diagnostics).
function TV.LoadPending()
    local C_ = NS.Classify
    return C_:SourcesLoading() or C_:FullLoading()
end

-- ── the rows ────────────────────────────────────────────────────────────────────────────────

-- Whether `node` shows its children: an explicit toggle wins; else the root, and a short node, do.
function View:IsExpanded(key)
    local node = self.byKey and self.byKey[key]
    if not node or #(node.children or {}) == 0 then return false end
    local set = self.expanded[key]
    if set ~= nil then return set end
    return node.root == true or not node.satisfied
end

-- The visible nodes in order (the root, then each expanded node's children).
local function flatten(view, node, out)
    out[#out + 1] = node
    if view:IsExpanded(node.key) then
        for _, ch in ipairs(node.children) do flatten(view, ch, out) end
    end
    return out
end

local function index(node, byKey)
    byKey[node.key] = node
    for _, ch in ipairs(node.children or {}) do index(ch, byKey) end
    return byKey
end

-- How many rows fit the tree pane (at least ROWS_MIN, so a pane whose height reads 0 still lays some).
local function rowsFit(view)
    local h = tonumber(view.treePane:GetHeight()) or 0
    return math.max(TREE.ROWS_MIN, math.floor(h / TREE.ROW_H))
end

local function paintRows(view)
    local list = view.node and flatten(view, view.node, {}) or {}
    local fit = rowsFit(view)
    view.offset = math.max(0, math.min(view.offset, #list - fit))
    view.active = {}
    for i = 1, math.max(fit, #view.rows) do
        local node = i <= fit and list[view.offset + i]
        local row = view.rows[i]
        if node then
            row = row or NS.TreeRows.Build(view, i)
            view.rows[i] = row
            NS.TreeRows.Paint(view, row, node, view.offset + i)
            view.active[#view.active + 1] = row
        elseif row then
            NS.TreeRows.Hide(view, row)
        end
    end
end

-- ── the sources pane ────────────────────────────────────────────────────────────────────────

-- A chance as text, "~" while only the base ForeverDB answered (NS.ReagentCard.Rate since round 3 R3).
local function rate(chance) return NS.ReagentCard.Rate(chance) end

local GROUPS = {
    { kind = "drop", title = L["Drops"] },
    { kind = "object", title = L["Nodes"] },
    { kind = "skinning", title = L["Skinning"] },
    { kind = "container", title = L["Containers"] },
}

local function add(out, text, src) out[#out + 1] = { text = text, src = src } end

local function makerLines(out, node)
    local makers = node.itemID and NS.RecipeFacts:MakersOf(node.itemID) or {}
    if #makers == 0 and node.recipeID then makers = { node.recipeID } end
    if #makers == 0 then return end
    add(out, L["Made by"])
    for _, spell in ipairs(makers) do
        local r = NS.RecipeFacts:Get(spell)
        local name = r and r.name or L["Recipe %d"]:format(spell)
        if not NS.Known:IsKnown(spell) then name = L["%s · not learned"]:format(name) end
        add(out, "  " .. name)
    end
end

local function vendorLines(out, src)
    local ranked = NS.Classify:RankVendors(src)
    if #ranked == 0 then return end
    add(out, L["Vendors"])
    for _, v in ipairs(ranked) do
        local s = v.src
        local text = s.name or L["Unknown"]
        if type(s.price) == "number" then text = L["%s · %s"]:format(text, NS.Format.Coins(s.price)) end
        if s.limited then
            local stock = type(s.stock) == "number" and L["%d in stock"]:format(s.stock) or L["limited stock"]
            text = L["%s · %s"]:format(text, stock)
        end
        if v.zone then text = L["%s (%s)"]:format(text, v.zone) end
        add(out, "  " .. text, s)
    end
end

local function byChance(a, b) return (a.chance or 0) > (b.chance or 0) end

local function groupLines(out, src, group)
    local list = {}
    for _, s in ipairs(src) do if s.kind == group.kind then list[#list + 1] = s end end
    if #list == 0 then return end
    table.sort(list, byChance)
    add(out, group.title)
    for _, s in ipairs(list) do
        local r = rate(s.chance)
        local name = s.name or L["Unknown"]
        add(out, "  " .. (r and L["%s %s"]:format(name, r) or name), s)
    end
end

--- The source lines for `node`, { { text, src } }: its makers, then each kind of source, best first.
--- @return table
function TV.SourcesFor(node)
    local out = {}
    if not node then return out end
    makerLines(out, node)
    local src = node.itemID and NS.Classify:Sources(node.itemID)
    if not src then
        if node.kind ~= "crafted" then add(out, NS.Classify:NoSourcesNote()) end
        return out
    end
    local before = #out
    vendorLines(out, src)
    for _, g in ipairs(GROUPS) do groupLines(out, src, g) end
    if node.sub == "fishing" then add(out, L["Caught by fishing"]) end
    if #out == before and node.kind ~= "crafted" then add(out, L["No source recorded"]) end
    return out
end

-- A line's click: the painter's own action (a line that carries `onClick`), else a waypoint to its
-- source once NS.Waypoint exists (the plan's M7).
local function tipLib() return LibStub and LibStub("LibKa0s-Tooltip-1.0", true) end

--- Show `b`'s line tooltip: its entry's `tip` ({ title, lines }, or a function answering one), the
--- Ka0s line tooltip beside the view's group; nothing without one.
function TV.LineEnter(view, b)
    local t = b.entry and b.entry.tip
    if type(t) == "function" then t = t() end
    local Tip = tipLib()
    if type(t) ~= "table" or not t.title or not (Tip and type(Tip.ShowLines) == "function") then return end
    Tip.ShowLines(b, t.title, t.lines or {}, "body", { skin = addonName, group = view.tipGroup or view.frame })
end

local function lineClick(self)
    if not running() then return end
    if self.onClick then return self.onClick() end
    local W = NS.Waypoint
    if self.src and W and type(W.To) == "function" then W:To(self.src) end
end

-- A line's strings by font name: "small" (the source list's, and a line's note), "normal" (the
-- card's body) and "head" (a card section's head; the card's title is its fixed header's since round
-- 3 R1). Each part (left, note, right) keeps one string per font it has used: a skin keeps a string's
-- stock size, so a size is never changed on a string in place.
local LINE_FONT = { small = "GameFontHighlightSmall", normal = "GameFontHighlight", head = "GameFontNormal" }
local LINE_GAP = 6   -- px between a line's name, its note and its right-hand text

-- The text role last given to each of the line list's strings (NS.Skin.Text keeps a role across skin
-- switches; it is set again only when it changes).
local roleOf = setmetatable({}, { __mode = "k" })

-- A line's band fill (round 4, the card's section heads): `tc.headerBg`, as the tree's and the card
-- list's header bands.
local function paintBandFill(tex)
    local r, g, b, a = NS.SkinColor("tc.headerBg")
    if r then tex:SetColorTexture(r, g, b, a or 1) end
end

local function buildLine(view)
    local b = CreateFrame("Button", nil, view.srcPane)
    b.strings = {}
    b.bandBg = b:CreateTexture(nil, "BACKGROUND")
    b.bandBg:SetAllPoints(b)
    b.bandBg:Hide()
    NS.SkinPaint(b.bandBg, paintBandFill)
    b:SetScript("OnClick", lineClick)
    -- A line's tooltip (round 5d): its entry's `tip`, { title, lines } or a function answering one.
    b:SetScript("OnEnter", function(self) TV.LineEnter(view, self) end)
    b:SetScript("OnLeave", function(self) NS.Tooltip.HideItem(self) end)
    return b
end

local function lineString(b, part, font)
    local key = part .. ":" .. font
    local fs = b.strings[key]
    if not fs then
        fs = b:CreateFontString(nil, "OVERLAY", LINE_FONT[font] or LINE_FONT.small)
        fs:SetJustifyH(part == "left" and "LEFT" or "RIGHT")
        fs:SetWordWrap(false)   -- one line per button: a long line is cut, never drawn over the next
        fs:SetMaxLines(1)
        b.strings[key] = fs
    end
    return fs
end

-- Show `text` in `part`'s string of `font` with `role`, hiding the part's other strings; answers the
-- string shown, or nil (no text, and `keep` unset: the part is hidden).
local function usePart(b, part, text, font, role, keep)
    local want = (keep or (text and text ~= "")) and lineString(b, part, LINE_FONT[font] and font or "small") or nil
    local prefix = part .. ":"
    for key, fs in pairs(b.strings) do
        if fs ~= want and key:sub(1, #prefix) == prefix then fs:Hide() end
    end
    if not want then return nil end
    if roleOf[want] ~= role then
        roleOf[want] = role
        NS.Skin.Text(want, role)
    end
    want:SetText(text or "")
    want:Show()
    return want
end

-- A string's natural width (the client's measure; 0 while it has none).
local function naturalW(fs)
    return Compat.TextWidth(fs) or 0
end

-- Size the right-hand or note string `fs` to its text, cut to `room` px when wider (at least 1: a
-- string 0 wide sizes to its text). Answers the width it takes.
local function fit(fs, room)
    fs:SetWidth(0)
    local w = naturalW(fs)
    if room and w > room then
        w = math.max(1, room)
        fs:SetWidth(w)
    end
    return w
end

-- The right-hand text at the line's right edge, the note just before it, the name from the left edge
-- up to whichever of them is there (so a long name is cut before them, never under them). The right
-- text and the note are cut first, so the name keeps C.TREE.NAME_MIN_W of the pane's `lineW` (no
-- cut while the pane has no width yet). `pad` px stay clear at both ends (a banded or striped line).
local function anchorLine(b, left, note, right, lineW, pad)
    local edge, point, gap = b, "RIGHT", pad
    local room = lineW > 0 and lineW - TREE.NAME_MIN_W - 2 * pad or nil
    for _, fs in ipairs({ right or false, note or false }) do
        if fs then
            local w = fit(fs, room and math.max(1, room - gap))
            if room then room = room - gap - w end
            fs:ClearAllPoints()
            fs:SetPoint("RIGHT", edge, point, -gap, 0)
            edge, point, gap = fs, "LEFT", LINE_GAP
        end
    end
    left:ClearAllPoints()
    left:SetPoint("LEFT", b, "LEFT", pad, 0)
    left:SetPoint("RIGHT", edge, point, -gap, 0)
end

-- A line's height and the gap above it (C.TREE.LINE_H and none unless the line says).
local function lineH(line) return line.h or TREE.LINE_H end
local function lineSpan(line) return (line.gap or 0) + lineH(line) end

local function paintLine(view, b, line, y, inset)
    b.entry, b.src, b.onClick = line, line.src, line.onClick
    local top = -(inset + y + (y > 0 and line.gap or 0))
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", view.srcPane, "TOPLEFT", 0, top)
    b:SetPoint("TOPRIGHT", view.srcPane, "TOPRIGHT", 0, top)
    b:SetHeight(lineH(line))
    local role = line.role or (line.onClick and "link") or "body"
    b.Text = usePart(b, "left", line.text, line.font, role, true)
    local right = usePart(b, "right", line.right, line.rightFont or line.font, line.rightRole or "body")
    local note = usePart(b, "note", line.note, "small", "muted")
    anchorLine(b, b.Text, note, right, tonumber(view.srcPane:GetWidth()) or 0, line.pad or 0)
    b.bandBg:SetShown(line.band == true)
    NS.Skin.ListRow(b, { stripe = line.stripe == true })
    b:Show()
    view.sourceText[#view.sourceText + 1] = line.text
end

-- The selected node's source lines, built once per rebuild and selection (Refresh and Select drop them).
local function sourceLines(view)
    if view.static then return {} end
    if not view.srcCache then
        view.srcCache = TV.SourcesFor(view.byKey and view.byKey[view.selected or ""] or view.node)
    end
    return view.srcCache
end

-- The pane's height to paint into under a top inset of `top` px (at least C.TREE.LINES_MIN plain
-- lines' worth), and the furthest offset that still fills it from there to the last line.
local function room(view, top)
    return math.max(TREE.LINES_MIN * TREE.LINE_H, (tonumber(view.srcPane:GetHeight()) or 0) - top)
end

-- Counted from the end as the paint lays them: the first line in view takes no gap above it.
local function maxOffset(lines, space)
    local used = 0
    for i = #lines, 1, -1 do
        used = used + lineSpan(lines[i])
        if used - (lines[i].gap or 0) > space then return i end
    end
    return 0
end

--- Paint `lines` into the detail pane's pooled line list, from the pane's scroll offset (in lines).
--- A line is { text, src, onClick, role, font, gap, h, right, rightRole, rightFont, note, band, stripe,
--- pad }: `band` fills it as a header band (tc.headerBg), `stripe` washes it with the skin's list
--- stripe, `pad` keeps that many px clear at both ends (round 4, the card's sections); `src` makes
--- it a waypoint, `onClick` runs that (and reads in the skin's link color); `role` is its text role
--- (default "body", "link" with onClick), `font` its size (LINE_FONT; "small" by default), `gap` the
--- px above it and `h` its height (C.TREE.LINE_H by default); `right` is right-aligned text (in
--- `rightRole`, `rightFont`) and `note` small muted text just before it. Each part is one line of text,
--- cut at the pane's width. The source list and the cards (modules/TreeCard.lua) both paint through
--- it; each painted line button carries its entry as `b.entry`. `top` (round 3 R1, default 0) is a
--- top inset in px: the list paints under it (the card's fixed icon header) and its room loses it. The
--- first painted line takes no gap: it starts at the inset.
function TV.PaintLines(view, lines, top)
    view.sourceText = {}
    top = tonumber(top) or 0
    local space = room(view, top)
    view.srcOffset = math.max(0, math.min(view.srcOffset, maxOffset(lines, space)))
    local y, n = 0, 0
    for i = view.srcOffset + 1, #lines do
        local line = lines[i]
        local span = y > 0 and lineSpan(line) or lineH(line)
        if y + span > space then break end
        n = n + 1
        view.lines[n] = view.lines[n] or buildLine(view)
        paintLine(view, view.lines[n], line, y, top)
        y = y + span
    end
    for i = n + 1, #view.lines do
        local b = view.lines[i]
        b.entry, b.src, b.onClick = nil, nil, nil
        b:Hide()
    end
end

local function paintSources(view) TV.PaintLines(view, sourceLines(view)) end

-- ── the action bar ──────────────────────────────────────────────────────────────────────────

local function actionButton(view, label, width, onClick, tipTitle, tipText)
    local b = CreateFrame("Button", nil, view.actionBar)
    b:SetSize(width, TREE.BTN_H)
    b.Text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.Text:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.Text:SetText(label)
    b:SetFontString(b.Text)
    b:SetScript("OnClick", onClick)
    -- round 5d: what the button does, on hover
    b:SetScript("OnEnter", function(self)
        local Tip = tipLib()
        if Tip and type(Tip.ShowLines) == "function" then
            Tip.ShowLines(self, tipTitle, { tipText }, "body", { skin = addonName, group = view.tipGroup or view.frame })
        end
    end)
    b:SetScript("OnLeave", function(self) NS.Tooltip.HideItem(self) end)
    NS.SkinPaint(b, NS.Skin.Button)
    return b
end

-- What the action bar acts on: (recipeID, crafts). A recipe root: its recipe at the view's quantity.
-- An item root (whose quantity counts items): its maker at ceil(qty / madeMin) crafts, and only while
-- the maker is learned. Nil in test mode and with nothing to act on.
local function rootAction(view)
    local node = not view.static and view.node
    if not (node and node.recipeID) then return nil end
    if node.depth == -1 then return node.recipeID, view.qty end
    if not node.known then return nil end
    local facts = NS.RecipeFacts:Get(node.recipeID)
    local per = math.max(1, tonumber(facts and facts.madeMin) or 1)
    return node.recipeID, math.ceil(view.qty / per)
end

local function send(view, msg)
    local id, n = rootAction(view)
    if id and running() then NS.bus:SendMessage(msg, id, n) end
end

-- Add to tracker ×N and Add to shopping list right, in the host's action bar (none without one).
local function buildActions(view)
    local bar = view.actionBar
    if not bar then return end
    local A = { frame = bar }
    A.shop = actionButton(view, L["Add to shopping list"], TREE.SHOP_W, function() send(view, NS.MSG.SHOP_ADD) end,
        L["Add to shopping list"], L["Add this recipe's vendor reagents to the shopping list; it opens beside a vendor who sells them."])
    A.shop:SetPoint("RIGHT", bar, "RIGHT", 0, 0)
    A.track = actionButton(view, L["Add to tracker ×%d"]:format(1), TREE.TRACK_W, function() send(view, NS.MSG.TRACK_ADD) end,
        L["Add to tracker"], L["Track this recipe: the tracker shows its reagents and your progress until you can craft it."])
    A.track:SetPoint("RIGHT", A.shop, "LEFT", -TREE.GAP, 0)
    view.actions = A
end

local function sumN(list)
    local n = 0
    for _, e in ipairs(list) do n = n + e.n end
    return n
end

local function sumCost(list)
    local cost, known = 0, true
    for _, e in ipairs(list) do
        if e.cost then cost = cost + e.cost else known = false end
    end
    return cost, known
end

-- The status line's roll-up text, worked out once per rebuild (View:Refresh) and reused by every
-- paint.
local function rollupText(view)
    if view.static or not view.node then return "" end
    if view.node.usedIn or view.node.mat then
        local n, known = view.node.usedCount or #view.node.children, view.node.usedKnown or 0
        if view.node.usedIn then
            for _, ch in ipairs(view.node.children) do if ch.known then known = known + 1 end end
        end
        return (n == 1 and L["Used in %d recipe · %d known"] or L["Used in %d recipes · %d known"]):format(n, known)
    end
    local r = NS.TreeModel:Rollup(view.node)
    local cost, known = sumCost(r.buy)
    local buy
    if #r.buy > 0 and known then
        buy = L["To buy: %d (%s)"]:format(sumN(r.buy), NS.Format.Coins(cost))
    else
        buy = L["To buy: %d"]:format(sumN(r.buy))
    end
    local text = L["%s · %s"]:format(L["To gather: %d"]:format(sumN(r.gather)), buy)
    if #r.fetch > 0 then text = L["%s · %s"]:format(L["Fetch: %d"]:format(sumN(r.fetch)), text) end
    return text
end

local function paintActions(view)
    local A = view.actions
    if A then
        local id, n = rootAction(view)
        A.track.Text:SetText(L["Add to tracker ×%d"]:format(n or view.qty))
        A.track:SetEnabled(id ~= nil)
        A.shop:SetEnabled(id ~= nil)
    end
    local text = view.rollText or ""
    if view.onStatus and view.statusSent ~= text then
        view.statusSent = text
        view.onStatus(text)
    end
end

-- ── the view ────────────────────────────────────────────────────────────────────────────────

-- The right pane's hairline, painted from its token now and on every skin switch: C.TREE.HAIRLINE_W
-- px (the window border's) in the middle of the gap left of the pane, C.TREE.SPLIT_GAP px clear each
-- side. It rises `opts.paneRise` px above the body (the Recipe tree's column header band, which then
-- spans the tree pane alone) and drops `opts.paneDrop` px below it (the host's action bar, down to its
-- footer). The host's own SkinPaint fill, not the library's S.Divider, colors it, as tc.headerBg's band
-- fill (TrackerRows, TreeRows) is painted. Round 4 took R2's 2 px divider and the pane's fill away.
local PANE_PARTS = {
    { key = "paneHairline", token = "tc.paneHairline", x = -(TREE.SPLIT_GAP + TREE.HAIRLINE_W), layer = "BORDER" },
}

local tokenOf = setmetatable({}, { __mode = "k" })   -- each pane texture's token

local function paintPaneTex(tex)
    local r, g, b, a = NS.SkinColor(tokenOf[tex])
    if r then tex:SetColorTexture(r, g, b, a or 1) end
end

local function buildPaneFill(view)
    local pane = view.srcPane
    for _, part in ipairs(PANE_PARTS) do
        local tex = view.frame:CreateTexture(nil, part.layer)
        tex:SetPoint("TOPLEFT", pane, "TOPLEFT", part.x, view.paneRise)
        tex:SetPoint("BOTTOMLEFT", pane, "BOTTOMLEFT", part.x, -view.paneDrop)
        tex:SetWidth(TREE.HAIRLINE_W)
        tokenOf[tex] = part.token
        NS.SkinPaint(tex, paintPaneTex)
        view[part.key] = tex
    end
end

local function buildPanes(view)
    local f = view.frame
    view.treePane = CreateFrame("Frame", nil, f)
    view.treePane:SetPoint("TOPLEFT", f, "TOPLEFT", TREE.PAD, 0)
    view.treePane:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", TREE.PAD, 0)
    view.treePane:EnableMouseWheel(true)
    view.treePane:SetScript("OnMouseWheel", function(_, delta)
        view.offset = math.max(0, view.offset - (tonumber(delta) or 0))
        view:Paint()
    end)
    view.srcPane = CreateFrame("Frame", nil, f)
    view.srcPane:SetPoint("TOPLEFT", view.treePane, "TOPRIGHT", 2 * TREE.SPLIT_GAP + TREE.HAIRLINE_W, 0)
    view.srcPane:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -TREE.PAD, 0)
    view.srcPane:EnableMouseWheel(true)
    view.srcPane:SetScript("OnMouseWheel", function(_, delta)
        view.srcOffset = math.max(0, view.srcOffset - (tonumber(delta) or 0))
        view:PaintDetail()
    end)
    buildPaneFill(view)
    view.empty = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    view.empty:SetPoint("TOPLEFT", f, "TOPLEFT", TREE.PAD, -TREE.PAD)
    view.empty:SetPoint("TOPRIGHT", f, "TOPRIGHT", -TREE.PAD, -TREE.PAD)
    view.empty:SetJustifyH("LEFT")
    NS.Skin.Text(view.empty, "body")
end

--- A view on `parent`, filling it. `opts.width` lays the panes before the first size change, and
--- `opts.treeWidth` is the tree pane's width (C.RECIPE_TREE.TREE_W by default); `opts.isOpen()` says
--- whether its host is on screen (the loads and the refreshes ask).
--- `opts.columns` are the rows' columns (NS.TreeRows.RecipeColumns by default), `opts.detail(view,
--- pane, node)` paints the right pane (the source list without it), `opts.actionBar` takes the
--- stepper and the two action buttons, `opts.onStatus(text)` hears the roll-up, `opts.onLayout(w)`
--- the tree pane's width (the chrome's column labels follow it), `opts.tipGroup` is what a row's
--- tooltip opens beside, and `opts.paneRise` / `opts.paneDrop` how far the right pane's hairline
--- reaches above and below the body.
--- @return table view
function TV:Create(parent, opts)
    opts = opts or {}
    local view = setmetatable({ rows = {}, lines = {}, active = {}, expanded = {}, offset = 0, srcOffset = 0, cardScroll = 0, qty = 1,
                                isOpen = opts.isOpen, sourceText = {},
                                columns = opts.columns or NS.TreeRows.RecipeColumns(), detail = opts.detail,
                                actionBar = opts.actionBar, onStatus = opts.onStatus, onLayout = opts.onLayout,
                                tipGroup = opts.tipGroup, detailShown = true,
                                onPaint = opts.onPaint, paneRise = tonumber(opts.paneRise) or 0,
                                paneDrop = tonumber(opts.paneDrop) or 0,
                                fixedTree = tonumber(opts.treeWidth) or C.RECIPE_TREE.TREE_W }, View)
    local f = CreateFrame("Frame", nil, parent)
    f:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    f:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
    f:SetFrameLevel((tonumber(parent:GetFrameLevel()) or 0) + LAYERS.LEVEL.CONTENT)
    view.frame = f
    buildActions(view)
    buildPanes(view)
    view:Layout(opts.width)
    f:SetScript("OnSizeChanged", function(_, w) view:Layout(w) end)
    views[#views + 1] = view
    return view
end

--- Lay the tree pane in `width`: its fixed width (never more than the window leaves it), or the whole
--- width with the right pane off (the rows' names are bounded by it: NS.TreeRows.FitName).
function View:Layout(width)
    width = tonumber(width)
    if not (width and width > 0) then return end
    self.laidWidth = width
    local w = math.min(self.fixedTree, math.floor(width - 3 * TREE.PAD))
    if not self.detailShown then w = math.floor(width - 2 * TREE.PAD) end
    self.treePane:SetWidth(w)
    self.treeWidth = w
    for _, row in ipairs(self.active) do NS.TreeRows.FitName(self, row) end
    if self.onLayout then self.onLayout(w) end
end

function View:IsOpen()
    return self.isOpen == nil or self.isOpen() == true
end

-- The `tree` bracket's bodies, built once and reading the view from `paintTarget`, set just before
-- the call (saved and put back, so a nested view's bracket is safe): no closure per paint while
-- capture is off (performance-§2).
local paintTarget
local function paintOnly() paintTarget:Paint() end
-- What `node`'s children hold, for one trace line: rows, items with no source, names still loading.
local function tallyNodes(node, log)
    for _, ch in ipairs(node.children or {}) do
        log.rows = log.rows + 1
        if ch.kind == "unknown" and ch.itemID then log.unknown[#log.unknown + 1] = ch.itemID end
        if ch.itemID and not ch.cached and not NS.TreeModel:IsFailed(ch.itemID) then log.loading = log.loading + 1 end
        tallyNodes(ch, log)
    end
end

-- One line per change of what a rebuild made (debug-logging-§9). It walks the tree only while logging
-- is on.
local function noteTree(view)
    if not NS.State.debug then return end
    local spec, node = view.rootSpec, view.node
    local kind, id = spec.recipeID and "recipe" or "item", spec.recipeID or spec.itemID
    if not node then return NS.DebugChanged("tree", "Tree", "%s %s: no data", kind, id) end
    local log = { rows = 1, loading = 0, unknown = {} }
    if node.itemID and not node.cached and not NS.TreeModel:IsFailed(node.itemID) then log.loading = 1 end
    tallyNodes(node, log)
    local tail = #log.unknown > 0 and " (" .. NS.DebugList(log.unknown) .. ")" or ""
    NS.DebugChanged("tree", "Tree", "%s %s x%s: %s rows, %s with no source%s, %s names still loading", kind, id,
        view.qty, log.rows, #log.unknown, tail, log.loading)
end

local function rebuild()
    local self = paintTarget
    if self.rootSpec and not self.static then
        self.node = NS.TreeModel:Build(self.rootSpec, self.qty)
        self.byKey = self.node and index(self.node, {}) or nil
        self.srcCache, self.cardWaiting = nil, nil
        self.rollText = rollupText(self)
        noteTree(self)
    end
    self:Paint()
end
local function inTree(view, body)
    local prev = paintTarget
    paintTarget = view
    bracket("tree", body)
    paintTarget = prev
end

--- Show the tree of `root` ({ recipeID = } or { itemID = }) at `qty` (kept when nil), starting the
--- first open's ForeverDB loads while the host is on screen (View:Refresh asks).
function View:SetRoot(root, qty)
    self.rootSpec, self.static = root, false
    self.qty = clampQty(qty or self.qty)
    self.expanded, self.selected, self.offset, self.srcOffset = {}, nil, 0, 0
    self.cardTab, self.cardFolds, self.cardScroll = nil, nil, 0
    self:Refresh()
end

--- Show a ready-made node tree (test mode's sample), with no model, no footer actions and no loads;
--- `status` is the sample's status line (the host's Footer shows it, as it shows a roll-up).
function View:ShowNode(node, status)
    self.rootSpec, self.static, self.node = nil, true, node
    self.expanded, self.selected, self.offset, self.srcOffset = {}, nil, 0, 0
    self.cardTab, self.cardFolds, self.cardScroll = nil, nil, 0
    self.byKey = node and index(node, {}) or nil
    self.rollText, self.srcCache, self.cardWaiting = status, nil, nil
    inTree(self, paintOnly)
end

--- Back to the empty state, saying `text`.
function View:Clear(text)
    self.rootSpec, self.static, self.node, self.byKey = nil, false, nil, nil
    self.rollText, self.srcCache, self.cardWaiting = nil, nil, nil
    self.emptyText = text
    self:Paint()
end

--- Rebuild the model (and its roll-up) and repaint, in one `tree` bracket. While the host is on
--- screen it first asks for the first open's loads; this view is skipped by the redraw they cause,
--- since it rebuilds here anyway.
function View:Refresh()
    if self.rootSpec and not self.static and self:IsOpen() then
        self.ensuring = true
        TV.EnsureSources()
        self.ensuring = false
    end
    inTree(self, rebuild)
end

function View:Paint()
    local has = self.node ~= nil
    self.empty:SetShown(not has)
    self.empty:SetText(self.emptyText or "")
    self.treePane:SetShown(has)
    local pane = has and self.detailShown
    self.srcPane:SetShown(pane)
    for _, part in ipairs(PANE_PARTS) do self[part.key]:SetShown(pane) end
    paintRows(self)
    self:PaintDetail()
    paintActions(self)
    if self.onPaint then self.onPaint(self) end
end

--- Paint the right pane: the host's detail painter with the selected node (the root when none), or
--- the source list.
function View:PaintDetail()
    if not self.detailShown then return end
    if not self.detail then return paintSources(self) end
    local node = self.byKey and self.byKey[self.selected or ""] or self.node
    self.detail(self, self.srcPane, node)
end

-- The `Add to shopping list` button's face for the pane: `Add to list` at C.TREE.SHOP_W_FOLDED while it is off.
local function fitShop(view)
    local shop = view.actions and view.actions.shop
    if not shop then return end
    shop.Text:SetText(view.detailShown and L["Add to shopping list"] or L["Add to list"])
    shop:SetWidth(view.detailShown and TREE.SHOP_W or TREE.SHOP_W_FOLDED)
end

--- Show or fold away the right pane (round 3 R2, the Recipe tree's fold mark). Off, the rows take the
--- width, the selection still moves and nothing is painted in the pane; back on, the pane paints the
--- selected row. Relays the tree pane at the last width and repaints, only when it changes.
--- @param on boolean
function View:SetDetailShown(on)
    on = on == true
    if on == self.detailShown then return end
    self.detailShown = on
    fitShop(self)
    if self.laidWidth then self:Layout(self.laidWidth) end
    self:Paint()
end

--- Whether the right pane is shown (false while folded away).
--- @return boolean
function View:DetailShown() return self.detailShown == true end

--- Fold or unfold `key`; `andSelect` selects it too (a plain click on a header band), in one paint.
function View:Toggle(key, andSelect)
    self.expanded[key] = not self:IsExpanded(key)
    if andSelect then return self:Select(key) end
    self:Paint()
end

--- Select `key`'s row. Another row than the one the card shows (the root's with none selected) drops
--- the card's lines and the line scroll, and the reagent card's tab, band folds and list scroll (round 3
--- R3: Sources is the default on each new reagent); the same row keeps them.
function View:Select(key)
    local shown = self.selected or (self.node and self.node.key)
    if key ~= shown then
        self.srcCache, self.srcOffset, self.cardWaiting = nil, 0, nil
        self.cardTab, self.cardFolds, self.cardScroll = nil, nil, 0
    end
    self.selected = key
    self:Paint()
end

--- Set the quantity the whole tree is scaled to (1..C.TREE.QTY_MAX) and rebuild.
function View:SetQty(n)
    self.qty = clampQty(n)
    self:Refresh()
end

function View:Qty() return self.qty end
function View:Root() return self.rootSpec end
function View:Node() return self.node end
function View:Selected() return self.selected end

--- The selected node, or the root when none is selected (what the swap mark acts on).
--- @return table|nil
function View:SelectedNode()
    return self.byKey and self.byKey[self.selected or ""] or self.node
end
function View:Rows() return self.active end
function View:SourceLines() return self.sourceText end

--- The detail pane's line buttons on screen, in order (a suite clicks a waypoint or the card's link).
--- @return table
function View:LineButtons()
    local out = {}
    for _, b in ipairs(self.lines) do if b:IsShown() then out[#out + 1] = b end end
    return out
end
function View:Actions() return self.actions end
function View:Status() return self.rollText or "" end
function View:Frame() return self.frame end

-- ── wiring ──────────────────────────────────────────────────────────────────────────────────

refreshOpen = function()
    for _, v in ipairs(views) do
        if v.rootSpec and v:IsOpen() and not v.ensuring then v:Refresh() end
    end
end

-- One rebuild next frame for a view waiting on an item's data.
local function queueRefresh(view)
    if view.queued then return end
    view.queued = true
    NS.addon:ScheduleTimer(function()
        view.queued = false
        if running() and view.rootSpec and view:IsOpen() then view:Refresh() end
    end, 0)
end

NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "ITEM_DATA_LOAD_RESULT", "OnTreeItemData" }

--- One repaint of `view`'s detail pane next frame (the card's late data), its lines built again. A
--- late-data callback queues rather than repaints, so one the client runs at once cannot re-enter the
--- painter that registered it.
function TV.QueueDetail(view)
    if view.detailQueued then return end
    view.detailQueued = true
    NS.addon:ScheduleTimer(function()
        view.detailQueued = false
        if not (running() and view:IsOpen()) then return end
        view.srcCache = nil
        view:PaintDetail()
    end, 0)
end

--- QueueDetail on each open view whose card has a Taught by section (`view.cardTaught`, set as the card is
--- built): the player's zone changed, so another teacher may be the nearest.
function TV.QueueTaught()
    for _, v in ipairs(views) do
        if v.cardTaught and v:IsOpen() then TV.QueueDetail(v) end
    end
end

--- Repaint `view`'s detail pane once on `itemID`'s ITEM_DATA_LOAD_RESULT (the detail painter is
--- waiting on it). The set is the view's (`view.cardWaiting`); a Select of another row, a rebuild, a
--- sample or a clear drops it, and the next card build sets it again.
function TV.WaitForItems(view, itemIDs)
    local set = {}
    for _, id in ipairs(itemIDs or {}) do set[id] = true end
    view.cardWaiting = set
end

-- An item's data arrived: the views waiting on it rebuild once, and a detail pane waiting on it
-- repaints once. A failed load is marked (never asked for again, read "Unknown item") and rebuilds
-- nothing, so an id the client cannot load cannot loop.
function NS.addon:OnTreeItemData(_, itemID, success)
    if success ~= true then
        NS.TreeModel:MarkFailed(itemID)
        return
    end
    for _, v in ipairs(views) do
        local pending = v.node and v.node.pending
        if pending and pending[itemID] then
            queueRefresh(v)
        elseif v.cardWaiting and v.cardWaiting[itemID] then
            v.cardWaiting[itemID] = nil
            TV.QueueDetail(v)
        end
    end
end

local target = NS.NewBusTarget()
if target then
    target:RegisterMessage(NS.MSG.BAGS_CHANGED, refreshOpen)
    target:RegisterMessage(NS.MSG.KNOWN_CHANGED, refreshOpen)
    target:RegisterMessage(NS.MSG.FDB_LOADED, refreshOpen)
    target:RegisterMessage(NS.MSG.HOLDINGS_CHANGED, refreshOpen)
end

NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    NS.TreeModel:ResetRequests()
    for _, v in ipairs(views) do v.queued, v.detailQueued, v.cardWaiting = false, false, nil end
end
