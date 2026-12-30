local addonName, NS = ...
-- modules/TreeCard.lua — NS.TreeCard, the Recipe tree's right pane (v0.2.0's M5; the window redo's
-- R2 lays it out as ItemTree's tooltip, spec decision 5): the host's detail painter
-- (modules/RecipeTree.lua hands NS.TreeView `detail = NS.TreeCard.Paint`). It follows the selected
-- row: the recipe row (the root) draws the recipe card, any other row the reagent card. The models
-- are modules/RecipeCard.lua's; this file lays them out as lines of NS.TreeView's line list.
--
-- THE HEADER (round 3 R1, ItemTree's): a fixed frame C.CARD.HEAD_H high at the top of the pane, raised
-- by the view's paneRise (R8-TC2; Card.HeadInset is where the rest starts) (NS.TreeCard.Head), not part of the scrolling line list: a C.CARD.ICON px icon edged by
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
-- the section, the first plain); the Skill range note and the skill bar take no stripe. Every line keeps C.CARD.PAD px clear at both ends. Body lines are GameFontHighlight;
-- a line may carry a right-aligned value and a small muted note just before it, so a long name is
-- cut before either.
--
-- THE RECIPE CARD: the header's icon is the crafted item's (an enchant's, which makes no item, the
-- recipe spell's, Compat.SpellIcon), its name the recipe's, its sub-line "Craft now: N · after
-- sub-crafts: +N", which starts "Not learned · " for a recipe not learned yet. Then, for that recipe
-- alone, Taught by (TradeCraft#8, NS.RecipeTaught): one row, the nearest trainer and its zone, or the
-- pattern and its best source, "+N more" after either; its tooltip lists the first C.TAUGHT.TIP_ROWS and a
-- click sets a waypoint to the one named. Then Skill ("Skill range starts at
-- N", muted, left out when the orange start is no real learn rank, NS.RecipeCard.SkillBar's `open`;
-- then the skill bar, modules/TreeCardBar.lua), only with thresholds in order and a skill;
-- Skill-up chance (the head with the value at the right in its band's token, NS.RecipeCard.BandOf);
-- (round 5c, the owner: no Use section) Gathered (each gathered reagent's name, and where it comes from at the
-- right, small and muted, NS.RecipeCard.Gathered); Cost (each reagent as "name ×n", or the name alone
-- for one, its price source as the note (vendor, or AH: Auctionator's scan, R8-TC1) and
-- its price at the right in coins, NS.TreeCard.Coins; then Total (round 5c: was Reagents), marked
-- partial while a reagent is unpriced, in `heading`); Profit / Loss (round 5b, the owner: "split
-- them up"): Vendor sell price and Auction price (the value net of the house's cut) each on its own
-- row, its profit per craft on the next (Vendor profit, Auction profit, in `heading`, a loss in
-- `sem.danger`; none while partial). Round 5c took off the caption and the cut note, and with the
-- caption the profit per skill-up: the card's profit is per craft, as the row and its tooltip read.
--
-- THE REAGENT CARD (owner feedback round 8, R8-TC2): the header's icon is the node's, its name the
-- reagent's; its first sub-line the reagent's source with its price, NS.Prices.SourceText's words
-- ("Gathered · Herb · AH <coins>", "Vendor · <coins>"; a crafted or unknown reagent's the row's note:
-- "Made by X", "not learned", the yield, "made from itself", "deeper sub-recipes not shown", "No
-- recipe data", v0.2.0's gray row text, which the window redo's decision 3 took off the row), the
-- whole line in its kind's badge token; its second "held N · needed N", the words muted and the two
-- numbers in the Have column's colors (tc.pipFull when held covers needed, else tc.pipPartial). In
-- test mode the price is the sample's (no Auctionator read). The header rises into the empty space
-- beside the tree pane's column header band (the view's paneRise), so the icon and the name sit just
-- under the title bar (round 8: "too much gap above the icon"). Under the header (round 3 R3, spec decision 6) two tabs, Sources and Used in, each a
-- list (modules/TreeCardList.lua over modules/ReagentCard.lua's models, built with the header):
-- Sources is the tab on each new reagent (NS.TreeView's Select clears `view.cardTab`), a rebuild of
-- the same reagent and a fold of the pane keep it, and Card.SetTab moves it. A build reads the Used in
-- counts alone (NS.ReagentCard.UsedInCount); its rows are built when the Used in tab first paints. The recipe card has no
-- tabs: the list hides on it. The Recipe tree's mat view root (a mat alone, NS.RecipeTree.ShowUsedIn)
-- is a reagent card too, its second sub-line "held N".
--
-- LINES (and the header's) are built once per rebuild and selection (the view drops `srcCache` on both), and again after
-- a skin switch (a loss carries its color as an escape; the pane is registered with NS.SkinPaint).
-- Late data repaints: the items the card waits on go to the view (NS.TreeView.WaitForItems, its
-- ITEM_DATA_LOAD_RESULT path).
--
-- In test mode (a static view) the recipe card is NS.TestMode.CardSample() and a reagent card reads
-- the sample node and NS.TestMode.ReagentLists(itemID) alone: nothing live is read.

NS.TreeCard = NS.TreeCard or {}
local Card = NS.TreeCard
local L, C = NS.L, NS.Constants
local RC = NS.RecipeCard

-- ── formatting ──────────────────────────────────────────────────────────────────────────────

--- `copper` as the game draws money, with its coin icons: NS.Format.Coins (core/Format.lua), kept
--- under this name for the card's callers.
--- @param copper number
--- @return string
Card.Coins = NS.Format.Coins

-- `text` in the color of `token` (NS.SkinEscape). Baked into the cached lines, so a skin switch
-- rebuilds them (repaintOnSkin).
local tint = NS.SkinEscape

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

-- The price source's word: AH for an auction price (R8-TC1; Auctionator's scan, the only auction
-- source, modules/Prices.lua), else vendor.
local function sourceWord(source) return source == "auction" and L["AH"] or L["vendor"] end

-- ── the recipe card ─────────────────────────────────────────────────────────────────────────

-- A line's tooltip (round 5d, the owner: "add tooltips to all relevant elements on the RHS of the
-- recipe tree window"): { title, lines } the host's line painter shows on hover (TV.PaintLines).
local function tip(title, ...)
    return { title = title, lines = { ... } }
end

-- The skill bar's explanation: the bands at their thresholds and where the player stands.
local function skillTip(t, skill)
    return tip(L["Skill"], L["Where your skill stands against this recipe's difficulty. Orange always gives a skill-up, yellow usually, green rarely, gray never."],
        { left = L["Orange"], right = tostring(t.orange) }, { left = L["Yellow"], right = tostring(t.yellow) },
        { left = L["Green"], right = tostring(t.green) }, { left = L["Gray"], right = tostring(t.gray) },
        { left = L["You"], right = tostring(skill) })
end

local function skillLines(out, card)
    local t, skill = card.thresholds, card.skill
    local bar = t and skill and RC.SkillBar(t, skill)
    if bar then
        head(out, L["Skill"], { tip = skillTip(t, skill) })
        if not bar.open then
            add(out, L["Skill range starts at %d"]:format(t.orange), { role = "muted",
                tip = tip(L["Skill range starts at %d"]:format(t.orange), L["The bar starts where this recipe turns orange; your skill is below that."]) })
        end
        add(out, "", { bar = bar, h = C.CARD.BAR_LINE_H, tip = skillTip(t, skill) })
    end
    if card.chance then
        head(out, L["Skill-up chance"], { right = L["%d%%"]:format(math.floor(card.chance * 100 + 0.5)),
                                          rightRole = RC.BAND_TOKEN[RC.BandOf(skill, t)],
                                          tip = tip(L["Skill-up chance"], L["The chance one craft raises your skill, from where your skill sits in the recipe's bands."]) })
    end
end

-- Each of `parts` that is there, joined by a middle dot; nil with none.
local function dotted(...)
    local text
    for i = 1, select("#", ...) do
        local part = select(i, ...)
        if part then text = text and L["%s · %s"]:format(text, part) or part end
    end
    return text
end

-- What an answer with no source to name says: the note at the row's right, and the tooltip's line.
local function taughtNote(t)
    if t.status == "loading" then
        local note = NS.Classify:NoSourcesNote()
        return note, note
    end
    if t.kind == "item" then return L["none recorded"], L["No source you can use is recorded."] end
    return L["none recorded"], L["No trainer you can use is recorded."]
end

local TAUGHT_HOW = { vendor = L["vendor"], drop = L["drop"], quest = L["quest"] }

-- The Taught by row's tooltip: the profession and skill, the first rows with their zones, how many are
-- left, the items that teach it too, and the click.
local function taughtTip(t, src)
    local lines, max = {}, C.TAUGHT.TIP_ROWS
    if t.profession then lines[1] = t.skill and L["%s %d"]:format(t.profession, t.skill) or t.profession end
    for i = 1, math.min(#t.rows, max) do
        local r = t.rows[i]
        lines[#lines + 1] = { left = r.name, right = dotted(TAUGHT_HOW[r.how], r.zone) }
    end
    if #t.rows > max then lines[#lines + 1] = L["and %d more"]:format(#t.rows - max) end
    if #t.rows == 0 then lines[#lines + 1] = select(2, taughtNote(t)) end
    for _, id in ipairs(t.others or {}) do lines[#lines + 1] = { left = L["Also taught by"], right = itemName(id) } end
    if src then lines[#lines + 1] = L["Click for a waypoint to the nearest spot."] end
    return { title = L["Taught by"], lines = lines }
end

-- A pattern source's zone; a quest has none, so its word says what the name is.
local function whereOf(r)
    if r.how == "quest" then return TAUGHT_HOW.quest end
    return r.zone
end

-- Who teaches a recipe not learned yet (`t`, NS.RecipeTaught's answer or test mode's sample), one row.
local function taughtLines(out, t)
    if not t then return end
    head(out, L["Taught by"], { tip = tip(L["Taught by"], L["You have not learned this recipe. Who teaches it, or where the item that teaches it comes from, the nearest first."]) })
    local first, name, right = t.rows[1]
    local more = #t.rows > 1 and L["+%d more"]:format(#t.rows - 1) or nil
    if t.kind == "item" then
        name = itemName(t.itemID)
        right = first and dotted(first.name, whereOf(first), more)
    else
        name = first and first.name or L["A trainer"]
        right = first and dotted(first.zone, more)
    end
    if not first then right = taughtNote(t) end
    local src = first and first.placed and first.src or nil
    row(out, name, { right = right, rightRole = "muted", rightFont = "small", src = src, tip = taughtTip(t, src) })
end

local function gatheredLines(out, sources)
    if #sources == 0 then return end
    head(out, L["Gathered"], { tip = tip(L["Gathered"], L["Reagents you gather yourself, each with its best source. Select the reagent in the tree for every source."]) })
    for _, s in ipairs(sources) do
        row(out, s.name, { right = s.where, rightRole = "muted", rightFont = "small", src = s.src,
                           tip = tip(s.name, s.where or "", L["Click for a waypoint to the nearest spot."]) })
    end
end

local function costRow(out, r)
    local name = r.name or itemName(r.itemID)   -- r.name: test mode's sample
    local bare = name
    if r.count ~= 1 then name = L["%s ×%d"]:format(name, r.count) end
    if not r.unit then
        return row(out, name, { right = L["no price"], rightRole = "muted",
            tip = tip(bare, L["No vendor sells it and Auctionator has no scan of it, so the total leaves it out."]) })
    end
    row(out, name, { note = sourceWord(r.source), right = Card.Coins(r.total),
        tip = tip(bare, { left = L["Each"], right = Card.Coins(r.unit) }, { left = L["Needed"], right = tostring(r.count) },
                  { left = L["Price from"], right = sourceWord(r.source) },
                  r.source == "auction" and L["The AH price is Auctionator's last scan of the auction house."] or nil) })
end

-- A sale's profit per craft in coins, a loss in `sem.danger`; nil while partial (the model's nil).
local function profitText(o)
    local profit = o and o.profit
    if not profit then return nil end
    local p = Card.Coins(profit)
    if profit < 0 then p = tint("sem.danger", p) end
    return p
end

-- One sale: its price on a row, its profit on the next (none while partial or unpriced).
local function saleRows(out, o, label, profitLabel, missing, explain, profitExplain)
    if not o then return row(out, label, { right = missing, rightRole = "muted", tip = tip(label, explain) }) end
    row(out, label, { right = Card.Coins(o.value), tip = tip(label, explain) })
    local p = profitText(o)
    if p then row(out, profitLabel, { role = "heading", right = p, tip = tip(profitLabel, profitExplain) }) end
end

local function costLines(out, card)
    local k = card.costs
    head(out, L["Cost"], { tip = tip(L["Cost"], L["What one craft's reagents cost: the cheapest vendor's price from ForeverDB, else Auctionator's last scan."]) })
    for _, r in ipairs(k.rows) do costRow(out, r) end
    local total = Card.Coins(k.total)
    row(out, L["Total"], { role = "heading", right = k.partial and L["%s (partial)"]:format(total) or total,
        tip = k.partial and tip(L["Total"], L["The reagents' cost for one craft."], L["Partial: a reagent has no price, so the real cost is higher."])
              or tip(L["Total"], L["The reagents' cost for one craft."]) })
    if not card.made then return end
    head(out, L["Profit / Loss"], { tip = tip(L["Profit / Loss"], L["What one craft earns over its reagents' cost, sold to a vendor or on the auction house."]) })
    saleRows(out, k.sell, L["Vendor sell price"], L["Vendor profit"], L["no price"],
        L["What a vendor pays for what one craft makes."], L["The vendor sell price less the reagents' cost."])
    saleRows(out, k.auction, L["Auction price"], L["Auction profit"], L["No auction data"],
        L["Auctionator's last scanned price for what one craft makes, after the auction house's 5% cut. Scan the auction house with Auctionator to price it."],
        L["The auction price less the reagents' cost."])
end

--- The recipe card's lines for `card` (NS.RecipeCard.Recipe's answer, or test mode's sample), under
--- the header (its name and craft counts are the header's, recipeHead).
--- @return table lines
function Card.RecipeLines(card)
    local out = {}
    taughtLines(out, card.taught)
    skillLines(out, card)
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
    local crafts = L["Craft now: %d · after sub-crafts: +%d"]:format(card.craftNow or 0, card.afterSub or 0)
    return { icon = icon or NS.TreeModel.PLACEHOLDER_ICON, title = card.name or node.name or L["Unknown"],
             itemID = node.itemID, subTip = { L["Craft counts"],
                 L["Craft now counts what your bags make right now. After sub-crafts adds what you could make by first crafting a missing reagent with a recipe you know."] },
             card.taught and dotted(L["Not learned"], crafts) or crafts }
end

-- The header's second line: "held N · needed N" (a mat root's "held N"), the words in the line's own
-- muted color and the numbers in the Have column's (modules/TreeRows.lua's haveCell): tc.pipFull when
-- held covers needed, else tc.pipPartial.
local function needLine(node, have, need)
    have, need = have or 0, need or 0
    local token = (node.mat or node.usedIn or have >= need) and "tc.pipFull" or "tc.pipPartial"
    if node.mat or node.usedIn then return L["held %s"]:format(tint(token, tostring(have))) end
    return L["held %s · needed %s"]:format(tint(token, tostring(have)), tint(token, tostring(need)))
end

-- A reagent card's header (R8-TC2): the node's icon and name, then its source with its price in its
-- kind's token (NS.Prices.SourceText; a crafted or unknown node's row note), then the need line.
-- `have` and `need` are the card's (the sample node's own in test mode, `sample`, priced by
-- NS.TestMode, never read live; a sample node that carries its own price, the tree sample's Weak Flux,
-- is priced by it, as its row and the Footer are: TS-2 of the 2026-12-16 test-sim re-look).
local function reagentHead(node, name, have, need, sample)
    local note = node.note ~= "" and node.note or nil
    local price = sample and tonumber(node.price) or nil
    local text, token = NS.Prices.SourceText(node.kind, node.sub, node.itemID, { sample = sample, note = note, price = price })
    local title = name or node.name or L["Unknown"]
    return { icon = node.icon or NS.TreeModel.PLACEHOLDER_ICON, title = title, itemID = node.itemID,
             tint(token, text), needLine(node, have, need), subTip = { title,
                 L["Where it comes from, with its price (AH: Auctionator's last scan of the auction house), how many your bags hold and how many this tree needs."] } }
end

-- ── painting ────────────────────────────────────────────────────────────────────────────────

-- The card's lines, its header and, for a reagent, its lists' models for `node` (nil and no header
-- with no node). In test mode the recipe card is the sample's and a reagent card reads the sample node
-- and the sample lists, nothing live.
local function build(view, node)
    view.cardTaught = false   -- a live Taught by section, ranked again on a zone change (TV.QueueTaught)
    if not node then return {}, nil end
    if view.static then
        if isRecipeRow(node) then
            local card = NS.TestMode.CardSample()
            return Card.RecipeLines(card), recipeHead(node, card)
        end
        return {}, reagentHead(node, node.name, node.have, node.need, true), NS.TestMode.ReagentLists(node.itemID)
    end
    if not isRecipeRow(node) then
        local card = RC.Reagent(node)
        local model = { sources = NS.ReagentCard.Sources(node), usedIn = NS.ReagentCard.UsedInCount(node.itemID) }
        return {}, reagentHead(node, card.name, card.have, card.need), model
    end
    local card = NS.RecipeCard.Recipe(node.recipeID)
    NS.TreeView.WaitForItems(view, card.waiting)
    view.cardTaught = card.taught ~= nil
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

-- How far the header rises above the pane (R8-TC2, the owner: "too much gap above the icon and Item
-- Name"): the view's paneRise, the tree pane's column header band and its gap, which leaves that
-- strip empty over the right pane; never more than the header's own height.
local function headRise(view)
    return math.max(0, math.min(tonumber(view.paneRise) or 0, C.CARD.HEAD_H))
end

--- How far under the pane's top the card's lines and its list start: the header's height less its
--- rise (Card's header is C.CARD.HEAD_H high, raised by the view's paneRise).
--- @param view table a NS.TreeView view
--- @return number
function Card.HeadInset(view) return C.CARD.HEAD_H - headRise(view) end

-- The header frame (built on first need): the icon at the left, the name right of it, the two
-- sub-lines under the name, each one line, cut at the pane's right edge. The name's top is set on each
-- paint (centerHead), so the text block sits centered on the icon. It rises headRise px above the pane.
local function buildHead(view, pane)
    local CARD = C.CARD
    local hd = CreateFrame("Frame", nil, pane)
    local rise = headRise(view)
    hd:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, rise)
    hd:SetPoint("TOPRIGHT", pane, "TOPRIGHT", 0, rise)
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
    -- The sub-lines' tooltip (round 5d): what the craft counts, or the reagent's line, mean.
    hd.subHit = CreateFrame("Frame", nil, hd)
    hd.subHit:SetPoint("TOPLEFT", hd.sub[1], "TOPLEFT", 0, 0)
    hd.subHit:SetPoint("BOTTOMRIGHT", hd.sub[2], "BOTTOMRIGHT", 0, 0)
    hd.subHit:EnableMouse(true)
    hd.subHit:SetScript("OnEnter", function(self)
        local t = view.cardHeadLines and view.cardHeadLines.subTip
        local Tip = LibStub and LibStub("LibKa0s-Tooltip-1.0", true)
        if t and Tip and type(Tip.ShowLines) == "function" then
            Tip.ShowLines(self, t[1], { t[2] }, "body", { skin = addonName, group = view.tipGroup or view.frame })
        end
    end)
    hd.subHit:SetScript("OnLeave", function(self) NS.Tooltip.HideItem(self) end)
    return hd
end

-- A header string's height: the client's measure, else `fallback` (a string not measured yet).
local function heightOf(fs, fallback)
    local h = NS.Compat.TextHeight(fs) or 0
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
    return Card.HeadInset(view)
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
