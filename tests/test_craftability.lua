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
