-- tests/test_craftability.lua — NS.Craft (modules/Craftability.lua): crafts from the bags now, the
-- pip state, and the extra crafts known sub-recipes make possible, by simulated consumption (the
-- plan's M2 algorithm; Review Focus 1).
local T = _G.TC_TEST
local test, assertEqual = T.test, T.assertEqual
local Core = dofile("tests/datacore_env.lua")
local I = Core.IDS

-- One invented recipe row: `reagents` is { [item] = count }.
local function rec(made, reagents, madeMin)
    return { skillLine = 186, min = 1, yellow = 10, gray = 20, made = made, madeMin = madeMin or (made and 1),
             madeMax = made and (madeMin or 1), reagents = reagents }
end

local function check(e, state, now, extra, satisfied, total)
    assertEqual(e.state, state, "state")
    assertEqual(e.now, now, "now")
    assertEqual(e.extra, extra, "extra")
    if satisfied then assertEqual(e.satisfied, satisfied, "satisfied") end
    if total then assertEqual(e.total, total, "total") end
end

test("craft: full ×N", function()
    -- red under: now from the first slot alone, or extra computed while bags suffice
    local c = Core.new(T)
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    check(c.NS.Craft:Evaluate(I.dagger), "full", 2, 0, 2, 2)
    c.fake.restore()
end)

test("craft: partial counts satisfied slots", function()
    -- red under: partial counting held slots instead of satisfied ones
    local c = Core.new(T)
    c.bags[I.bar], c.bags[I.herb] = 2, 0
    check(c.NS.Craft:Evaluate(I.dagger), "partial", 0, 0, 1, 2)
    c.bags[I.bar] = 1
    c.bump()
    check(c.NS.Craft:Evaluate(I.dagger), "partial", 0, 0, 0, 2)
    c.bags[I.bar] = 0
    c.bump()
    check(c.NS.Craft:Evaluate(I.dagger), "none", 0, 0, 0, 2)
    c.fake.restore()
end)

test("craft: sub +N via known sub-recipe", function()
    -- red under: no expansion, or the sub-recipe's output not added to the pool
    local c = Core.new(T)
    c.bags[I.herb], c.bags[I.ore] = 2, 4
    c.learn(I.smelt)
    check(c.NS.Craft:Evaluate(I.dagger), "sub", 0, 2, 1, 2)
    c.fake.restore()
end)

test("craft: unknown sub-recipe does not count", function()
    -- red under: MakersOf used without the Known filter
    local c = Core.new(T)
    c.bags[I.herb], c.bags[I.ore] = 2, 4
    check(c.NS.Craft:Evaluate(I.dagger), "partial", 0, 0, 1, 2)
    c.fake.restore()
end)

test("craft: Possible counts sub-crafts when the bags already make one", function()
    -- red under: Possible reading Evaluate's extra (0 whenever now >= 1), or adding now to the
    -- simulated total (the pool starts from the whole bags, so that double-counts)
    local c = Core.new(T)
    c.bags[I.bar], c.bags[I.herb], c.bags[I.ore] = 2, 3, 4
    c.learn(I.smelt)
    check(c.NS.Craft:Evaluate(I.dagger), "full", 1, 0)
    assertEqual(c.NS.Craft:Possible(I.dagger), 3, "one from the bars, two more from smelted ore")
    c.bags[I.bar], c.bags[I.ore] = 0, 4
    c.bump()
    assertEqual(c.NS.Craft:Possible(I.dagger), 2, "now 0: Possible is the simulated extra")
    assertEqual(c.NS.Craft:Possible(I.dagger), c.NS.Craft:Evaluate(I.dagger).extra)
    c.fake.restore()
end)

test("craft: shared reagent not double-counted", function()
    -- red under: each sub-recipe checked against the bags on its own (two sub-recipes each needing
    -- 1 of a held 1 would read +1)
    local X, Y, S, OUT = 990611, 990612, 990613, 990614
    local R, RX, RY = 990621, 990622, 990623
    local c = Core.new(T, { recipes = {
        [R]  = rec(OUT, { [X] = 1, [Y] = 1 }),
        [RX] = rec(X, { [S] = 1 }),
        [RY] = rec(Y, { [S] = 1 }),
    } })
    c.learn(RX, RY)
    c.bags[S] = 1
    check(c.NS.Craft:Evaluate(R), "none", 0, 0, 0, 2)   -- the bags hold neither slot's item
    c.bags[S] = 2
    c.bump()
    check(c.NS.Craft:Evaluate(R), "sub", 0, 1)
    c.fake.restore()
end)

test("craft: uses madeMin", function()
    -- red under: madeMax (3 per craft) read instead of madeMin (2)
    local OUT, R = 990631, 990632
    local recipes = dofile("tests/_kit/mock_recipes.lua").fixture()
    recipes[R] = rec(OUT, { [I.potionItem] = 3 })
    local c = Core.new(T, { recipes = recipes })
    c.learn(I.potion)
    c.bags[I.herb], c.bags[I.vial] = 2, 1
    check(c.NS.Craft:Evaluate(R), "none", 0, 0)
    c.bags[I.herb], c.bags[I.vial] = 4, 2
    c.bump()
    check(c.NS.Craft:Evaluate(R), "sub", 0, 1)
    c.fake.restore()
end)

test("craft: cycle terminates", function()
    -- red under: a missing cycle guard (the recursion never ends) or a guard that leaks between
    -- attempts (Review Focus 1)
    local c = Core.new(T)
    c.learn(I.cycleA, I.cycleB)
    check(c.NS.Craft:Evaluate(I.cycleA), "none", 0, 0)
    c.bags[I.dustA] = 1
    c.bump()
    -- dustA -> dustB through cycleB once; making dustA again needs cycleA itself, which is skipped
    check(c.NS.Craft:Evaluate(I.cycleA), "sub", 0, 1)
    c.fake.restore()
end)

test("craft: a recipe that needs what it makes terminates finite", function()
    -- red under: the recipe expanding into itself
    local Z, R = 990641, 990642
    local c = Core.new(T, { recipes = { [R] = rec(Z, { [Z] = 1 }, 2) } })
    c.learn(R)
    check(c.NS.Craft:Evaluate(R), "none", 0, 0)
    c.bags[Z] = 1
    c.bump()
    check(c.NS.Craft:Evaluate(R), "full", 1, 0)
    c.fake.restore()
end)

-- A chain of `n` sub-recipes: TOP needs item 1, recipe k makes item k from item k+1, and item n+1
-- is the raw item the bags hold.
local function chain(n)
    local recipes, spells = {}, {}
    local TOP, RAW = 990700, 990650 + n + 1
    recipes[TOP] = rec(990699, { [990651] = 1 })
    for k = 1, n do
        recipes[990700 + k] = rec(990650 + k, { [990650 + k + 1] = 1 })
        spells[#spells + 1] = 990700 + k
    end
    return recipes, spells, TOP, RAW
end

test("craft: depth cap 4", function()
    -- red under: no cap, or a cap off by one either way
    local recipes, spells, TOP, RAW = chain(4)
    local c = Core.new(T, { recipes = recipes })
    c.learn(unpack(spells))
    c.bags[RAW] = 1
    check(c.NS.Craft:Evaluate(TOP), "sub", 0, 1)   -- four sub-recipes deep: in reach
    c.fake.restore()
    recipes, spells, TOP, RAW = chain(5)
    c = Core.new(T, { recipes = recipes })
    c.learn(unpack(spells))
    c.bags[RAW] = 1
    check(c.NS.Craft:Evaluate(TOP), "none", 0, 0)   -- five deep: past the cap
    c.fake.restore()
end)

test("craft: the simulation stops at 99 crafts", function()
    -- red under: an uncapped loop
    local c = Core.new(T)
    c.bags[I.herb], c.bags[I.ore] = 1000, 1000
    c.learn(I.smelt)
    check(c.NS.Craft:Evaluate(I.dagger), "sub", 0, 99)
    c.fake.restore()
end)

test("craft: memo invalidates on generation bump", function()
    -- red under: no memo (a second evaluation re-reads the bags), or a memo the bump leaves standing
    local c = Core.new(T)
    c.bags[I.bar], c.bags[I.herb] = 2, 1
    local first = c.NS.Craft:Evaluate(I.dagger)
    check(first, "full", 1, 0)
    c.bags[I.bar], c.bags[I.herb] = 6, 3
    assertEqual(c.NS.Craft:Evaluate(I.dagger), first, "the same generation answers the memo")
    c.bump()
    check(c.NS.Craft:Evaluate(I.dagger), "full", 3, 0)
    c.fake.restore()
end)

test("craft: a known-recipe change invalidates the memo too", function()
    -- red under: a memo keyed by the generation alone
    local c = Core.new(T)
    c.bags[I.herb], c.bags[I.ore] = 2, 4
    check(c.NS.Craft:Evaluate(I.dagger), "partial", 0, 0)
    c.learn(I.smelt)
    check(c.NS.Craft:Evaluate(I.dagger), "sub", 0, 2)
    c.fake.restore()
end)

test("craft: a recipe with no facts is none, and Simulate takes a caller's pool", function()
    -- red under: a nil facts read, or Simulate ignoring the pool it is handed
    local c = Core.new(T)
    check(c.NS.Craft:Evaluate(990999), "none", 0, 0, 0, 0)
    c.learn(I.smelt)
    local pool = { [I.ore] = 2, [I.herb] = 1, [I.bar] = 0 }
    assertEqual(c.NS.Craft:Simulate(I.dagger, pool, 0, { [I.dagger] = true }), 1)
    assertEqual(pool[I.ore], 0, "the pool is consumed")
    c.fake.restore()
end)

-- Run `fn` with an instruction-count guard, so a simulation that never returns fails the case
-- instead of hanging the suite.
local function bounded(fn, limit)
    local over = false
    debug.sethook(function() over = true; error("instruction budget exhausted", 2) end, "", limit or 5e7)
    local ok, err = pcall(fn)
    debug.sethook()
    if over or not ok then error("did not return: " .. tostring(err), 2) end
end

test("craft: a 1:1 cycle with some of the item held terminates with no gain", function()
    -- red under: a sub-craft that consumes the item it is making (Y -> X -> Y "succeeds" with no net
    -- gain and the slot loop never ends)
    local X, Y, OUT = 990651, 990652, 990653
    local TOP, A, B = 990661, 990662, 990663
    local c = Core.new(T, { recipes = {
        [TOP] = rec(OUT, { [Y] = 2 }),
        [A]   = rec(Y, { [X] = 1 }),     -- X -> Y
        [B]   = rec(X, { [Y] = 1 }),     -- Y -> X
    } })
    c.learn(A, B)
    c.bags[Y] = 1
    bounded(function() check(c.NS.Craft:Evaluate(TOP), "partial", 0, 0, 0, 1) end)
    c.bags[X] = 1                       -- one X really adds one Y
    c.bump()
    bounded(function() check(c.NS.Craft:Evaluate(TOP), "sub", 0, 1) end)
    c.fake.restore()
end)

test("craft: a transmute pair (each half makes the other's reagent) counts only real gains", function()
    -- red under: the pair looping, or the other essence not converted through its known half
    local U, W, OUT = 990671, 990672, 990673
    local P, TUW, TWU = 990681, 990682, 990683
    local c = Core.new(T, { recipes = {
        [P]   = rec(OUT, { [U] = 3 }),
        [TUW] = rec(W, { [U] = 1 }),    -- transmute U -> W
        [TWU] = rec(U, { [W] = 1 }),    -- transmute W -> U
    } })
    c.learn(TUW, TWU)
    c.bags[U] = 2
    bounded(function() check(c.NS.Craft:Evaluate(P), "partial", 0, 0) end)
    c.bags[W] = 5
    c.bump()
    bounded(function() check(c.NS.Craft:Evaluate(P), "sub", 0, 2) end)   -- 2 + 5 converted = 7 U
    c.fake.restore()
end)

test("craft: a sub-recipe whose yield reads 0 counts as 1, never as free or endless", function()
    -- red under: madeMin 0 used as the batch size (a division by zero, or reagents burnt for nothing)
    local S, X, OUT = 990691, 990692, 990693
    local TOP, RX = 990694, 990695
    local c = Core.new(T, { recipes = {
        [TOP] = rec(OUT, { [X] = 2 }),
        [RX]  = rec(X, { [S] = 1 }, 0),
    } })
    c.learn(RX)
    c.bags[S] = 2
    bounded(function() check(c.NS.Craft:Evaluate(TOP), "sub", 0, 1) end)
    c.fake.restore()
end)

test("craft: past the step budget every attempt fails, so the answer stays finite", function()
    -- red under: no budget, or a budget that raises instead of ending the simulation
    local c = Core.new(T)
    c.bags[I.herb], c.bags[I.ore] = 1000, 1000
    c.learn(I.smelt)
    c.NS.Craft.MAX_STEPS = 1
    check(c.NS.Craft:Evaluate(I.dagger), "partial", 0, 0)
    c.NS.Craft.MAX_STEPS = 5000
    c.fake.restore()
end)

test("craft: the batched simulation crafts as the unit one did with two makers", function()
    -- red under: a maker that cannot make the whole shortfall blocking the second one's share
    local S1, S2, X, OUT = 990751, 990752, 990753, 990754
    local TOP, M1, M2 = 990761, 990762, 990763
    local c = Core.new(T, { recipes = {
        [TOP] = rec(OUT, { [X] = 1 }),
        [M1]  = rec(X, { [S1] = 1 }),
        [M2]  = rec(X, { [S2] = 1 }),
    } })
    c.learn(M1, M2)
    c.bags[S1], c.bags[S2] = 3, 4
    check(c.NS.Craft:Evaluate(TOP), "sub", 0, 7)
    c.fake.restore()
end)

test("craft: the real recipe table evaluates every recipe within budget", function()
    -- red under: a simulation whose cost grows with the crafts (the unit-at-a-time pass took seconds
    -- here with 5,000 of each raw mat), or one that hangs on the real table's cycles
    local c = Core.new(T)
    c.fake.restore()                                   -- the generated WoW Forever table
    local R = c.NS.Recipes
    R.Get(0)
    local recipes = rawget(R, "__built") and R.__built.recipes or {}
    local spells = {}
    for spell, rec_ in pairs(recipes) do
        spells[#spells + 1] = spell
        for item in pairs(rec_.reagents or {}) do
            if #R.ByMade(item) == 0 then c.bags[item] = 5000 end
        end
    end
    assertEqual(#spells > 2000, true, "the real table is installed")
    c.learn(unpack(spells))
    local t0 = os.clock()
    bounded(function()
        for _, spell in ipairs(spells) do c.NS.Craft:Evaluate(spell) end
    end, 2e9)
    local ms = (os.clock() - t0) * 1000
    assertEqual(ms < 1500, true, ("every recipe once took %.0f ms"):format(ms))
end)
