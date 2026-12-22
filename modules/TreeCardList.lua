local addonName, NS = ...
-- modules/TreeCardList.lua — NS.TreeCardList, the reagent card's tabbed list (round 3 R3, its spec
-- decision 6): painted by modules/TreeCard.lua under the card's icon header for any row but the
-- recipe row (the recipe card has no tabs and hides it). The models are modules/ReagentCard.lua's.
--
-- THE LOOK (the owner's mockup board, v0.2.0's used-in list moved into the card):
--   two tabs, Sources and Used in, each its label and a muted count (S.Tab, S.SetTabSelection; without
--   the library, an underline in the owner token `tc.tabLine` under the selected one);
--   a column header painted by S.SortHeaderBar, labels only (nothing sorts): Source / Zone /
--   Chance / Price (round 4: the column holds a vendor's price too, so "Chance" alone misread),
--   or Recipe / Uses / Status / Can;
--   pooled rows C.CARD_LIST.ROW_H (24) high, washed by S.ListRow (a stripe on every other plain row,
--   the hover); a source band (Drops, Vendors, Gathering nodes, Crafted, Other) is a header band in
--   `tc.headerBg` with its chevron, its title and its count, takes no wash, and folds on a click
--   (session state per view and kind, `view.cardFolds`, cleared on a new reagent; bands start open);
--   the list scrolls by the mouse wheel a row at a time, clamped at both ends (`view.cardScroll`,
--   kept across rebuilds of the same reagent, NS.TreeView's Select clears it), and only the rows on
--   screen are painted, so only they look up a zone (NS.RecipeCard.ZoneOf; a vendor carries
--   RankVendors' zone); a one-line muted footer hint under a hairline (on Sources, the waypoint hint
--   only while a row has a place, the link hint alone over crafted rows, none under a message).
--
-- THE ROWS. A source row: Source (indented under its band), Zone (muted), Chance / Price (the rate, "~" while
-- only the base ForeverDB answered; a vendor's price in coins; blank with neither). A Crafted row
-- names its recipe and reads "not learned", muted, in Zone while the recipe is not known. A Used in
-- row: Recipe (the made item's icon and the recipe's name), Uses, Status (Known in `sem.good`, Not
-- learned in `text.muted`, both kept 10 px off the Uses column) and Can (how many the player can make;
-- `-` for a recipe not learned; gold, `text.heading`, the mockup's).
--
-- TOOLTIPS AND CLICKS. A source row shows the Ka0s line tooltip: the source's name, then its type,
-- level and zone where known (ForeverDB's NPC record: its subname and its levels), then what it gives
-- (the chance, or the price and the stock), then the nearest spot when NS.Waypoint:Pick answers one
-- on this continent, then the hint. A click sets a waypoint (NS.Waypoint:To) only when Pick answers a
-- spot; Shift-click links the reagent. A Used in row shows the crafted item's game tooltip
-- (NS.Tooltip.ShowItem; an enchant, which makes no item, the line tooltip under the recipe's name)
-- with "Known · you can make N" or "Not learned", "Uses N <reagent>" and the hint; a click opens the
-- recipe in the Recipe tree, pinned (NS.RecipeTree.PinRecipe), and Shift-click links the made item.
-- A repaint (a scroll, a rebuild) shows a row's tooltip only while the pointer is over that row: a
-- pooled row's hover flag is cleared otherwise, as NS.TreeRows does (Review Focus 1).
-- A view that is not live (test mode's sample) acts on nothing and shows no hints; its bands still
-- fold and its tabs still switch (they move nothing but the view).

NS.TreeCardList = NS.TreeCardList or {}
local TCL = NS.TreeCardList
local L, C = NS.L, NS.Constants
local CL = C.CARD_LIST

local function tipLib() return LibStub and LibStub("LibKa0s-Tooltip-1.0", true) end

local function tint(fs, token)
    local r, g, b, a = NS.SkinColor(token)
    if r then fs:SetTextColor(r, g, b, a or 1) end
end

local function text(parent, template, role, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
    fs:SetJustifyH(justify or "LEFT")
    fs:SetWordWrap(false)
    if role then NS.Skin.Text(fs, role) end
    return fs
end

-- Each tab's columns: the flex column's title, then the fixed ones left to right (`inset`: px kept
-- clear at the column's left, the mockup's Status padding).
local COLS = {
    sources = { title = L["Source"],
                { title = L["Zone"], w = CL.ZONE_W, justify = "LEFT" },
                { title = L["Chance / Price"], w = CL.CHANCE_W, justify = "RIGHT" } },
    usedIn = { title = L["Recipe"],
               { title = L["Uses"], w = CL.USES, justify = "RIGHT" },
               { title = L["Status"], w = CL.STATUS, justify = "LEFT", inset = CL.STATUS_INSET },
               { title = L["Can"], w = CL.CAN, justify = "RIGHT" } },
}

-- Lay `strings` (one per fixed column) at their columns from `parent`'s right edge; hide the rest.
-- Answers the px the fixed columns take.
local function layCells(parent, strings, cols)
    local right = 0
    for i = #cols, 1, -1 do right = right + cols[i].w end
    local total, x = right, right
    for i, col in ipairs(cols) do
        local fs = strings[i]
        x = x - col.w
        fs:ClearAllPoints()
        fs:SetPoint("RIGHT", parent, "RIGHT", -(x + CL.PAD), 0)
        fs:SetWidth(col.w - CL.PAD - (col.inset or 0))
        fs:SetJustifyH(col.justify)
        fs:Show()
    end
    for i = #cols + 1, #strings do strings[i]:Hide() end
    return total
end

-- ── the flattened items ─────────────────────────────────────────────────────────────────────

local function sourceItems(view, m)
    local out = {}
    for _, b in ipairs(m.bands) do
        out[#out + 1] = { band = true, kind = b.kind, text = b.title, count = #b.rows }
        if not (view.cardFolds and view.cardFolds[b.kind]) then
            for _, r in ipairs(b.rows) do out[#out + 1] = { source = r, text = r.name } end
        end
    end
    if m.status then
        out[#out + 1] = { message = true, text = m.status == "noFdb" and NS.Classify:NoSourcesNote() or L["No source recorded"] }
    end
    return out
end

local function usedItems(m)
    local out = {}
    for _, r in ipairs(m.rows) do out[#out + 1] = { used = r, text = r.name } end
    if #out == 0 then out[1] = { message = true, text = L["Used in no recipe"] } end
    return out
end

-- ── the cells ───────────────────────────────────────────────────────────────────────────────

local function sourceCells(item)
    local r = item.source
    if r.kind == "crafted" then
        return { r.known and "" or L["not learned"], "" }, { "text.muted", "text.body" }
    end
    local zone = r.zone or (r.src and NS.RecipeCard.ZoneOf(r.src)) or ""
    local chance = ""
    if type(r.price) == "number" then
        chance = NS.TreeCard.Coins(r.price)
    elseif r.chance then
        chance = NS.ReagentCard.Rate(r.chance) or ""
    end
    return { zone, chance }, { "text.muted", "text.body" }
end

local function usedCells(item)
    local r = item.used
    local status, token = L["Not learned"], "text.muted"
    if r.known then status, token = L["Known"], "sem.good" end
    local can = r.known and tostring(r.can or 0) or L["-"]
    return { tostring(r.uses or L["?"]), status, can }, { "text.body", token, "text.heading" }
end

-- ── the rows ────────────────────────────────────────────────────────────────────────────────

local function paintBandFill(tex)
    local r, g, b, a = NS.SkinColor("tc.headerBg")
    if r then tex:SetColorTexture(r, g, b, a or 1) end
end

local function wash(btn)
    local item = btn.item
    if not item or item.band or item.message then return NS.Skin.ListRow(btn, "normal") end
    NS.Skin.ListRow(btn, { stripe = (btn.plainIndex or 0) % 2 == 0, hover = btn.hover == true })
end

local enter, leave, click   -- forward: the row's scripts

local function buildRow(view, list, i)
    local b = CreateFrame("Button", nil, list.body)
    b:SetHeight(CL.ROW_H)
    b:SetPoint("TOPLEFT", list.body, "TOPLEFT", 0, -(i - 1) * CL.ROW_H)
    b:SetPoint("TOPRIGHT", list.body, "TOPRIGHT", 0, -(i - 1) * CL.ROW_H)
    b:RegisterForClicks("LeftButtonUp")
    b.bandBg = b:CreateTexture(nil, "BACKGROUND")
    b.bandBg:SetAllPoints(b)
    b.bandBg:Hide()
    NS.SkinPaint(b.bandBg, paintBandFill)
    b.chevron = b:CreateTexture(nil, "ARTWORK")
    b.chevron:SetSize(12, 12)
    b.chevron:SetPoint("LEFT", b, "LEFT", CL.PAD - 2, 0)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(CL.ICON, CL.ICON)
    b.icon:SetPoint("LEFT", b, "LEFT", CL.PAD, 0)
    b.plain = text(b, "GameFontHighlightSmall", "body")
    b.bandText = text(b, "GameFontNormal", "heading")
    b.msg = text(b, "GameFontHighlightSmall", "muted")
    b.count = text(b, "GameFontHighlightSmall", "muted", "RIGHT")
    b.count:SetPoint("RIGHT", b, "RIGHT", -CL.PAD, 0)
    b.cells = { text(b), text(b), text(b) }
    b:SetScript("OnClick", function(self, button) click(view, list, self, button) end)
    b:SetScript("OnEnter", function(self) enter(view, list, self) end)
    b:SetScript("OnLeave", function(self) leave(self) end)
    return b
end

-- The row's name string: the band's, the message's or the plain one, the others blanked.
local function useName(b, which, value, left, right)
    for _, key in ipairs({ "plain", "bandText", "msg" }) do
        local fs = b[key]
        fs:SetShown(key == which)
        if key ~= which then fs:SetText("") end
    end
    local fs = b[which]
    fs:ClearAllPoints()
    fs:SetPoint("LEFT", b, "LEFT", left, 0)
    fs:SetPoint("RIGHT", b, "RIGHT", -right, 0)
    fs:SetText(value or "")
    return fs
end

local function paintBand(view, b, item)
    b.bandBg:Show()
    b.chevron:SetTexture(NS.Icon((view.cardFolds and view.cardFolds[item.kind]) and "chevron-right" or "chevron-down"))
    b.chevron:Show()
    b.icon:Hide()
    useName(b, "bandText", item.text, CL.PAD + 14, CL.PAD + 40)
    b.count:SetText(tostring(item.count))
    b.count:Show()
    for _, fs in ipairs(b.cells) do fs:Hide() end
    return { tostring(item.count) }, {}
end

local function paintPlain(list, b, item)
    b.bandBg:Hide()
    b.chevron:Hide()
    b.count:Hide()
    if item.message then
        b.icon:Hide()
        useName(b, "msg", item.text, CL.PAD, CL.PAD)
        for _, fs in ipairs(b.cells) do fs:Hide() end
        return {}, {}
    end
    local cols = COLS[list.tab]
    local fixed = layCells(b, b.cells, cols)
    local cells, tokens
    if item.used then
        NS.SetIcon(b.icon, item.used.icon or NS.TreeModel.PLACEHOLDER_ICON)
        b.icon:Show()
        useName(b, "plain", item.text, CL.PAD + CL.ICON + 4, fixed + CL.PAD)
        cells, tokens = usedCells(item)
    else
        b.icon:Hide()
        useName(b, "plain", item.text, CL.PAD + CL.INDENT, fixed + CL.PAD)
        cells, tokens = sourceCells(item)
    end
    for i, fs in ipairs(b.cells) do
        if cells[i] then
            fs:SetText(cells[i])
            tint(fs, tokens[i])
        end
    end
    return cells, tokens
end

local function paintRow(view, list, b, item, plainIndex)
    b.item, b.plainIndex = item, plainIndex
    local cells, tokens
    if item.band then cells, tokens = paintBand(view, b, item) else cells, tokens = paintPlain(list, b, item) end
    wash(b)
    b:Show()
    -- a pooled row's hover flag can outlive the pointer (a scroll, a hidden list): the pointer decides
    if b:IsMouseOver() == true then enter(view, list, b) elseif b.hover then leave(b) end
    return { text = item.text, cells = cells, tokens = tokens, band = item.band == true, message = item.message == true,
             count = item.band and tostring(item.count) or nil, entry = item.source or item.used, button = b }
end

-- ── tooltips ────────────────────────────────────────────────────────────────────────────────

local function tipOpts(view) return { skin = addonName, group = view.tipGroup or view.frame } end

local function join(parts)
    local out
    for _, p in ipairs(parts) do
        if p and p ~= "" then out = out and L["%s · %s"]:format(out, p) or p end
    end
    return out
end

local GIVES = { drop = L["Drops %s"], node = L["Gathered from %s"] }
local OTHER = { skinning = L["Skinning gives %s"], container = L["Contains %s"] }

-- A vendor's price line, then its stock.
local function vendorLines(lines, r, itemName)
    local price = type(r.price) == "number" and NS.TreeCard.Coins(r.price)
    lines[#lines + 1] = price and L["Sells %s for %s"]:format(itemName, price) or L["Sells %s"]:format(itemName)
    local s = r.src or {}
    local stock = L["Unlimited stock"]
    if s.limited then stock = type(s.stock) == "number" and L["%d in stock"]:format(s.stock) or L["limited stock"] end
    lines[#lines + 1] = stock
end

-- What the source gives: its chance line, or its price and stock.
local function givesLines(lines, r, itemName)
    if r.kind == "vendor" then return vendorLines(lines, r, itemName) end
    if r.kind == "crafted" then
        if not r.known then lines[#lines + 1] = L["not learned"] end
        return
    end
    local fmt = GIVES[r.kind] or (r.src and OTHER[r.src.kind])
    if not fmt then return end
    local subject = r.kind == "node" and r.name or itemName
    local line = fmt:format(subject)
    local rate = NS.ReagentCard.Rate(r.chance)
    lines[#lines + 1] = rate and L["%s: %s"]:format(line, rate) or line
end

-- The nearest spot on this continent (NS.Waypoint:Pick), or nil; and whether Pick answered any spot.
local function spotOf(r)
    local W = NS.Waypoint
    local spot = r.src and W and type(W.Pick) == "function" and W:Pick(r.src) or nil
    return spot
end

local function spotLine(spot)
    if not spot or spot.far then return nil end
    local map = NS.Compat.MapName(spot.mapID) or L["Map %d"]:format(spot.mapID)
    return L["Nearest: %d, %d (%s)"]:format(math.floor(spot.x * 100 + 0.5), math.floor(spot.y * 100 + 0.5), map)
end

local function sourceTip(view, list, b, r)
    local Tip = tipLib()
    if not (Tip and type(Tip.ShowLines) == "function") then return end
    r.level, r.type = NS.ReagentCard.CreatureFacts(r.src)
    local lines = {}
    local facts = join({ r.type, r.level, r.zone or (r.src and NS.RecipeCard.ZoneOf(r.src)) })
    if facts then lines[#lines + 1] = { left = facts, token = "gtip.muted" } end
    local m = list.model.sources
    givesLines(lines, r, m.name or L["Unknown"])
    local spot = spotOf(r)
    local near = spotLine(spot)
    if near then lines[#lines + 1] = near end
    if NS.TreeNav.Live(view) then
        lines[#lines + 1] = { left = spot and L["Click: waypoint · Shift-click: link"] or L["Shift-click: link"],
                              token = "gtip.muted", wrap = false }
    end
    b.tipOn = true
    Tip.ShowLines(b, r.name, lines, "body", tipOpts(view))
end

local function usedLines(view, list, r)
    local status = { left = L["Not learned"], token = "gtip.muted" }
    if r.known then status = { left = L["Known · you can make %d"]:format(r.can or 0), token = "sem.good" } end
    local lines = { status, { left = L["Uses %s %s"]:format(tostring(r.uses or L["?"]), list.model.sources.name or L["Unknown"]),
                              token = "gtip.title" } }
    if NS.TreeNav.Live(view) then
        lines[3] = { left = L["Click: open it in the tree · Shift-click: link"], token = "gtip.muted", wrap = false }
    end
    return lines
end

local function usedTip(view, list, b, r)
    local lines = usedLines(view, list, r)
    b.tipOn = true
    if r.madeID then
        NS.Tooltip.ShowItem(b, r.madeID, function() return lines end, view.tipGroup or view.frame)
        return
    end
    local Tip = tipLib()
    if Tip and type(Tip.ShowLines) == "function" then Tip.ShowLines(b, r.name, lines, "body", tipOpts(view)) end
end

enter = function(view, list, b)
    b.hover = true
    wash(b)
    local item = b.item
    if not item then return end
    if item.source then return sourceTip(view, list, b, item.source) end
    if item.used then return usedTip(view, list, b, item.used) end
end

leave = function(b)
    b.hover, b.tipOn = false, false
    wash(b)
    NS.Tooltip.HideItem(b)
end

-- ── clicks ──────────────────────────────────────────────────────────────────────────────────

local function sourceClick(list, r, shift)
    if shift then return NS.TreeNav.LinkItem(list.model.sources.itemID) end
    if spotOf(r) then return NS.Waypoint:To(r.src) end
    return false
end

local function usedClick(r, shift)
    if shift then return r.madeID ~= nil and NS.TreeNav.LinkItem(r.madeID) end
    return NS.RecipeTree.PinRecipe(r.recipeID)
end

click = function(view, list, b)
    local item = b.item
    if not item or item.message then return end
    if item.band then
        view.cardFolds = view.cardFolds or {}
        view.cardFolds[item.kind] = not view.cardFolds[item.kind]
        return view:PaintDetail()
    end
    if not NS.TreeNav.Live(view) then return end
    local _, shift = NS.Compat.Modifiers()
    if item.source then return sourceClick(list, item.source, shift) end
    if item.used then return usedClick(item.used, shift) end
end

-- ── the frame ───────────────────────────────────────────────────────────────────────────────

local function paintUnderline(tex)
    local r, g, b, a = NS.SkinColor("tc.tabLine")
    if r then tex:SetColorTexture(r, g, b, a or 1) end
end

local TAB_TIPS = {
    sources = L["Where to get this reagent: creatures that drop it, vendors that sell it, nodes, and recipes that make it."],
    usedIn = L["The recipes that use this reagent, whether you know them and how many you can make."],
}

local function buildTab(view, list, key, x, label)
    local tab = CreateFrame("Button", nil, list)
    tab:SetSize(CL.TAB_W, CL.TAB_H)
    tab:SetPoint("TOPLEFT", list, "TOPLEFT", x, 0)
    tab.label = text(tab, "GameFontNormalSmall", nil)
    tab.label:SetPoint("LEFT", tab, "LEFT", 10, 0)
    tab.label:SetText(label)
    tab.count = text(tab, "GameFontHighlightSmall", "muted")
    tab.count:SetPoint("LEFT", tab.label, "RIGHT", 4, 0)
    NS.Skin.Tab(tab, { text = tab.label, selected = false })
    if not NS.Skin.IsEnabled() then
        tab.underline = tab:CreateTexture(nil, "ARTWORK")
        tab.underline:SetHeight(2)
        tab.underline:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 6, 0)
        tab.underline:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -6, 0)
        NS.SkinPaint(tab.underline, paintUnderline)
    end
    tab:SetScript("OnClick", function() NS.TreeCard.SetTab(view, key) end)
    -- round 5d: what the tab lists, on hover
    tab:SetScript("OnEnter", function(self)
        local Tip = tipLib()
        if Tip and type(Tip.ShowLines) == "function" then
            Tip.ShowLines(self, label, { TAB_TIPS[key] }, "body", tipOpts(view))
        end
    end)
    tab:SetScript("OnLeave", function(self) NS.Tooltip.HideItem(self) end)
    return tab
end

local function paintHairline(tex)
    local r, g, b, a = NS.SkinColor("tc.paneHairline")
    if r then tex:SetColorTexture(r, g, b, a or 1) end
end

local function buildHeader(list)
    local h = CreateFrame("Frame", nil, list)
    h:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -(CL.TAB_H + 2))
    h:SetPoint("TOPRIGHT", list, "TOPRIGHT", -(CL.SCROLL_W + CL.SCROLL_GAP), -(CL.TAB_H + 2))
    h:SetHeight(CL.HEAD_H)
    list.header = h
    list.headTexts = { text(h), text(h), text(h), text(h) }
    NS.Skin.SortHeaderBar(h, { texts = list.headTexts })
end

local function buildFoot(list)
    list.footLine = list:CreateTexture(nil, "BORDER")
    list.footLine:SetHeight(1)
    list.footLine:SetPoint("BOTTOMLEFT", list, "BOTTOMLEFT", 0, CL.FOOT_H)
    list.footLine:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT", 0, CL.FOOT_H)
    NS.SkinPaint(list.footLine, paintHairline)
    list.foot = text(list, "GameFontHighlightSmall", "muted")
    list.foot:SetPoint("BOTTOMLEFT", list, "BOTTOMLEFT", CL.PAD, 3)
    list.foot:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT", -CL.PAD, 3)
end

-- ── the scroll bar (round 5d, the owner: "add a scrollbar (always show)") ──────────────────

local function fill(token)
    return function(tex)
        local r, g, b, a = NS.SkinColor(token)
        if r then tex:SetColorTexture(r, g, b, a or 1) end
    end
end

--- Scroll `view`'s list to `frac` of the way down (0 the top, 1 the last rows), in whole rows, and
--- repaint, only when the offset moves (a held drag calls this every frame).
function TCL.ScrollTo(view, list, frac)
    local maxOff = math.max(0, (list.total or 0) - (list.fit or 0))
    frac = math.max(0, math.min(1, tonumber(frac) or 0))
    local off = math.floor(frac * maxOff + 0.5)
    if off == view.cardScroll then return end
    view.cardScroll = off
    view:PaintDetail()
end

-- The cursor's place down the bar, 0 at its top and 1 at its bottom (nil unreadable).
local function cursorFrac(sb)
    local top, bottom = tonumber(sb:GetTop()), tonumber(sb:GetBottom())
    if not (top and bottom and top > bottom and type(GetCursorPosition) == "function") then return nil end
    local _, y = GetCursorPosition()
    local scale = tonumber(sb:GetEffectiveScale()) or 1
    y = (tonumber(y) or 0) / (scale > 0 and scale or 1)
    return (top - y) / (top - bottom)
end

-- The bar right of the rows, shown always: a corridor and a thumb (tc.scrollTrack, tc.scrollThumb).
-- A press on it jumps there and a drag follows the pointer; the wheel scrolls as on the rows.
local function buildScroll(view, list)
    local sb = CreateFrame("Frame", nil, list)
    sb:SetWidth(CL.SCROLL_W)
    sb:SetPoint("TOPLEFT", list.body, "TOPRIGHT", CL.SCROLL_GAP, 0)
    sb:SetPoint("BOTTOMLEFT", list.body, "BOTTOMRIGHT", CL.SCROLL_GAP, 0)
    sb.track = sb:CreateTexture(nil, "BACKGROUND")
    sb.track:SetAllPoints(sb)
    NS.SkinPaint(sb.track, fill("tc.scrollTrack"))
    sb.thumb = sb:CreateTexture(nil, "ARTWORK")
    sb.thumb:SetPoint("LEFT", sb, "LEFT", 0, 0)
    sb.thumb:SetPoint("RIGHT", sb, "RIGHT", 0, 0)
    NS.SkinPaint(sb.thumb, fill("tc.scrollThumb"))
    sb:EnableMouse(true)
    sb:EnableMouseWheel(true)
    local function follow()
        local f = cursorFrac(sb)
        if f then TCL.ScrollTo(view, list, f) end
    end
    sb:SetScript("OnMouseDown", function(self)
        follow()
        self:SetScript("OnUpdate", follow)
    end)
    sb:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)
    sb:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
    sb:SetScript("OnMouseWheel", function(_, delta)
        view.cardScroll = math.max(0, (view.cardScroll or 0) - (tonumber(delta) or 0))
        view:PaintDetail()
    end)
    list.scroll = sb
end

--- The scroll bar's thumb as painted: { frac = its share of the bar (1 while every row fits),
--- pos = how far down, 0 at the top and 1 at the end }.
--- @return table
function TCL.Thumb(list)
    local total, fit = list.total or 0, list.fit or 0
    local maxOff = math.max(0, total - fit)
    local frac = total > 0 and math.min(1, fit / total) or 1
    return { frac = frac, pos = maxOff > 0 and math.min(1, (list.offset or 0) / maxOff) or 0 }
end

-- Size and place the thumb for the painted scroll.
local function paintScroll(list)
    local sb = list.scroll
    local th = TCL.Thumb(list)
    local h = tonumber(sb:GetHeight()) or 0
    local thumbH = math.max(math.min(CL.THUMB_MIN, h), h * th.frac)
    sb.thumb:SetHeight(math.max(1, thumbH))
    sb.thumb:ClearAllPoints()
    sb.thumb:SetPoint("TOPLEFT", sb, "TOPLEFT", 0, -(h - thumbH) * th.pos)
    sb.thumb:SetPoint("TOPRIGHT", sb, "TOPRIGHT", 0, -(h - thumbH) * th.pos)
    sb:Show()
end

--- The list for `view`'s card pane `pane` (built once per view, under the icon header).
--- @return table list
function TCL.Create(view, pane)
    local list = CreateFrame("Frame", nil, pane)
    list:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, -NS.TreeCard.HeadInset(view))
    list:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", 0, 0)
    list.rows, list.shown = {}, {}
    list.tabs = { sources = buildTab(view, list, "sources", 0, L["Sources"]),
                  usedIn = buildTab(view, list, "usedIn", CL.TAB_W + 2, L["Used in"]) }
    buildHeader(list)
    list.body = CreateFrame("Frame", nil, list)
    list.body:SetPoint("TOPLEFT", list.header, "BOTTOMLEFT", 0, 0)
    list.body:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT", -(CL.SCROLL_W + CL.SCROLL_GAP), CL.FOOT_H + 1)
    list.body:EnableMouseWheel(true)
    list.body:SetScript("OnMouseWheel", function(_, delta)
        view.cardScroll = math.max(0, (view.cardScroll or 0) - (tonumber(delta) or 0))
        view:PaintDetail()
    end)
    buildFoot(list)
    buildScroll(view, list)
    return list
end

-- How many rows fit the pane under the header, the tabs, the column header and the footer.
local function rowsFit(view)
    local h = tonumber(view.srcPane:GetHeight()) or 0
    local space = h - NS.TreeCard.HeadInset(view) - CL.TAB_H - 2 - CL.HEAD_H - CL.FOOT_H - 1
    return math.max(CL.ROWS_MIN, math.floor(space / CL.ROW_H))
end

local function paintTabs(list, model, tab)
    for key, t in pairs(list.tabs) do
        local m = key == "sources" and model.sources or model.usedIn
        t.count:SetText(tostring(m.count or 0))
        local on = key == tab
        if t.selected ~= on then
            t.selected = on
            NS.Skin.SetTabSelection(t, on)
        end
        if t.underline then t.underline:SetShown(on) end
    end
end

local function paintHeader(list, tab)
    local cols = COLS[tab]
    local first = list.headTexts[1]
    local fixed = layCells(list.header, { list.headTexts[2], list.headTexts[3], list.headTexts[4] }, cols)
    first:ClearAllPoints()
    first:SetPoint("LEFT", list.header, "LEFT", CL.PAD, 0)
    first:SetPoint("RIGHT", list.header, "RIGHT", -(fixed + CL.PAD), 0)
    first:SetText(cols.title)
    first:Show()
    for i, col in ipairs(cols) do list.headTexts[i + 1]:SetText(col.title) end
end

-- The Sources hint as the rows can answer it: a waypoint while some row has a place (a source record
-- that is not a recipe; Pick is asked on the click, not here), the link alone over crafted rows, and
-- nothing under a message alone.
local function sourcesHint(m)
    local any = false
    for _, band in ipairs(m.bands) do
        for _, r in ipairs(band.rows) do
            if r.src and r.kind ~= "crafted" then return L["Click a source for a waypoint · Shift-click to link"] end
            any = true
        end
    end
    return any and L["Shift-click a source to link"] or ""
end

local function footText(view, model, tab)
    if view.static then return "" end
    if tab == "sources" then return sourcesHint(model.sources) end
    local m = model.usedIn
    local fmt = m.count == 1 and L["Used in %d recipe · %d known · click one to open it"]
        or L["Used in %d recipes · %d known · click one to open it"]
    return fmt:format(m.count, m.known)
end

-- The items' plain-row numbers (bands and messages take none), for the stripe.
local function plainIndexes(items)
    local out, n = {}, 0
    for i, item in ipairs(items) do
        if not (item.band or item.message) then n = n + 1 end
        out[i] = n
    end
    return out
end

--- Paint `model` ({ sources = NS.ReagentCard.Sources' shape, usedIn = UsedIn's }) on `tab`
--- ("sources" | "usedIn") into `list`, from the view's list scroll.
function TCL.Paint(view, list, model, tab)
    list.model, list.tab = model, tab
    paintTabs(list, model, tab)
    paintHeader(list, tab)
    local items = tab == "usedIn" and usedItems(model.usedIn) or sourceItems(view, model.sources)
    local fit = rowsFit(view)
    view.cardScroll = math.max(0, math.min(view.cardScroll or 0, #items - fit))
    list.total, list.fit, list.offset = #items, fit, view.cardScroll
    local idx = plainIndexes(items)
    list.shown = {}
    for i = 1, math.max(fit, #list.rows) do
        local at = view.cardScroll + i
        local item = i <= fit and items[at]
        if item then
            list.rows[i] = list.rows[i] or buildRow(view, list, i)
            list.shown[#list.shown + 1] = paintRow(view, list, list.rows[i], item, idx[at])
        elseif list.rows[i] then
            local b = list.rows[i]
            if b.hover or b.tipOn then leave(b) end
            b.item = nil
            b:Hide()
        end
    end
    list.foot:SetText(footText(view, model, tab))
    paintScroll(list)
end

--- The rows on screen, in order: { text, cells, tokens, band, message, count, entry, button }.
--- @return table
function TCL.Rows(list) return list and list.shown or {} end

--- The two tab buttons, each with `.label` and `.count`.
--- @return table { sources = button, usedIn = button }
function TCL.Tabs(list) return list.tabs end

--- The view's list scroll, in rows.
--- @return number
function TCL.Offset(view) return view.cardScroll or 0 end
