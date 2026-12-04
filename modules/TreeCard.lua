local addonName, NS = ...
-- modules/TreeCard.lua — NS.TreeCard, the Recipe tree's right pane (v0.2.0's M5, its spec 5, option
-- 1A): the host's detail painter (modules/RecipeTree.lua hands NS.TreeView `detail = TC.Paint`). It
-- follows the selected row: the recipe row (the root) draws the recipe card, any other row the reagent
-- card. The models are modules/RecipeCard.lua's; this file only lays them out as lines.
--
-- THE RECIPE CARD, top to bottom: the name, then "Craft now: N · after sub-crafts: +N"; the skill bar
-- (a LibKa0s W.Bar, styled `BarStyle("row", { showMarkers = true })`: value the skill, max gray,
-- markers at yellow and green, its fill in the band the skill sits in) and the threshold line under
-- it, the four numbers each in its band's owner token (`tc.diffOrange` ... `tc.diffGray`; the Bar's
-- marker labels are never drawn and its segments shade one hue, v0.2.0 plan D8), both only with
-- thresholds and a skill; "Skill-up chance: N%"; the Use text; one source line per gathered reagent;
-- the cost rows; the total (marked partial while a reagent is unpriced); the vendor sell and auction
-- lines with profit per skill-up (per craft without a chance, "no skill-ups" at gray, "N reagents have
-- no price" while partial), or "No auction data".
--
-- THE REAGENT CARD: the name, held and needed, its sources (each a waypoint, as the source list's),
-- its price, "Used in N recipes, K known" and the "Open in the Mats tree" link (NS.TreeNav.Open).
--
-- LINES are painted through the view's pooled line list (NS.TreeView.PaintLines), so the pane scrolls
-- as the source list does; the bar sits over its own line. They are built once per rebuild and
-- selection (the view drops `srcCache` on both). Late data repaints: the items the card waits on go
-- to the view (NS.TreeView.WaitForItems, its ITEM_DATA_LOAD_RESULT path), and a Use spell still loading
-- is waited on through Compat.OnSpellLoad; either repaints only while the same row is selected.
--
-- In test mode (a static view) the recipe card is NS.TestMode.CardSample() and a reagent card reads
-- the sample node alone: nothing live is read. Without LibKa0s (W.Bar answers nil) there is no bar.

NS.TreeCard = NS.TreeCard or {}
local TC = NS.TreeCard
local L, C = NS.L, NS.Constants
local IN = C.CARD.INDENT

-- ── formatting ──────────────────────────────────────────────────────────────────────────────

-- Copper with its sign ("-28c" for a loss), whole coppers.
local function money(v)
    local n = math.floor(math.abs(v) + 0.5)
    if v < 0 then return L["-%s"]:format(NS.Format.Money(n)) end
    return NS.Format.Money(n)
end

-- `text` in the color of `token` (an inline escape; the token as the skin draws it).
local function tint(token, text)
    local r, g, b = NS.SkinColor(token)
    if not r then return text end
    local function hex(x) return math.floor(math.max(0, math.min(1, x)) * 255 + 0.5) end
    return ("|cff%02x%02x%02x%s|r"):format(hex(r), hex(g), hex(b), text)
end

-- The band `skill` sits in, as its owner token.
local function band(t, skill)
    if skill < t.yellow then return "tc.diffOrange" end
    if skill < t.green then return "tc.diffYellow" end
    if skill < t.gray then return "tc.diffGreen" end
    return "tc.diffGray"
end

local function itemName(id) return NS.Compat.ItemName(id) or L["Loading item %d"]:format(id) end

local function add(out, text, extra)
    local e = extra or {}
    e.text = text
    out[#out + 1] = e
end

-- ── the recipe card ─────────────────────────────────────────────────────────────────────────

local function skillLines(out, card)
    local t, skill = card.thresholds, card.skill
    if t and skill then
        add(out, "", { bar = { value = skill, max = t.gray, color = band(t, skill),
                               markers = { { at = t.yellow }, { at = t.green } } } })
        add(out, L["Skill %d: %s"]:format(skill, L["%s · %s · %s · %s"]:format(
            tint("tc.diffOrange", t.orange), tint("tc.diffYellow", t.yellow),
            tint("tc.diffGreen", t.green), tint("tc.diffGray", t.gray))))
    end
    if card.chance then
        add(out, L["Skill-up chance: %s"]:format(("%d%%"):format(math.floor(card.chance * 100 + 0.5))))
    end
end

local function costRow(row)
    local head = L["%d× %s"]:format(row.count, row.name or itemName(row.itemID))   -- name: test mode's sample
    if not row.unit then return L["%s · %s"]:format(head, L["no price"]) end
    local where = row.source == "auction" and L["auction"] or L["vendor"]
    return L["%s · %s (%s) · %s"]:format(head, money(row.unit), where, money(row.total))
end

-- The profit words of a sell or auction line (see the header).
local function profitText(card, o)
    local k = card.costs
    if k.partial then return L["Profit: %d reagents have no price"]:format(k.unpriced) end
    local per = L["%s per craft"]:format(money(o.profit))
    if card.chance == nil then return per end
    if card.chance <= 0 then return L["%s · %s"]:format(per, L["no skill-ups"]) end
    return L["%s per skill-up"]:format(money(o.perSkillUp))
end

local function costLines(out, card)
    local k = card.costs
    add(out, L["Cost"])
    for _, row in ipairs(k.rows) do add(out, IN .. costRow(row)) end
    local total = k.partial and L["Total: %s (partial)"] or L["Total: %s"]
    add(out, total:format(money(k.total)))
    if not card.made then return end
    if k.sell then
        add(out, L["Vendor sell: %s · %s"]:format(money(k.sell.value), profitText(card, k.sell)))
    else
        add(out, L["No vendor sell price"])
    end
    if k.auction then
        add(out, L["Auction: %s · %s"]:format(money(k.auction.value), profitText(card, k.auction)))
    else
        add(out, L["No auction data"])
    end
end

--- The recipe card's lines for `card` (NS.RecipeCard.Recipe's answer, or test mode's sample).
--- @return table lines
function TC.RecipeLines(card)
    local out = {}
    add(out, card.name)
    add(out, L["Craft now: %d · after sub-crafts: +%d"]:format(card.craftNow or 0, card.afterSub or 0))
    skillLines(out, card)
    if card.useText then add(out, L["Use: %s"]:format(card.useText)) end
    if #card.sources > 0 then
        add(out, L["Gathered"])
        for _, s in ipairs(card.sources) do add(out, IN .. s.text, { src = s.src }) end
    end
    costLines(out, card)
    return out
end

-- ── the reagent card ────────────────────────────────────────────────────────────────────────

local function priceLine(card)
    if not card.unit then return L["Price: %s"]:format(L["no price"]) end
    local where = card.source == "auction" and L["auction"] or L["vendor"]
    return L["Price: %s"]:format(L["%s (%s)"]:format(money(card.unit), where))
end

local function reagentLines(view, node)
    local card = NS.RecipeCard.Reagent(node)
    local out = {}
    add(out, card.name or L["Unknown"])
    add(out, L["Held %d · needed %d"]:format(card.have, card.need))
    for _, s in ipairs(card.sources) do add(out, s.text, { src = s.src }) end
    add(out, priceLine(card))
    add(out, L["Used in %d recipes, %d known"]:format(card.usedIn, card.known))
    local target = NS.TreeNav.Live(view) and NS.TreeNav.Target(node, "recipe")
    if target then add(out, L["Open in the Mats tree"], { onClick = function() NS.TreeNav.Open(target) end }) end
    return out
end

-- Test mode's reagent card: the sample node's own fields, nothing live.
local function sampleReagentLines(node)
    local out = {}
    add(out, node.name or L["Unknown"])
    add(out, L["Held %d · needed %d"]:format(node.have or 0, node.need or 0))
    if node.note then add(out, node.note) end
    return out
end

-- ── painting ────────────────────────────────────────────────────────────────────────────────

local function isRecipeRow(node)
    return node.depth == -1 and node.recipeID ~= nil and not node.usedIn
end

-- Repaint the pane once `spellID`'s description has loaded, while `node`'s row is still selected.
local function waitSpell(view, node, spellID)
    local key = node.key
    NS.Compat.OnSpellLoad(spellID, function()
        local cur = view:SelectedNode()
        if NS.IsStoodDown() or not view:IsOpen() or not cur or cur.key ~= key then return end
        view.srcCache = nil
        view:PaintDetail()
    end)
end

local function build(view, node)
    if not node then return {} end
    if view.static then
        if isRecipeRow(node) then return TC.RecipeLines(NS.TestMode.CardSample()) end
        return sampleReagentLines(node)
    end
    if not isRecipeRow(node) then return reagentLines(view, node) end
    local card = NS.RecipeCard.Recipe(node.recipeID)
    NS.TreeView.WaitForItems(view, card.waiting)
    if card.useSpell then waitSpell(view, node, card.useSpell) end
    return TC.RecipeLines(card)
end

-- The skill bar, built on first need (nil without the library: W.Bar answers nil).
local function ensureBar(view, pane)
    if view.cardBar == nil then
        local W = NS.Widgets
        local style = W.BarStyle("row", { showMarkers = true, height = C.CARD.BAR_H })
        view.cardBar = style and W.Bar(pane, { owner = addonName, style = style }) or false
    end
    return view.cardBar or nil
end

-- Lay the bar over the line that holds it, or hide it when no such line is on screen.
local function placeBar(view, pane)
    local holder
    for _, b in ipairs(view:LineButtons()) do
        if b.entry and b.entry.bar then holder = b end
    end
    local bar = (holder or view.cardBar) and ensureBar(view, pane)
    if not bar then return end
    if not holder then return bar:Hide() end
    bar:ClearAllPoints()
    bar:SetPoint("LEFT", holder, "LEFT", 0, 0)
    bar:SetPoint("RIGHT", holder, "RIGHT", 0, 0)
    bar:SetValues(holder.entry.bar)
    bar:Show()
end

--- The detail painter: `node`'s card (the selected row, the root when none) into `pane`.
--- @param view table a NS.TreeView view
--- @param pane table its detail pane
--- @param node table|nil
function TC.Paint(view, pane, node)
    if not view.srcCache then view.srcCache = build(view, node) end
    NS.TreeView.PaintLines(view, view.srcCache)
    placeBar(view, pane)
end

--- What the pane shows, line by line (the suites read it).
--- @return table
function TC.Lines(view) return view:SourceLines() end

--- The pane's skill bar, or nil (not built yet, or no library).
--- @return table|nil
function TC.Bar(view) return view.cardBar or nil end
