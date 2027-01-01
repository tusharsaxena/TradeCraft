local _, NS = ...
-- modules/Craftability.lua — NS.Craft, how many times a recipe can be crafted (the plan's M2, the
-- design's §6.2).
--
-- `now` is what the bags make alone: min over the recipe's slots of floor(have / count). When that is
-- 0, `extra` is what known sub-recipes add, found by SIMULATING consumption: the held mats go into a
-- working pool, the recipe is "crafted" N times at once, and a missing reagent is made from the pool
-- through known recipes that make it (their madeMin, so a count is never optimistic). Two
-- sub-recipes drawing on one held mat therefore never both count it. Every attempt works on a
-- scratch copy of the pool, so a failed attempt consumes nothing.
--
-- BATCHED, so the cost does not grow with the crafts: N crafts are one multiplied pass (each slot
-- needs count × N), a short reagent is made in ceil(short / madeMin) batches of one maker at once,
-- and N itself is found by bisection over 1..99 (try 99, then 1, then halve the gap). A second
-- maker is only bisected for its share when no single maker can make the whole shortfall.
--
-- Bounds (Review Focus 1): sub-recipes at most 4 deep below the recipe, at most 99 simulated crafts,
-- and three cycle guards: a recipe already on the current expansion path is never expanded again; an
-- item being made is never consumed or made again below itself (so a 1:1 pair such as two
-- transmutes making each other's reagent cannot "make" an item out of itself); and every simulation
-- has a step budget (MAX_STEPS passes), past which every attempt fails, so the answer is the best
-- count found so far, never an endless loop.
--
-- The answer is memoized per (recipe, bag generation, known-cache version, recipe-facts version): a
-- bag bump, a learned recipe or the live schematic replacing the library's re-evaluates. State:
-- "full" (now >= 1), "sub" (now 0, extra >= 1), "partial" (some slot holds something), "none".

NS.Craft = NS.Craft or {}
local Craft = NS.Craft

Craft.MAX_DEPTH = 4
Craft.MAX_CRAFTS = 99
Craft.MAX_STEPS = 5000   -- multiplied passes per simulation: a pathological tree stops here

local memo, possible, memoGen, memoKnown, memoFacts = {}, {}, -1, -1, -1
local owned, ownedKey = {}, nil   -- Craft:Owned's answers and the key they were made under

-- Where a simulation's pool is seeded from: the bags, or everything owned while Craft:Owned runs.
local function bagsOf(item) return NS.Counts:Have(item) end
local seed = bagsOf

local function copy(t)
    local out = {}
    for k, v in pairs(t) do out[k] = v end
    return out
end

local function commit(pool, scratch)
    for k, v in pairs(scratch) do pool[k] = v end
end

-- What the pool holds of `item`, seeded from the bags (or, for Craft:Owned, everything owned) on
-- first sight.
local function stock(pool, item)
    local n = pool[item]
    if n == nil then
        n = seed(item)
        pool[item] = n
    end
    return n
end

local craftN   -- forward: makeN and craftN recurse into each other

-- `facts` crafted `n` times out of a scratch copy of `pool`: the scratch on success, else nil.
local function probe(facts, pool, n, depth, ctx)
    local scratch = copy(pool)
    if craftN(facts, scratch, n, depth, ctx) then return scratch end
    return nil
end

-- The most batches in 1..`batches` that `facts` can make out of `pool`, with the scratch it leaves;
-- 0 when not even one. Tries all, then one, then halves the gap (feasibility is monotone in n).
local function bestBatches(facts, pool, batches, depth, ctx)
    local s = probe(facts, pool, batches, depth, ctx)
    if s then return batches, s end
    local lo, loS, hi = 0, nil, batches          -- lo feasible, hi not
    while hi - lo > 1 do
        local mid = (lo == 0) and 1 or math.floor((lo + hi) / 2)
        s = probe(facts, pool, mid, depth, ctx)
        if s then lo, loS = mid, s else hi = mid end
    end
    return lo, loS
end

-- The known makers of `item` this path may expand, as { facts, ... } paired with their spell ids.
local function usableMakers(item, ctx)
    local out = {}
    for _, maker in ipairs(NS.RecipeFacts:MakersOf(item)) do
        local facts = not ctx.seen[maker] and NS.Known:IsKnown(maker) and NS.RecipeFacts:Get(maker)
        if facts and facts.made == item and #facts.reagents > 0 then
            out[#out + 1] = { spell = maker, facts = facts, per = math.max(1, facts.madeMin or 1) }
        end
    end
    return out
end

-- Run one maker for up to `short` of its item; whole = only all of it. Answers what it made.
local function runMaker(m, item, short, pool, depth, ctx, whole)
    local batches = math.ceil(short / m.per)
    ctx.seen[m.spell] = true
    local b, s
    if whole then
        s = probe(m.facts, pool, batches, depth + 1, ctx)
        b = s and batches or 0
    else
        b, s = bestBatches(m.facts, pool, batches, depth + 1, ctx)
    end
    ctx.seen[m.spell] = nil
    if b == 0 then return 0 end
    commit(pool, s)
    pool[item] = stock(pool, item) + b * m.per
    return b * m.per
end

-- Make at least `short` more of `item` into `pool` through known makers: one maker for all of it if
-- any can, else each maker's share in ByMade order. Partial output is left in the pool; the caller
-- checks the stock.
local function makeN(item, short, pool, depth, ctx)
    if depth >= Craft.MAX_DEPTH or ctx.making[item] then return end
    local makers = usableMakers(item, ctx)
    if #makers == 0 then return end
    ctx.making[item] = true
    local done = false
    for _, m in ipairs(makers) do
        if runMaker(m, item, short, pool, depth, ctx, true) > 0 then done = true break end
    end
    if not done and #makers > 1 then
        for _, m in ipairs(makers) do
            short = short - runMaker(m, item, short, pool, depth, ctx, false)
            if short <= 0 then break end
        end
    end
    ctx.making[item] = nil
end

-- Craft `facts` `n` times out of `pool` (mutated), making what is missing; false if it cannot.
craftN = function(facts, pool, n, depth, ctx)
    ctx.steps = ctx.steps + 1
    if ctx.steps > Craft.MAX_STEPS then return false end
    for _, slot in ipairs(facts.reagents) do
        if ctx.making[slot.item] then return false end
        local need = slot.count * n
        local short = need - stock(pool, slot.item)
        if short > 0 then makeN(slot.item, short, pool, depth, ctx) end
        if stock(pool, slot.item) < need then return false end
        pool[slot.item] = pool[slot.item] - need
    end
    return true
end

--- How many times `recipeID` can be crafted out of `pool` (mutated), sub-crafting through known
--- recipes below `depth`, never expanding a recipe in `seen`. Internal; NS.Craft:Evaluate calls it.
--- @return integer crafts
function Craft:Simulate(recipeID, pool, depth, seen)
    local facts = NS.RecipeFacts:Get(recipeID)
    if not facts or #facts.reagents == 0 then return 0 end
    local ctx = { seen = seen or { [recipeID] = true }, making = {}, steps = 0 }
    local crafts, scratch = bestBatches(facts, pool, Craft.MAX_CRAFTS, depth or 0, ctx)
    if crafts > 0 then commit(pool, scratch) end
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

--- A recipe's craftability: { state, now, extra, satisfied, total }, memoized per bag generation,
--- known-cache version and recipe-facts version. Shared: a caller never edits it.
--- @param recipeID number
--- @return table
function Craft:Evaluate(recipeID)
    local gen, known, facts = NS.Counts:Generation(), NS.Known:Version(), NS.RecipeFacts:Version()
    if gen ~= memoGen or known ~= memoKnown or facts ~= memoFacts then
        memo, possible, memoGen, memoKnown, memoFacts = {}, {}, gen, known, facts
    end
    local e = memo[recipeID]
    if not e then
        e = evaluate(recipeID)
        memo[recipeID] = e
    end
    return e
end

--- How many crafts of `recipeID` are possible now, sub-crafts included: the tracker's and the tree
--- footer's question ("can I make N?"); the pip keeps Evaluate, which skips the simulation once the
--- bags make one. `extra` when now is 0 (Evaluate already simulated), else the simulated total, never
--- below now. The simulation pool starts from the whole bags, so its total already holds the direct
--- crafts. Memoized under Evaluate's key.
--- @param recipeID number
--- @return integer crafts
function Craft:Possible(recipeID)
    local e = Craft:Evaluate(recipeID)   -- refreshes the memo key first
    local p = possible[recipeID]
    if p == nil then
        if e.now >= 1 then
            p = math.max(e.now, Craft:Simulate(recipeID, {}, 0, { [recipeID] = true }))
        else
            p = e.extra
        end
        possible[recipeID] = p
    end
    return p
end

--- How many crafts of `recipeID` are possible from everything owned (TradeCraft #1, #3): the bags,
--- the bank and the other characters (NS.Holdings:Owned), sub-crafts included, the same simulation
--- as Possible with its pool seeded from the owned counts. NS.Holdings inactive: Possible. Memoized
--- per bag generation, holdings generation, known-cache and recipe-facts version.
--- @param recipeID number
--- @return integer crafts
function Craft:Owned(recipeID)
    if not NS.Holdings:Active() then return Craft:Possible(recipeID) end
    local key = table.concat({ NS.Counts:Generation(), NS.Holdings:Generation(), NS.Known:Version(),
                               NS.RecipeFacts:Version() }, ":")
    if key ~= ownedKey then owned, ownedKey = {}, key end
    local n = owned[recipeID]
    if n == nil then
        seed = function(item) return NS.Holdings:Owned(item) end
        local ok, v = pcall(Craft.Simulate, Craft, recipeID, {}, 0, { [recipeID] = true })
        seed = bagsOf
        if not ok and NS.State.debug then
            NS.DebugOnce("ownedCrafts" .. NS.SafeToString(v), "Holdings", "crafts of %s from everything owned failed: %s",
                recipeID, v)
        end
        n = ok and v or 0
        owned[recipeID] = n
    end
    return n
end
