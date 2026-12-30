local _, NS = ...
-- modules/RecipeCard.lua — NS.RecipeCard, the pure model behind the Recipe tree's right pane (v0.2.0's
-- M5, its spec 5, option 1A). Nothing here draws: modules/TreeCard.lua paints what these answer.
--
-- THE RECIPE CARD (RC.Recipe) answers, for one recipe: its name and what it makes, the craft counts
-- (NS.Craft's now and what sub-crafts add), the skill thresholds (Compat.RecipeSkillThresholds: the
-- client's recipe info first, else LibKa0s-Recipes-1.0), the player's skill in the recipe's own
-- profession (Compat.ProfessionSkill, nil for another profession's recipe), the skill-up chance, the
-- crafted item's Use text, one line per gathered reagent (ForeverDB, only while it is loaded: the
-- reagent's name and where it comes from, RC.Gathered, never the name twice)
-- and the cost table: each reagent priced vendor first, then auction (NS.Prices.Unit), the total of the
-- priced ones, and the sell and auction lines with their profit per craft and per skill-up.
--
-- WHO TEACHES IT (`taught`, TradeCraft#8): NS.RecipeTaught's answer, nil for a recipe the character knows.
--
-- PROFIT is withheld while any reagent is unpriced (`partial`): a profit over a total that leaves a
-- reagent out would overstate it. Profit per skill-up is profit / chance for a chance above 0; with
-- no chance (no thresholds, no skill, or a skill still below orange: the recipe cannot be learned
-- yet) the card reads per craft, and at or above gray (chance 0) it reads "no skill-ups". The auction
-- line's value is what the sale nets after the auction house's cut (C.PRICES.AUCTION_CUT; the deposit
-- is not counted), so its profit is not overstated.
--
-- LATE DATA: a made item whose sell price the client has not cached is asked for once a session
-- (NS.TreeModel:Request, the model's own once-a-session set) and listed in `waiting` (the view repaints
-- on its ITEM_DATA_LOAD_RESULT); an uncached reagent's name is the model's (its pending set rebuilds the
-- tree). Round 5c took the Use text off the card, so the model reads none.
--
-- THE REAGENT CARD (RC.Reagent) answers held and needed (no price since round 3 R3); its Sources
-- and Used in lists are modules/ReagentCard.lua's, whose source rows ask RC.ZoneOf for their zone.
-- Nothing here loads ForeverDB, and nothing is stored but the sources' zones (a session cache shared
-- by the gathered lines and RC.ZoneOf, dropped on ZONE_CHANGED_NEW_AREA and FDB_LOADED:
-- RC.ForgetZones).
--
-- THE PROFIT MEMO. RC.Profit (every recipe-list row paint and its tooltip) keeps its answer per recipe:
-- pricing a recipe reads each reagent's ForeverDB sources and ranks their vendors (NS.Prices.Unit), too
-- much to redo per row per repaint. The memo is dropped by FDB_LOADED, ZONE_CHANGED_NEW_AREA (the
-- nearest vendor), TRADE_SKILL_DATA_SOURCE_CHANGED (a profession opened or switched: a newer Auctionator
-- scan is read there) and the stand-down, and whenever RecipeFacts' version or ForeverDB's loaded state
-- differs from the one it was built under. An answer waiting on the made item's sell price is never kept.
-- An Auctionator scan in between is not seen until one of those (docs/known-limitations.md).

NS.RecipeCard = NS.RecipeCard or {}
local RC = NS.RecipeCard
local L = NS.L
local Compat = NS.Compat

--- The chance a craft gives a skill-up: 1 at or below yellow, 0 at or above gray, else
--- (gray - skill) / (gray - yellow); with gray at or below yellow, 1 below gray and 0 from it. Nil
--- when any input is nil.
--- @return number|nil
function RC.SkillUpChance(skill, yellow, gray)
    if type(skill) ~= "number" or type(yellow) ~= "number" or type(gray) ~= "number" then return nil end
    if skill >= gray then return 0 end
    if gray <= yellow or skill <= yellow then return 1 end
    return (gray - skill) / (gray - yellow)
end

--- Profit per skill-up: profit / chance for a chance above 0; nil for no profit, no chance or 0.
--- @return number|nil
function RC.ProfitPerSkillUp(profit, chance)
    if type(profit) ~= "number" or type(chance) ~= "number" or chance <= 0 then return nil end
    return profit / chance
end

--- The band `skill` sits in against thresholds `th`: "orange" below yellow, "yellow" below green,
--- "green" below gray, else "gray" (the chance's color, and the side of the bar the marker is on).
--- @param skill number
--- @param th table { orange, yellow, green, gray }
--- @return string
function RC.BandOf(skill, th)
    if skill < th.yellow then return "orange" end
    if skill < th.green then return "yellow" end
    if skill < th.gray then return "green" end
    return "gray"
end

--- Each band's owner token (core/SkinSetup.lua): the bar's segments and the chance's color.
RC.BAND_TOKEN = { orange = "tc.diffOrange", yellow = "tc.diffYellow", green = "tc.diffGreen", gray = "tc.diffGray" }

-- Whether `t` holds four numbers in order (orange <= yellow <= green <= gray): the client's fields are
-- read as given (Compat's clientThresholds clamps nothing), and a scale out of order has no width.
local function ordered(t)
    local o, y, g, r = t.orange, t.yellow, t.green, t.gray
    if type(o) ~= "number" or type(y) ~= "number" or type(g) ~= "number" or type(r) ~= "number" then
        return false
    end
    return o <= y and y <= g and g <= r
end

--- The skill bar's model for thresholds `t` and `skill`, or nil without both or with thresholds out of
--- order: the scale `lo` .. `hi` (gray plus a tail, C.CARD.TAIL of lo..gray and at least one point),
--- the four segments { from, to, token } (lo..yellow, yellow..green, green..gray, gray..hi), the four
--- threshold `ticks` (lo first), the `skill` and where its marker sits (`you`, the skill kept on the
--- scale).
---
--- THE SCALE'S START: LibKa0s-Recipes-1.0's `min` is the recipe's MinSkillLineRank, 1 for nearly
--- every recipe, not the rank its orange band starts at. Taken as given, orange would fill the bar
--- and squeeze the other three bands into its right end. So the orange band is drawn at most as wide
--- as yellow..gray: `lo` is max(orange, yellow - (gray - yellow)), and when that cuts it short the
--- band is `open` (its start is no real learn rank: the first number reads open-ended and the card
--- prints no "Skill range starts at").
--- @return table|nil
function RC.SkillBar(t, skill)
    if type(t) ~= "table" or type(skill) ~= "number" or not ordered(t) then return nil end
    local lo = math.max(t.orange, t.yellow - (t.gray - t.yellow))
    local tail = math.max(1, math.floor((t.gray - lo) * NS.Constants.CARD.TAIL + 0.5))
    local hi = t.gray + tail
    return {
        lo = lo, hi = hi, open = lo > t.orange, skill = skill, you = math.max(lo, math.min(hi, skill)),
        ticks = { lo, t.yellow, t.green, t.gray },
        segments = {
            { from = lo, to = t.yellow, token = RC.BAND_TOKEN.orange },
            { from = t.yellow, to = t.green, token = RC.BAND_TOKEN.yellow },
            { from = t.green, to = t.gray, token = RC.BAND_TOKEN.green },
            { from = t.gray, to = hi, token = RC.BAND_TOKEN.gray },
        },
    }
end

-- The best gathering row among `src` (a node, a skin or a drop, by chance), or nil.
local GATHER_KINDS = { object = true, skinning = true, drop = true }
local function bestGather(src)
    local best
    for _, s in ipairs(src) do
        if GATHER_KINDS[s.kind] and s.name and (not best or (s.chance or 0) > (best.chance or 0)) then best = s end
    end
    return best
end

local NODE_LABEL = { herb = L["Herb node"], mining = L["Mining node"] }
local PROF_LABEL = { herbalism = L["Herbalism"], mining = L["Mining"] }

-- The kind of the best gathering row: a node (an herb or a mining node by the item's subtype), a
-- skinning or a drop; with no row, the item's subtype.
local function kindLabel(best, sub)
    if not best then return NS.Format.SubLabel(sub) end
    if best.kind == "object" then return NODE_LABEL[sub] or L["Node"] end
    return best.kind == "skinning" and L["Skinning"] or L["Drop"]
end

-- What the row says beside its kind: a node's required skill (LibKa0s-Recipes-1.0's GatherNode:
-- ForeverDB's by the object's id, else the curated list's by name, LibKa0s#176; one neither knows is left
-- out. A node's own name is often the item's, so it is never written), or the creature a drop or a skin
-- comes from (left out when it shares the item's name).
local function detail(best, itemName)
    if best.kind ~= "object" then return best.name ~= itemName and best.name or nil end
    local node = NS.Recipes.GatherNode(best.name, best.id)
    local prof = type(node) == "table" and type(node.skill) == "number" and PROF_LABEL[node.prof]
    return prof and L["%s %d"]:format(prof, node.skill) or nil
end

-- The zone of each gathering row's nearest spot, by "kind:id,id" (a merged node's every
-- id, LibKa0s#144; false: none near): NS.Waypoint:Pick
-- scans every spot of the row (a common node has hundreds), and the card is rebuilt on every selection
-- and tree rebuild, so the answer is kept until the player changes zone (ZONE_CHANGED_NEW_AREA) or
-- ForeverDB loads (before it, Pick answers nothing). Only the zone name is kept.
local zones = {}

--- Drop the kept zones (a zone change, ForeverDB loading, the suites).
function RC.ForgetZones() zones = {} end

-- The kept answer for `src`: { name = its spot's zone or false, far = Pick's flag }, looked up once.
local function kept(src)
    local key = tostring(src.kind) .. ":" .. (src.ids and table.concat(src.ids, ",") or tostring(src.id))
    local k = zones[key]
    if k == nil then
        local spot = NS.Waypoint and NS.Waypoint.Pick and NS.Waypoint:Pick(src)
        k = { name = spot and Compat.MapName(spot.mapID) or false, far = spot ~= nil and spot.far == true }
        zones[key] = k
    end
    return k
end

-- The zone of the row's nearest spot on the player's continent (NS.Waypoint:Pick), nil when it has
-- none there: Pick's `far` answer (the first spot on the lowest map id) is no nearest zone.
local function zone(best)
    local k = kept(best)
    if k.far then return nil end
    return k.name or nil
end

--- Where a source is (round 3 R3, the reagent card's Zone column): the zone of the spot
--- NS.Waypoint:Pick answers for it, a `far` one too (the column says where it is, not "near you"),
--- nil with no spot. It shares the gathered lines' cache (one Pick per source until the player changes
--- zone or ForeverDB loads), and the painter asks only for the rows it paints.
--- @param src table a Classify:Sources row
--- @return string|nil
function RC.ZoneOf(src)
    if type(src) ~= "table" or src.id == nil then return nil end
    return kept(src).name or nil
end

--- Where a gathered reagent comes from: its best gathering row's kind, then the node's skill or the
--- creature, then the nearest zone, each when known ("Herb node · Herbalism 50 · Ashenvale"). Never
--- the item's own name (v0.2.0 printed "Mageroyal: Mageroyal"). Nil for an item that is not gathered,
--- or before ForeverDB is loaded (nothing here loads it). The best row comes second (the line's
--- waypoint).
--- @param itemID number
--- @return string|nil, table|nil
function RC.Gathered(itemID)
    local kind, sub = NS.Classify:Primary(itemID)
    local src = kind == "gathered" and NS.Classify:Sources(itemID)
    if not src then return nil end
    local best = bestGather(src)
    local text = kindLabel(best, sub)
    if not best then return text end
    for _, part in ipairs({ detail(best, Compat.ItemName(itemID)) or false, zone(best) or false }) do
        if part then text = L["%s · %s"]:format(text, part) end
    end
    return text, best
end

-- One line per gathered reagent: { itemID, name, where (RC.Gathered), src (its best row, a waypoint) }.
local function gatheredSources(facts)
    local out = {}
    for _, r in ipairs(facts and facts.reagents or {}) do
        local where, best = RC.Gathered(r.item)
        if where then
            local name = Compat.ItemName(r.item) or L["Loading item %d"]:format(r.item)
            out[#out + 1] = { itemID = r.item, name = name, where = where, src = best }
        end
    end
    return out
end

-- The sell or auction line's figures for `unit` each, `made` per craft, `keep` of the sale kept
-- (1 at a vendor, 1 - the cut at the auction house), against the costs.
local function outcome(unit, made, costs, chance, keep)
    if not unit then return nil end
    local value = unit * made * keep
    local profit = not costs.partial and value - costs.total or nil
    return { unit = unit, value = value, profit = profit, perSkillUp = RC.ProfitPerSkillUp(profit, chance) }
end

-- The cost table: each reagent priced (vendor first, then auction), the priced total, and the sell
-- and auction lines. `card` carries made, madeMin, chance and the `waiting` list an unloaded made item
-- joins.
local function costs(card, facts)
    local k = { rows = {}, total = 0, unpriced = 0 }
    for _, r in ipairs(facts and facts.reagents or {}) do
        local unit, source = NS.Prices.Unit(r.item)
        local row = { itemID = r.item, count = r.count, unit = unit, source = source, total = unit and unit * r.count }
        if row.total then k.total = k.total + row.total else k.unpriced = k.unpriced + 1 end
        if source == "auction" then k.auctionData = true end
        k.rows[#k.rows + 1] = row
    end
    k.partial = k.unpriced > 0
    local made = card.made
    if made then
        if Compat.ItemSellPrice(made) == nil then
            card.waiting[#card.waiting + 1] = made
            NS.TreeModel:Request(made)
        end
        k.sell = outcome(NS.Prices.Sell(made), card.madeMin, k, card.chance, 1)
        k.auction = outcome(NS.Prices.Auction(made), card.madeMin, k, card.chance, 1 - NS.Constants.PRICES.AUCTION_CUT)
    end
    k.auctionData = k.auctionData == true or k.auction ~= nil
    return k
end

-- Who teaches the recipe, nil when it is learned. The teaching items' names the client has not cached
-- are asked for, as a made item is (see LATE DATA).
local function taughtBy(card)
    local t = NS.RecipeTaught.Get(card.recipeID)
    if not t then return nil end
    for _, id in ipairs(t.others or { t.itemID }) do
        if Compat.ItemName(id) == nil then
            card.waiting[#card.waiting + 1] = id
            NS.TreeModel:Request(id)
        end
    end
    return t
end

-- NS.Craft's crafts now, and what sub-crafts add on top (Possible - now).
local function crafts(recipeID)
    local e = NS.Craft:Evaluate(recipeID)
    local now = e and e.now or 0
    return now, math.max(0, (NS.Craft:Possible(recipeID) or 0) - now)
end

local profits, profitsFacts, profitsLoaded = {}, nil, nil   -- the profit memo (see the header)

--- Drop the profit memo (the events below and the stand-down do it on their own; tests and diagnostics).
function RC.ForgetProfits()
    profits = {}
end

-- Drop the profit memo when a price input moved: the recipe facts' version or ForeverDB's load.
local function syncProfits()
    local factsVersion, loaded = NS.RecipeFacts:Version(), NS.ForeverDB.IsLoaded() == true
    if factsVersion ~= profitsFacts or loaded ~= profitsLoaded then
        profits, profitsFacts, profitsLoaded = {}, factsVersion, loaded
    end
end

-- The best profit and its source: the auction house's when it has one, else the vendor's.
local function bestProfit(auction, sell)
    if auction ~= nil then return auction, "auction" end
    if sell ~= nil then return sell, "vendor" end
    return nil, nil
end

--- The profit per craft of `recipeID` (round 5b: the recipe list's row and its tooltip): { auction,
--- sell, best, bestSource, partial }, `auction` net of the house's cut and `sell` at a vendor, each nil
--- without its price or while a reagent is unpriced (`partial`); `best` the auction house's when it
--- has one, else the vendor's, `bestSource` "auction" or "vendor".
--- @param recipeID number
--- @return table
function RC.Profit(recipeID)
    syncProfits()
    local hit = profits[recipeID]
    if hit then return hit end
    local facts = NS.RecipeFacts:Get(recipeID)
    local card = { made = facts and facts.made, madeMin = math.max(1, tonumber(facts and facts.madeMin) or 1),
                   waiting = {} }
    local k = costs(card, facts)
    local auction = k.auction and k.auction.profit or nil
    local sell = k.sell and k.sell.profit or nil
    local best, source = bestProfit(auction, sell)
    local p = { auction = auction, sell = sell, best = best, bestSource = source, partial = k.partial }
    if #card.waiting == 0 then profits[recipeID] = p end
    return p
end

--- The recipe card for `recipeID` (see the header): { recipeID, name, made, madeMin, craftNow,
--- afterSub, taught, thresholds, skill, chance, sources, costs, waiting }.
--- @param recipeID number
--- @return table
function RC.Recipe(recipeID)
    local facts = NS.RecipeFacts:Get(recipeID)
    local card = { recipeID = recipeID, waiting = {},
                   name = facts and facts.name or L["Recipe %d"]:format(recipeID),
                   made = facts and facts.made, madeMin = math.max(1, tonumber(facts and facts.madeMin) or 1) }
    card.craftNow, card.afterSub = crafts(recipeID)
    card.taught = taughtBy(card)
    local t = Compat.RecipeSkillThresholds(recipeID)
    card.thresholds, card.skill = t, Compat.ProfessionSkill(recipeID)
    local learnable = t and card.skill and card.skill >= t.orange
    card.chance = learnable and RC.SkillUpChance(card.skill, t.yellow, t.gray) or nil
    card.sources = gatheredSources(facts)
    card.costs = costs(card, facts)
    return card
end

--- The reagent card's header facts for a tree node: { itemID, name, have, need }. Its Sources and
--- Used in lists are NS.ReagentCard's (round 3 R3); the card shows no price since R3, so none is read.
--- @param node table a NS.TreeModel node
--- @return table
function RC.Reagent(node)
    return { itemID = node.itemID, name = node.name, have = node.have or 0, need = node.need or 0 }
end

local target = NS.NewBusTarget()
if target then
    target:RegisterMessage(NS.MSG.FDB_LOADED, function()
        RC.ForgetZones()
        RC.ForgetProfits()
    end)
end

NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "ZONE_CHANGED_NEW_AREA", "OnCardZoneChanged" }
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "TRADE_SKILL_DATA_SOURCE_CHANGED", "OnCardSourceChanged" }

function NS.addon:OnCardZoneChanged()
    RC.ForgetZones()
    RC.ForgetProfits()
end
function NS.addon:OnCardSourceChanged() RC.ForgetProfits() end

NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = RC.ForgetProfits
