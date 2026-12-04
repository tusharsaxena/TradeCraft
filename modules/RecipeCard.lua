local _, NS = ...
-- modules/RecipeCard.lua — NS.RecipeCard, the pure model behind the Recipe tree's right pane (v0.2.0's
-- M5, its spec 5, option 1A). Nothing here draws: modules/TreeCard.lua paints what these answer.
--
-- THE RECIPE CARD (RC.Recipe) answers, for one recipe: its name and what it makes, the craft counts
-- (NS.Craft's now and what sub-crafts add), the skill thresholds (Compat.RecipeSkillThresholds: the
-- client's recipe info first, else LibKa0s-Recipes-1.0), the player's skill in the recipe's own
-- profession (Compat.ProfessionSkill, nil for another profession's recipe), the skill-up chance, the
-- crafted item's Use text, one source line per gathered reagent (ForeverDB, only while it is loaded)
-- and the cost table: each reagent priced vendor first, then auction (NS.Prices.Unit), the total of the
-- priced ones, and the sell and auction lines with their profit per craft and per skill-up.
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
-- tree); a Use spell whose description is not loaded yet is `useSpell` (the painter waits on it
-- through Compat.OnSpellLoad).
--
-- THE REAGENT CARD (RC.Reagent) answers held and needed, the node's sources (NS.TreeView.SourcesFor,
-- with their waypoints), its unit price and the recipes that use it. Nothing here loads ForeverDB,
-- and nothing is stored.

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

-- The best gathering row among `src` (a node, a skin or a drop, by chance), or nil.
local GATHER_KINDS = { object = true, skinning = true, drop = true }
local function bestGather(src)
    local best
    for _, s in ipairs(src) do
        if GATHER_KINDS[s.kind] and s.name and (not best or (s.chance or 0) > (best.chance or 0)) then best = s end
    end
    return best
end

-- One source line per gathered reagent: "<item>: <its best gathering source>", else its subtype.
local function gatheredSources(facts)
    local out = {}
    for _, r in ipairs(facts and facts.reagents or {}) do
        local kind, sub = NS.Classify:Primary(r.item)
        local src = kind == "gathered" and NS.Classify:Sources(r.item)
        if src then
            local best = bestGather(src)
            local name = Compat.ItemName(r.item) or L["Loading item %d"]:format(r.item)
            local where = best and best.name or NS.Format.SubLabel(sub)
            out[#out + 1] = { itemID = r.item, text = L["%s: %s"]:format(name, where), src = best }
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
-- and auction lines.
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

-- NS.Craft's crafts now, and what sub-crafts add on top (Possible - now).
local function crafts(recipeID)
    local e = NS.Craft:Evaluate(recipeID)
    local now = e and e.now or 0
    return now, math.max(0, (NS.Craft:Possible(recipeID) or 0) - now)
end

--- The recipe card for `recipeID` (see the header): { recipeID, name, made, madeMin, craftNow,
--- afterSub, thresholds, skill, chance, useText, useSpell, sources, costs, waiting }.
--- @param recipeID number
--- @return table
function RC.Recipe(recipeID)
    local facts = NS.RecipeFacts:Get(recipeID)
    local card = { recipeID = recipeID, waiting = {},
                   name = facts and facts.name or L["Recipe %d"]:format(recipeID),
                   made = facts and facts.made, madeMin = math.max(1, tonumber(facts and facts.madeMin) or 1) }
    card.craftNow, card.afterSub = crafts(recipeID)
    local t = Compat.RecipeSkillThresholds(recipeID)
    card.thresholds, card.skill = t, Compat.ProfessionSkill(recipeID)
    local learnable = t and card.skill and card.skill >= t.orange
    card.chance = learnable and RC.SkillUpChance(card.skill, t.yellow, t.gray) or nil
    if card.made then card.useText, card.useSpell = Compat.ItemUseText(card.made) end
    if card.useText then card.useSpell = nil end
    card.sources = gatheredSources(facts)
    card.costs = costs(card, facts)
    return card
end

-- How many recipes use `itemID` (LibKa0s-Recipes-1.0's ByReagent), and how many of them are known.
local function usedIn(itemID)
    local list = itemID and NS.Recipes.ByReagent(itemID) or {}
    local known = 0
    for _, spell in ipairs(list) do if NS.Known:IsKnown(spell) then known = known + 1 end end
    return #list, known
end

--- The reagent card for a tree node: { itemID, name, have, need, sources (NS.TreeView.SourcesFor's
--- lines), unit, source, usedIn, known }.
--- @param node table a NS.TreeModel node
--- @return table
function RC.Reagent(node)
    local card = { itemID = node.itemID, name = node.name, have = node.have or 0, need = node.need or 0,
                   sources = NS.TreeView.SourcesFor(node) }
    if node.itemID then card.unit, card.source = NS.Prices.Unit(node.itemID) end
    card.usedIn, card.known = usedIn(node.itemID)
    return card
end
