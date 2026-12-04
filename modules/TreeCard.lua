local _, NS = ...
-- modules/TreeCard.lua — NS.TreeCard, the Recipe tree's right pane (v0.2.0's M5; the window redo's
-- R2 lays it out as ItemTree's tooltip, spec decision 5): the host's detail painter
-- (modules/RecipeTree.lua hands NS.TreeView `detail = NS.TreeCard.Paint`). It follows the selected
-- row: the recipe row (the root) draws the recipe card, any other row the reagent card. The models
-- are modules/RecipeCard.lua's; this file lays them out as lines of NS.TreeView's line list.
--
-- THE LAYOUT: a title (the name, a size up in the `heading` token), a muted line under it, then
-- sections, each opening with a head in `heading` (GameFontNormal) C.CARD.SECTION_GAP px under the
-- line above. Body lines are GameFontHighlight; a line may carry a right-aligned value and a small
-- muted note just before it, so a long name is cut before either.
--
-- THE RECIPE CARD: the name; "Craft now: N · after sub-crafts: +N"; Skill ("Skill range starts at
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
-- THE REAGENT CARD: the name as the title, the row's note under it muted ("Made by X", "not learned",
-- the yield, "made from itself", "deeper sub-recipes not shown", "No recipe data": v0.2.0's gray row
-- text, which the window redo's decision 3 took off the row), held and needed (muted); Sources (each
-- a waypoint, as the source list's); Price (the head, the price at the right with its source as the
-- note); Recipes ("Used in N recipes, K known" and the "Open in the Mats tree" link, NS.TreeNav.Open).
--
-- LINES are built once per rebuild and selection (the view drops `srcCache` on both), and again after
-- a skin switch (a loss carries its color as an escape; the pane is registered with NS.SkinPaint).
-- Late data repaints: the items the card waits on go to the view (NS.TreeView.WaitForItems, its
-- ITEM_DATA_LOAD_RESULT path), and a Use spell still loading is waited on through Compat.OnSpellLoad,
-- ONCE A SESSION per spell (a spell that loads with an empty description is never waited on again).
-- Its callback queues the repaint for the next frame (NS.TreeView.QueueDetail) and only while the same
-- row is selected: the client runs the callback at once for a cached spell, and a repaint from inside
-- it would rebuild the card, which would wait again, without end.
--
-- In test mode (a static view) the recipe card is NS.TestMode.CardSample() and a reagent card reads
-- the sample node alone: nothing live is read.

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

local function title(out, text) return add(out, text, { font = "title", role = "heading", h = C.CARD.TITLE_H }) end

-- A section's head: `heading`, the head font, C.CARD.SECTION_GAP px above it.
local function head(out, text, extra)
    local e = extra or {}
    e.head, e.role, e.font, e.gap = true, "heading", "head", C.CARD.SECTION_GAP
    return add(out, text, e)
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
    for _, s in ipairs(sources) do add(out, s.name, { right = s.where, rightRole = "muted", rightFont = "small", src = s.src }) end
end

local function costRow(out, row)
    local name = row.name or itemName(row.itemID)   -- row.name: test mode's sample
    if row.count ~= 1 then name = L["%s ×%d"]:format(name, row.count) end
    if not row.unit then return add(out, name, { right = L["no price"], rightRole = "muted" }) end
    add(out, name, { note = sourceWord(row.source), right = Card.Coins(row.total) })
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
    for _, row in ipairs(k.rows) do costRow(out, row) end
    local total = Card.Coins(k.total)
    add(out, L["Reagents"], { role = "heading", right = k.partial and L["%s (partial)"]:format(total) or total })
    if not card.made then return end
    add(out, L["Vendor sell price"], { role = "heading", right = k.sell and saleText(card, k.sell) or L["no price"],
                                       rightRole = not k.sell and "muted" or nil })
    add(out, L["Auction price"], { role = "heading",
                                   right = k.auction and saleText(card, k.auction) or L["No auction data"],
                                   rightRole = not k.auction and "muted" or nil })
    if k.sell or k.auction then add(out, "", { right = caption(card), rightRole = "muted", rightFont = "small" }) end
end

--- The recipe card's lines for `card` (NS.RecipeCard.Recipe's answer, or test mode's sample).
--- @return table lines
function Card.RecipeLines(card)
    local out = {}
    title(out, card.name)
    add(out, L["Craft now: %d · after sub-crafts: +%d"]:format(card.craftNow or 0, card.afterSub or 0), { role = "muted" })
    skillLines(out, card)
    if card.useText then useLines(out, card.useText) end
    gatheredLines(out, card.sources)
    costLines(out, card)
    return out
end

-- ── the reagent card ────────────────────────────────────────────────────────────────────────

local function reagentLines(view, node)
    local card = RC.Reagent(node)
    local out = {}
    title(out, card.name or L["Unknown"])
    if node.note and node.note ~= "" then add(out, node.note, { role = "muted" }) end
    add(out, L["Held %d · needed %d"]:format(card.have, card.need), { role = "muted" })
    if #card.sources > 0 then
        head(out, L["Sources"])
        for _, s in ipairs(card.sources) do add(out, s.text, { src = s.src }) end
    end
    if card.unit then
        head(out, L["Price"], { note = sourceWord(card.source), right = Card.Coins(card.unit) })
    else
        head(out, L["Price"], { right = L["no price"], rightRole = "muted" })
    end
    head(out, L["Recipes"])
    local used = card.usedIn == 1 and L["Used in %d recipe, %d known"] or L["Used in %d recipes, %d known"]
    add(out, used:format(card.usedIn, card.known))
    local target = NS.TreeNav.Live(view) and NS.TreeNav.Target(node, "recipe")
    if target then add(out, L["Open in the Mats tree"], { onClick = function() NS.TreeNav.Open(target) end }) end
    return out
end

-- Test mode's reagent card: the sample node's own fields, nothing live.
local function sampleReagentLines(node)
    local out = {}
    title(out, node.name or L["Unknown"])
    if node.note then add(out, node.note, { role = "muted" }) end   -- the live card's order (reagentLines)
    add(out, L["Held %d · needed %d"]:format(node.have or 0, node.need or 0), { role = "muted" })
    return out
end

-- ── painting ────────────────────────────────────────────────────────────────────────────────

local function isRecipeRow(node)
    return node.depth == -1 and node.recipeID ~= nil and not node.usedIn
end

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

local function build(view, node)
    if not node then return {} end
    if view.static then
        if isRecipeRow(node) then return Card.RecipeLines(NS.TestMode.CardSample()) end
        return sampleReagentLines(node)
    end
    if not isRecipeRow(node) then return reagentLines(view, node) end
    local card = NS.RecipeCard.Recipe(node.recipeID)
    NS.TreeView.WaitForItems(view, card.waiting)
    if card.useSpell then waitSpell(view, node, card.useSpell) end
    return Card.RecipeLines(card)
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
    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", holder, "TOPLEFT", 1, -2)
    bar:SetPoint("TOPRIGHT", holder, "TOPRIGHT", -1, -2)
    NS.TreeCardBar.Set(bar, holder.entry.bar)
    bar:Show()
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
    if not view.srcCache then view.srcCache = build(view, node) end
    NS.TreeView.PaintLines(view, view.srcCache)
    placeBar(view, pane)
    repaintOnSkin(view, pane)
end

--- The card's entries, as built (NS.TreeView.PaintLines' line shape), scrolled into view or not.
--- @return table
function Card.Entries(view) return view.srcCache or {} end

--- The card line by line, scrolled into view or not: each line's text, then its note and its
--- right-hand text when it has them, tab-separated (the suites read it).
--- @return table
function Card.Lines(view)
    local out = {}
    for i, e in ipairs(Card.Entries(view)) do
        local parts = { e.text or "" }
        if e.note then parts[#parts + 1] = e.note end
        if e.right then parts[#parts + 1] = e.right end
        out[i] = table.concat(parts, "\t")
    end
    return out
end

--- The pane's skill bar, or nil (not built yet).
--- @return table|nil
function Card.Bar(view) return view.cardBar or nil end
