local _, NS = ...
-- modules/Craftability.lua — NS.Craft, how many times a recipe can be crafted (the plan's M2, the
-- design's §6.2).
--
-- `now` is what the bags make alone: min over the recipe's slots of floor(have / count). When that is
-- 0, `extra` is what known sub-recipes add, found by SIMULATING consumption: the held mats go into a
-- working pool, the recipe is "crafted" again and again, and a missing reagent is made from the pool
-- through a known recipe that makes it (its madeMin, so a count is never optimistic). Two
-- sub-recipes drawing on one held mat therefore never both count it. Every attempt works on a
-- scratch copy of the pool, so a failed attempt consumes nothing.
--
-- Bounds (Review Focus 1): sub-recipes at most 4 deep below the recipe, at most 99 simulated crafts,
-- and a cycle guard: a recipe already on the current expansion path is never expanded again, so a
-- recipe that needs what it makes, or two recipes making each other's reagent, terminate.
--
-- The answer is memoized per (recipe, bag generation, known-cache version): a bag bump or a learned
-- recipe re-evaluates. State: "full" (now >= 1), "sub" (now 0, extra >= 1), "partial" (some slot
-- holds something), "none".

NS.Craft = NS.Craft or {}
local Craft = NS.Craft

Craft.MAX_DEPTH = 4
Craft.MAX_CRAFTS = 99

local memo, memoGen, memoKnown = {}, -1, -1

local function copy(t)
    local out = {}
    for k, v in pairs(t) do out[k] = v end
    return out
end

-- What the pool holds of `item`, seeded from the bags on first sight.
local function stock(pool, item)
    local n = pool[item]
    if n == nil then
        n = NS.Counts:Have(item)
        pool[item] = n
    end
    return n
end

local craftOnce   -- forward: makeOne and craftOnce recurse into each other

-- Make one batch of `item` into `pool` through the first known maker that succeeds; false if none.
local function makeOne(item, pool, depth, seen)
    for _, maker in ipairs(NS.RecipeFacts:MakersOf(item)) do
        local facts = not seen[maker] and NS.Known:IsKnown(maker) and NS.RecipeFacts:Get(maker)
        if facts and facts.made == item then
            local scratch = copy(pool)
            seen[maker] = true
            local ok = craftOnce(facts, scratch, depth + 1, seen)
            seen[maker] = nil
            if ok then
                for k, v in pairs(scratch) do pool[k] = v end
                pool[item] = stock(pool, item) + (facts.madeMin or 1)
                return true
            end
        end
    end
    return false
end

-- Craft `facts` once out of `pool` (mutated), making what is missing; false if it cannot.
craftOnce = function(facts, pool, depth, seen)
    for _, slot in ipairs(facts.reagents) do
        while stock(pool, slot.item) < slot.count do
            if depth >= Craft.MAX_DEPTH or not makeOne(slot.item, pool, depth, seen) then return false end
        end
        pool[slot.item] = pool[slot.item] - slot.count
    end
    return true
end

--- How many times `recipeID` can be crafted out of `pool` (mutated), sub-crafting through known
--- recipes below `depth`, never expanding a recipe in `seen`. Internal; NS.Craft:Evaluate calls it.
--- @return integer crafts
function Craft:Simulate(recipeID, pool, depth, seen)
    local facts = NS.RecipeFacts:Get(recipeID)
    if not facts or #facts.reagents == 0 then return 0 end
    local crafts = 0
    while crafts < Craft.MAX_CRAFTS do
        local scratch = copy(pool)
        if not craftOnce(facts, scratch, depth or 0, seen or { [recipeID] = true }) then break end
        for k, v in pairs(scratch) do pool[k] = v end
        crafts = crafts + 1
    end
    return crafts
end

-- now, satisfied slots, whether any slot holds something.
local function fromBags(facts)
    local now, satisfied, any = math.huge, 0, false
    for _, slot in ipairs(facts.reagents) do
        local have = NS.Counts:Have(slot.item)
        now = math.min(now, math.floor(have / slot.count))
        if have >= slot.count then satisfied = satisfied + 1 end
        if have > 0 then any = true end
    end
    return now, satisfied, any
end

local function evaluate(recipeID)
    local facts = NS.RecipeFacts:Get(recipeID)
    if not facts or #facts.reagents == 0 then
        return { state = "none", now = 0, extra = 0, satisfied = 0, total = 0 }
    end
    local now, satisfied, any = fromBags(facts)
    local e = { state = "full", now = now, extra = 0, satisfied = satisfied, total = #facts.reagents }
    if now >= 1 then return e end
    e.extra = Craft:Simulate(recipeID, {}, 0, { [recipeID] = true })
    e.state = (e.extra > 0 and "sub") or (any and "partial") or "none"
    return e
end

--- A recipe's craftability: { state, now, extra, satisfied, total }, memoized per bag generation and
--- known-cache version. Shared: a caller never edits it.
--- @param recipeID number
--- @return table
function Craft:Evaluate(recipeID)
    local gen, known = NS.Counts:Generation(), NS.Known:Version()
    if gen ~= memoGen or known ~= memoKnown then
        memo, memoGen, memoKnown = {}, gen, known
    end
    local e = memo[recipeID]
    if not e then
        e = evaluate(recipeID)
        memo[recipeID] = e
    end
    return e
end
