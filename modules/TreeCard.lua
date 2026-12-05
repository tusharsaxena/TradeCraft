local addonName, NS = ...
-- modules/TreeCard.lua — NS.TreeCard, the Recipe tree's right pane (v0.2.0's M5; the window redo's
-- R2 lays it out as ItemTree's tooltip, spec decision 5): the host's detail painter
-- (modules/RecipeTree.lua hands NS.TreeView `detail = NS.TreeCard.Paint`). It follows the selected
-- row: the recipe row (the root) draws the recipe card, any other row the reagent card. The models
-- are modules/RecipeCard.lua's; this file lays them out as lines of NS.TreeView's line list.
--
-- THE HEADER (round 3 R1, ItemTree's): a fixed frame C.CARD.HEAD_H high at the top of the pane
-- (NS.TreeCard.Head), not part of the scrolling line list: a C.CARD.ICON px icon edged by
-- S.IconBorder, then right of it the name (a size up, in the `heading` token) and up to two muted
-- sub-lines (Card.HeadLines). The line list paints under it (NS.TreeView.PaintLines' top inset), so
-- the skill bar runs the pane's full width under the icon and the name. Round 4: the icon shows the
-- item's game tooltip under the pointer (`hd.iconHit`, NS.Tooltip.ShowItem: the crafted item, or the
-- reagent; an enchant's recipe, which makes no item, the Ka0s line tooltip under its name).
--
-- THE LAYOUT under the header (round 4, the owner's "the same header and alternating row pattern" as
-- the card list): sections, each opening with a head band C.CARD.BAND_H high, in `tc.headerBg` as the
-- card list's and the tree's bands, its title in `heading` (GameFontNormal), C.CARD.SECTION_GAP px
-- under the line above. A section's rows (a gathered reagent, a cost row and the totals) are
-- C.CARD.ROW_H high and striped as the card list's rows (the skin's list stripe on every other row of
-- the section, the first plain); the Skill range note, the skill bar, the Use text and the caption
-- take no stripe. Every line keeps C.CARD.PAD px clear at both ends. Body lines are GameFontHighlight;
-- a line may carry a right-aligned value and a small muted note just before it, so a long name is
-- cut before either.
--
-- THE RECIPE CARD: the header's icon is the crafted item's (an enchant's, which makes no item, the
-- recipe spell's, Compat.SpellIcon), its name the recipe's, its sub-line "Craft now: N · after
-- sub-crafts: +N". Then Skill ("Skill range starts at
-- N", muted, left out when the orange start is no real learn rank, NS.RecipeCard.SkillBar's `open`;
-- then the skill bar, modules/TreeCardBar.lua), only with thresholds in order and a skill;
-- Skill-up chance (the head with the value at the right in its band's token, NS.RecipeCard.BandOf);
-- Use (the Use text, word-wrapped onto as many lines as it needs, C.CARD.WRAP characters each: the
-- pane's lines never wrap); Gathered (each gathered reagent's name, and where it comes from at the
-- right, small and muted, NS.RecipeCard.Gathered); Cost (each reagent as "name ×n", or the name alone
-- for one, its price source as the note (vendor, or Auctionator) and
-- its price at the right in coins, NS.TreeCard.Coins; then Reagents, the total, marked partial while
-- a reagent is unpriced, Vendor sell price and Auction price (the value net of the house's cut),
-- those three in `heading`, each sale with its profit after the value, a loss in `sem.danger`, and a
-- muted caption under them saying what the profit is: per skill-up, per craft without a chance, per
-- craft with "no skill-ups" at or above gray, or "N reagents have no price" while partial).
--
-- THE REAGENT CARD: the header's icon is the node's, its name the reagent's, its first sub-line
-- "<kind> · held N · needed N" (the kind as the row's Source column words it), its second the row's
-- note ("Made by X", "not learned", the yield, "made from itself", "deeper sub-recipes not shown",
-- "No recipe data": v0.2.0's gray row text, which the window redo's decision 3 took off the row) when
-- it has one. Under the header (round 3 R3, spec decision 6) two tabs, Sources and Used in, each a
-- list (modules/TreeCardList.lua over modules/ReagentCard.lua's models, built with the header):
-- Sources is the tab on each new reagent (NS.TreeView's Select clears `view.cardTab`), a rebuild of
-- the same reagent and a fold of the pane keep it, and Card.SetTab moves it. A build reads the Used in
-- counts alone (NS.ReagentCard.UsedInCount); its rows are built when the Used in tab first paints. The recipe card has no
-- tabs: the list hides on it. The Recipe tree's mat view root (a mat alone, NS.RecipeTree.ShowUsedIn)
-- is a reagent card too, its sub-line "<kind> · held N".
--
-- LINES (and the header's) are built once per rebuild and selection (the view drops `srcCache` on both), and again after
-- a skin switch (a loss carries its color as an escape; the pane is registered with NS.SkinPaint).
-- Late data repaints: the items the card waits on go to the view (NS.TreeView.WaitForItems, its
-- ITEM_DATA_LOAD_RESULT path), and a Use spell still loading is waited on through Compat.OnSpellLoad,
-- ONCE A SESSION per spell (a spell that loads with an empty description is never waited on again).
-- Its callback queues the repaint for the next frame (NS.TreeView.QueueDetail) and only while the same
-- row is selected: the client runs the callback at once for a cached spell, and a repaint from inside
-- it would rebuild the card, which would wait again, without end.
--
-- In test mode (a static view) the recipe card is NS.TestMode.CardSample() and a reagent card reads
-- the sample node and NS.TestMode.ReagentLists() alone: nothing live is read.

NS.TreeCard = NS.TreeCard or {}
local Card = NS.TreeCard
local L, C = NS.L, NS.Constants
local RC = NS.RecipeCard

-- ── formatting ──────────────────────────────────────────────────────────────────────────────

--- `copper` as the game draws money, with its coin icons (Compat.CoinText; the plain "1g 2s 3c"
--- without it), whole coppers, a loss carrying its sign.
--- @param copper number
--- @return string
function Card.Coins(copper)
    local v = tonumber(copper) or 0
    local n = math.floor(math.abs(v) + 0.5)
    local text = NS.Compat.CoinText(n) or NS.Format.Money(n)
    if v < 0 and n > 0 then return L["-%s"]:format(text) end
    return text
end

-- `text` in the color of `token` (an inline escape; the token as the skin draws it now). LibKa0s
-- publishes no escape helper (W.Escape is IconBrowser's internal seam, not a member), so this builds
-- its own. Baked into the cached lines, so a skin switch rebuilds them (repaintOnSkin).
local function tint(token, text)
    local r, g, b = NS.SkinColor(token)
    if not r then return tostring(text) end
    local function hex(x) return math.floor(math.max(0, math.min(1, x)) * 255 + 0.5) end
    return ("|cff%02x%02x%02x%s|r"):format(hex(r), hex(g), hex(b), tostring(text))
end

local function itemName(id) return NS.Compat.ItemName(id) or L["Loading item %d"]:format(id) end

-- A line: `text` with `extra`'s fields, in the body font unless it says.
local function add(out, text, extra)
    local e = extra or {}
    e.text = text
    e.font = e.font or "normal"
    out[#out + 1] = e
    return e
end

-- A section's head: a band (C.CARD.BAND_H, tc.headerBg) in `heading`, the head font, C.CARD.SECTION_GAP
-- px above it.
local function head(out, text, extra)
    local e = extra or {}
    e.head, e.role, e.font, e.gap, e.band, e.h = true, "heading", "head", C.CARD.SECTION_GAP, true, C.CARD.BAND_H
    return add(out, text, e)
end

-- A section's row: C.CARD.ROW_H high, striped by its place in the section (stripes, below).
local function row(out, text, extra)
    local e = extra or {}
    e.row, e.h = true, C.CARD.ROW_H
    return add(out, text, e)
end

-- Stripe every other row of each section (the first plain, as the card list's), and pad every line.
local function stripes(out)
    local n = 0
    for _, e in ipairs(out) do
        e.pad = C.CARD.PAD
        if e.head then n = 0 end
        if e.row then
            n = n + 1
            e.stripe = n % 2 == 0
        end
    end
    return out
end

-- `text` word-wrapped into lines of at most `width` characters (a longer word stands alone), its line
-- breaks folded into spaces.
local function wrap(text, width)
    local lines, cur = {}, nil
    for word in text:gsub("[\r\n]+", " "):gmatch("%S+") do
        if cur and #cur + 1 + #word > width then
            lines[#lines + 1] = cur
            cur = word
        else
            cur = cur and (cur .. " " .. word) or word
        end
    end
    lines[#lines + 1] = cur
    return lines
end

-- The price source's word: Auctionator for an auction price (the only auction source, modules/Prices.lua).
local function sourceWord(source) return source == "auction" and L["Auctionator"] or L["vendor"] end

-- ── the recipe card ─────────────────────────────────────────────────────────────────────────

local function skillLines(out, card)
    local t, skill = card.thresholds, card.skill
    local bar = t and skill and RC.SkillBar(t, skill)
    if bar then
        head(out, L["Skill"])
        if not bar.open then add(out, L["Skill range starts at %d"]:format(t.orange), { role = "muted" }) end
        add(out, "", { bar = bar, h = C.CARD.BAR_LINE_H })
    end
    if card.chance then
        head(out, L["Skill-up chance"], { right = L["%d%%"]:format(math.floor(card.chance * 100 + 0.5)),
                                          rightRole = RC.BAND_TOKEN[RC.BandOf(skill, t)] })
    end
end

local function useLines(out, text)
    head(out, L["Use"])
    for _, part in ipairs(wrap(text, C.CARD.WRAP)) do add(out, part) end
end

local function gatheredLines(out, sources)
    if #sources == 0 then return end
    head(out, L["Gathered"])
    for _, s in ipairs(sources) do row(out, s.name, { right = s.where, rightRole = "muted", rightFont = "small", src = s.src }) end
end

local function costRow(out, r)
    local name = r.name or itemName(r.itemID)   -- r.name: test mode's sample
    if r.count ~= 1 then name = L["%s ×%d"]:format(name, r.count) end
    if not r.unit then return row(out, name, { right = L["no price"], rightRole = "muted" }) end
    row(out, name, { note = sourceWord(r.source), right = Card.Coins(r.total) })
end

-- The profit shown after a sale's value: per skill-up with a chance, else per craft; none while partial.
local function profitOf(card, o)
    if card.costs.partial then return nil end
    if card.chance and card.chance > 0 then return o.perSkillUp end
    return o.profit
end

local function saleText(card, o)
    local value = Card.Coins(o.value)
    local profit = profitOf(card, o)
    if not profit then return value end
    local p = Card.Coins(profit)
    if profit < 0 then p = tint("sem.danger", p) end
    return L["%s  %s"]:format(value, p)
end

-- What the profit figures are (see the header).
local function caption(card)
    local k = card.costs
    if k.partial then
        local fmt = k.unpriced == 1 and L["Profit: %d reagent has no price"] or L["Profit: %d reagents have no price"]
        return fmt:format(k.unpriced)
    end
    if card.chance == nil then return L["profit per craft"] end
    if card.chance <= 0 then return L["%s · %s"]:format(L["profit per craft"], L["no skill-ups"]) end
    return L["profit per skill-up"]
end

local function costLines(out, card)
    local k = card.costs
    head(out, L["Cost"])
    for _, r in ipairs(k.rows) do costRow(out, r) end
    local total = Card.Coins(k.total)
    row(out, L["Reagents"], { role = "heading", right = k.partial and L["%s (partial)"]:format(total) or total })
    if not card.made then return end
    row(out, L["Vendor sell price"], { role = "heading", right = k.sell and saleText(card, k.sell) or L["no price"],
                                       rightRole = not k.sell and "muted" or nil })
    row(out, L["Auction price"], { role = "heading",
                                   right = k.auction and saleText(card, k.auction) or L["No auction data"],
                                   rightRole = not k.auction and "muted" or nil })
    if k.sell or k.auction then add(out, "", { right = caption(card), rightRole = "muted", rightFont = "small" }) end
end

--- The recipe card's lines for `card` (NS.RecipeCard.Recipe's answer, or test mode's sample), under
--- the header (its name and craft counts are the header's, recipeHead).
--- @return table lines
function Card.RecipeLines(card)
    local out = {}
    skillLines(out, card)
    if card.useText then useLines(out, card.useText) end
    gatheredLines(out, card.sources)
    costLines(out, card)
    return stripes(out)
end

-- ── the header ──────────────────────────────────────────────────────────────────────────────

local function isRecipeRow(node)
    return node.depth == -1 and node.recipeID ~= nil and not node.usedIn
end

-- The recipe card's header: the crafted item's icon (the recipe spell's for an enchant), the name, the
-- craft counts.
local function recipeHead(node, card)
    local icon = node.icon
    if not node.itemID then icon = NS.Compat.SpellIcon(node.recipeID) or icon end
    return { icon = icon or NS.TreeModel.PLACEHOLDER_ICON, title = card.name or node.name or L["Unknown"],
             itemID = node.itemID,
             L["Craft now: %d · after sub-crafts: +%d"]:format(card.craftNow or 0, card.afterSub or 0) }
end

-- A reagent card's header: the node's icon and name, "<kind> · held N · needed N", then the row's
-- note when it has one. `have` and `need` are the card's (the sample node's own in test mode).
local function reagentHead(node, name, have, need)
    local word = NS.TreeRows.KindText(node)
    local sub = node.mat and L["%s · held %d"]:format(word, have or 0)
        or L["%s · held %d · needed %d"]:format(word, have or 0, need or 0)
    local hd = { icon = node.icon or NS.TreeModel.PLACEHOLDER_ICON, title = name or node.name or L["Unknown"],
                 itemID = node.itemID, sub }
    if node.note and node.note ~= "" then hd[2] = node.note end
    return hd
end

-- ── painting ────────────────────────────────────────────────────────────────────────────────

-- The Use spells already waited on this session (see the header): one wait per spell, ever.
local waited = {}

-- Repaint the pane next frame once `spellID`'s data has loaded, while `node`'s row is still selected.
local function waitSpell(view, node, spellID)
    if waited[spellID] then return end
    waited[spellID] = true
    local key = node.key
    NS.Compat.OnSpellLoad(spellID, function()
        local cur = view:SelectedNode()
        if NS.IsStoodDown() or not view:IsOpen() or not cur or cur.key ~= key then return end
        NS.TreeView.QueueDetail(view)
    end)
end

-- The card's lines, its header and, for a reagent, its lists' models for `node` (nil and no header
-- with no node). In test mode the recipe card is the sample's and a reagent card reads the sample node
-- and the sample lists, nothing live.
local function build(view, node)
    if not node then return {}, nil end
    if view.static then
        if isRecipeRow(node) then
            local card = NS.TestMode.CardSample()
            return Card.RecipeLines(card), recipeHead(node, card)
        end
        return {}, reagentHead(node, node.name, node.have, node.need), NS.TestMode.ReagentLists()
    end
    if not isRecipeRow(node) then
        local card = RC.Reagent(node)
        local model = { sources = NS.ReagentCard.Sources(node), usedIn = NS.ReagentCard.UsedInCount(node.itemID) }
        return {}, reagentHead(node, card.name, card.have, card.need), model
    end
    local card = NS.RecipeCard.Recipe(node.recipeID)
    NS.TreeView.WaitForItems(view, card.waiting)
    if card.useSpell then waitSpell(view, node, card.useSpell) end
    return Card.RecipeLines(card), recipeHead(node, card)
end

local function subLine(hd)
    local fs = hd:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    NS.Skin.Text(fs, "muted")
    return fs
end

-- The icon's tooltip (round 4): the item's game tooltip, or the Ka0s line tooltip under the title with
-- no item (an enchant's recipe).
local function iconEnter(view, hit)
    local lines = view.cardHeadLines
    if not lines then return end
    local group = view.tipGroup or view.frame
    if type(lines.itemID) == "number" then return NS.Tooltip.ShowItem(hit, lines.itemID, nil, group) end
    local Tip = LibStub and LibStub("LibKa0s-Tooltip-1.0", true)
    if Tip and type(Tip.ShowLines) == "function" then
        Tip.ShowLines(hit, lines.title or "", {}, "body", { skin = addonName, group = group })
    end
end

-- The header frame (built on first need): the icon at the left, the name right of it, the two
-- sub-lines under the name, each one line, cut at the pane's right edge. The name's top is set on each
-- paint (centerHead), so the text block sits centered on the icon.
local function buildHead(view, pane)
    local CARD = C.CARD
    local hd = CreateFrame("Frame", nil, pane)
    hd:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, 0)
    hd:SetPoint("TOPRIGHT", pane, "TOPRIGHT", 0, 0)
    hd:SetHeight(CARD.HEAD_H)
    hd.icon = hd:CreateTexture(nil, "ARTWORK")
    hd.icon:SetSize(CARD.ICON, CARD.ICON)
    hd.icon:SetPoint("LEFT", hd, "LEFT", 1, 0)
    NS.Skin.IconBorder(hd.icon)
    hd.iconHit = CreateFrame("Frame", nil, hd)
    hd.iconHit:SetAllPoints(hd.icon)
    hd.iconHit:EnableMouse(true)
    hd.iconHit:SetScript("OnEnter", function(self) iconEnter(view, self) end)
    hd.iconHit:SetScript("OnLeave", function(self) NS.Tooltip.HideItem(self) end)
    hd.title = hd:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    hd.title:SetJustifyH("LEFT")
    hd.title:SetWordWrap(false)
    NS.Skin.Text(hd.title, "heading")
    hd.sub = { subLine(hd), subLine(hd) }
    hd.sub[1]:SetPoint("TOPLEFT", hd.title, "BOTTOMLEFT", 0, -CARD.HEAD_SUB_GAP)
    hd.sub[1]:SetPoint("RIGHT", hd, "RIGHT", 0, 0)
    hd.sub[2]:SetPoint("TOPLEFT", hd.sub[1], "BOTTOMLEFT", 0, -CARD.HEAD_SUB_GAP)
    hd.sub[2]:SetPoint("RIGHT", hd, "RIGHT", 0, 0)
    return hd
end

-- A header string's height: the client's measure, else `fallback` (a string not measured yet).
local function heightOf(fs, fallback)
    local h = tonumber(fs:GetStringHeight()) or 0
    return h > 0 and h or fallback
end

-- Put the name's top where the name and its shown sub-lines, as one block, sit centered on the icon
-- (the mockup's and ItemTree's header): one sub-line sits lower than two.
local function centerHead(hd)
    local CARD = C.CARD
    local block = heightOf(hd.title, CARD.HEAD_TITLE_H)
    for _, fs in ipairs(hd.sub) do
        if fs:IsShown() then block = block + CARD.HEAD_SUB_GAP + heightOf(fs, CARD.HEAD_SUB_H) end
    end
    local y = -math.floor(math.max(0, CARD.ICON - block) / 2 + 0.5)
    hd.title:ClearAllPoints()
    hd.title:SetPoint("TOPLEFT", hd.icon, "TOPRIGHT", CARD.ICON_GAP, y)
    hd.title:SetPoint("RIGHT", hd, "RIGHT", 0, 0)
end

-- Show `lines` (Card.HeadLines' shape, with its icon) in the header, or hide it with none. Answers the
-- top inset the line list paints under.
local function paintHead(view, pane, lines)
    if not lines then
        if view.cardHead then view.cardHead:Hide() end
        return 0
    end
    view.cardHead = view.cardHead or buildHead(view, pane)
    local hd = view.cardHead
    hd.icon:SetTexture(lines.icon)
    hd.title:SetText(lines.title or "")
    for i, fs in ipairs(hd.sub) do
        fs:SetText(lines[i] or "")
        fs:SetShown(lines[i] ~= nil)
    end
    centerHead(hd)
    hd:Show()
    return C.CARD.HEAD_H
end

-- Lay the skill bar over the line that holds it (built on first need), or hide it when no such line
-- is on screen.
local function placeBar(view, pane)
    local holder
    for _, b in ipairs(view:LineButtons()) do
        if b.entry and b.entry.bar then holder = b end
    end
    if not holder then
        if view.cardBar then view.cardBar:Hide() end
        return
    end
    view.cardBar = view.cardBar or NS.TreeCardBar.Create(pane)
    local bar = view.cardBar
    local top = -(C.CARD.OUTER + C.CARD.TRI_H + 1)   -- the needle's caret inside the line
    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", holder, "TOPLEFT", C.CARD.PAD, top)
    bar:SetPoint("TOPRIGHT", holder, "TOPRIGHT", -C.CARD.PAD, top)
    NS.TreeCardBar.Set(bar, holder.entry.bar)
    bar:Show()
end

-- Paint the reagent card's tabbed list (built on first need) under the header, or hide it on the
-- recipe card.
local function paintList(view, pane)
    if not view.cardModel then
        if view.cardList then view.cardList:Hide() end
        return
    end
    view.cardList = view.cardList or NS.TreeCardList.Create(view, pane)
    view.cardList:Show()
    local tab, model = view.cardTab or "sources", view.cardModel
    -- the Used in rows are a used-in tree: built when that tab paints, once per card build
    if tab == "usedIn" and not model.usedIn.rows then model.usedIn = NS.ReagentCard.UsedIn(model.usedIn.itemID) end
    NS.TreeCardList.Paint(view, view.cardList, model, tab)
end

-- Register the pane with NS.SkinPaint once: a skin switch drops the cached lines (a loss's escape is
-- the old skin's) and repaints the pane while it is open. NS.SkinPaint runs the paint at
-- once; that first run is skipped (the caller is painting already).
local function repaintOnSkin(view, pane)
    if view.cardSkinned then return end
    view.cardSkinned = true
    local first = true
    NS.SkinPaint(pane, function()
        if first then first = false return end
        if NS.IsStoodDown() or not view:IsOpen() then return end
        view.srcCache = nil
        view:PaintDetail()
    end)
end

--- The detail painter: `node`'s card (the selected row, the root when none) into `pane`.
--- @param view table a NS.TreeView view
--- @param pane table its detail pane
--- @param node table|nil
function Card.Paint(view, pane, node)
    if not view.srcCache then view.srcCache, view.cardHeadLines, view.cardModel = build(view, node) end
    NS.TreeView.PaintLines(view, view.srcCache, paintHead(view, pane, view.cardHeadLines))
    placeBar(view, pane)
    paintList(view, pane)
    repaintOnSkin(view, pane)
end

--- The reagent card's tab: "sources" (the default on each new reagent) or "usedIn"; nil on the recipe
--- card (and with no row), which has no tabs. Read from the selection, so it answers while folded.
--- @return string|nil
function Card.Tab(view)
    local node = view:SelectedNode()
    if not node or isRecipeRow(node) then return nil end
    return view.cardTab or "sources"
end

--- Move the reagent card to `tab` ("sources" | "usedIn") and repaint the pane; a new tab starts its
--- list at the top. A no-op on the recipe card.
--- @param tab string
function Card.SetTab(view, tab)
    if tab ~= "sources" and tab ~= "usedIn" then return end
    local node = view:SelectedNode()
    if not node or isRecipeRow(node) then return end
    if tab ~= (view.cardTab or "sources") then view.cardScroll = 0 end
    view.cardTab = tab
    view:PaintDetail()
end

--- The card's entries, as built (NS.TreeView.PaintLines' line shape), scrolled into view or not.
--- @return table
function Card.Entries(view) return view.srcCache or {} end

--- The header's texts as built: { title, sub1[, sub2] } (empty before the first paint).
--- @return table
function Card.HeadLines(view)
    local h = view.cardHeadLines
    if not h then return {} end
    local out = { h.title }
    for _, line in ipairs(h) do out[#out + 1] = line end
    return out
end

--- The header frame (`.icon`, `.iconHit`, `.title`, `.sub` = { two font strings }), or nil before the
--- first paint.
--- @return table|nil
function Card.Head(view) return view.cardHead or nil end

--- The card line by line, scrolled into view or not: the header's texts first (Card.HeadLines), then
--- each line's text, its note and its right-hand text when it has them, tab-separated (the suites read
--- it).
--- @return table
function Card.Lines(view)
    local out = Card.HeadLines(view)
    for _, e in ipairs(Card.Entries(view)) do
        local parts = { e.text or "" }
        if e.note then parts[#parts + 1] = e.note end
        if e.right then parts[#parts + 1] = e.right end
        out[#out + 1] = table.concat(parts, "\t")
    end
    return out
end

--- The pane's skill bar, or nil (not built yet).
--- @return table|nil
function Card.Bar(view) return view.cardBar or nil end
