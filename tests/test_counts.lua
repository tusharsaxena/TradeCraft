-- tests/test_counts.lua — NS.Counts (modules/Counts.lua): the bag count, its per-generation cache, the
-- debounced generation bump and the secret guard (the plan's M2; Review Focus 3).
local T = _G.TC_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue
local Core = dofile("tests/datacore_env.lua")

local ORE = 990201

-- Every BAGS_CHANGED payload sent on `NS`'s bus while `fn` runs.
local function bagsMessages(NS, fn)
    local target, got = NS.NewBusTarget(), {}
    target:RegisterMessage(NS.MSG.BAGS_CHANGED, function(_, gen) got[#got + 1] = gen end)
    fn()
    target:UnregisterAllMessages()
    return got
end

test("counts: Have reads the bags only, and answers 0 for nil", function()
    -- red under: GetItemCount(id, true) (bank included), or nil passed through
    local c = Core.new(T)
    c.bags[ORE] = 7
    assertEqual(c.NS.Counts:Have(ORE), 7)
    assertEqual(c.countCalls[1].bank, false, "the bank flag is false: bags only")
    assertEqual(c.NS.Counts:Have(990299), 0, "an item the bags do not hold is 0")
    assertEqual(c.NS.Counts:Have(nil), 0, "a nil id is 0")
    c.fake.restore()
end)

test("counts: secret value → 0", function()
    -- red under: a count compared or returned without the IsSecret guard (the kit's secret raises)
    local restore = T.kit.installSecretValue()
    local c = Core.new(T)
    c.bags[ORE] = T.secret(5)
    local ok, n = pcall(function() return c.NS.Counts:Have(ORE) end)
    restore()
    c.fake.restore()
    assertTrue(ok, "Have raised on a secret count: " .. tostring(n))
    assertEqual(n, 0)
end)

test("counts: a count is cached for its generation and re-read after the bump", function()
    -- red under: no cache (a second read calls the API), or a cache the bump does not clear
    local c = Core.new(T)
    c.bags[ORE] = 2
    assertEqual(c.NS.Counts:Have(ORE), 2)
    c.bags[ORE] = 9
    assertEqual(c.NS.Counts:Have(ORE), 2, "the same generation answers the cached count")
    assertEqual(#c.countCalls, 1, "one API read per item per generation")
    c.bump()
    assertEqual(c.NS.Counts:Have(ORE), 9, "the bump clears the cache")
    c.fake.restore()
end)

test("counts: debounce: 10 BAG_UPDATE_DELAYED in 0.1s → one generation bump", function()
    -- red under: a bump per event, or a bump with no timer (Review Focus 3)
    local c = Core.new(T)
    local NS, m = c.NS, c.m
    local before = NS.Counts:Generation()
    local sent = bagsMessages(NS, function()
        for _ = 1, 10 do
            m.__now = m.__now + 0.01
            m.__fireEvent("BAG_UPDATE_DELAYED")
        end
        assertEqual(NS.Counts:Generation(), before, "nothing bumps before the debounce fires")
        m.__fireTimers()
        m.__fireTimers()
    end)
    assertEqual(NS.Counts:Generation(), before + 1, "exactly one bump")
    assertEqual(#sent, 1, "exactly one BAGS_CHANGED")
    assertEqual(sent[1], before + 1, "the payload is the new generation")
    c.fake.restore()
end)

test("counts: debounce: a bag-update storm in combat runs one recompute per window", function()
    -- red under: a combat path that bumps per event (Review Focus 3)
    local c = Core.new(T, { inCombat = true })
    local NS, m = c.NS, c.m
    local before = NS.Counts:Generation()
    for _ = 1, 50 do m.__fireEvent("BAG_UPDATE_DELAYED") end
    m.__fireTimers()
    for _ = 1, 50 do m.__fireEvent("BAG_UPDATE_DELAYED") end
    m.__fireTimers()
    assertEqual(NS.Counts:Generation(), before + 2, "two windows, two bumps")
    c.fake.restore()
end)

test("counts: the debounce window is 0.2 s and a bump runs in the bags perf bracket", function()
    -- red under: another delay, or a bump outside a `bags` bracket
    local c = Core.new(T)
    local NS, m = c.NS, c.m
    m.__fireEvent("BAG_UPDATE_DELAYED")
    local pending
    for _, t in ipairs(m.__timers) do pending = t end
    assertTrue(pending ~= nil, "a timer is armed")
    assertEqual(pending.delay, 0.2)
    local P, seen = NS.Perf, {}
    local realNote = P.Note
    P.Note = function(key) seen[key] = (seen[key] or 0) + 1 end
    P.on = true
    m.__fireTimers()
    P.on = false
    P.Note = realNote
    assertEqual(seen.bags, 1, "one bags note per bump")
    c.fake.restore()
end)

test("counts: the stand-down cancels a pending bump, and the stand-up starts a new generation", function()
    -- red under: a timer that survives the stand-down, or a stale cache after the stand-up
    local c = Core.new(T)
    local NS, m = c.NS, c.m
    c.bags[ORE] = 1
    assertEqual(NS.Counts:Have(ORE), 1)
    m.__fireEvent("BAG_UPDATE_DELAYED")
    local before = NS.Counts:Generation()
    NS.SetByPath("enabled", false)
    m.__fireTimers()
    assertEqual(NS.Counts:Generation(), before, "the pending bump was canceled")
    c.bags[ORE] = 4
    NS.SetByPath("enabled", true)
    assertTrue(NS.Counts:Generation() > before, "the stand-up starts a new generation")
    assertEqual(NS.Counts:Have(ORE), 4, "and the cache is fresh")
    m.__fireEvent("BAG_UPDATE_DELAYED")
    m.__fireTimers()
    assertTrue(NS.Counts:Generation() > before + 1, "a later storm arms a new timer")
    c.fake.restore()
end)
