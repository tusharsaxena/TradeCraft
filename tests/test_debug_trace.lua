-- tests/test_debug_trace.lua — what the addon's flows write in the debug console
-- (debug-logging-§8 to §10; docs/debug-coverage/2026-12-30/ DC-1..DC-21): each action, refusal and
-- held step has one line naming its ids and its reason, an unchanged repeat adds none, and with
-- logging off nothing is written or built. Every id is invented (990000+).
local T = _G.TC_TEST
local test, assertTrue, assertEqual = T.test, T.assertTrue, T.assertEqual
local Core = dofile("tests/datacore_env.lua")
local TreeEnv = dofile("tests/tree_env.lua")

-- Logging on, a clean console, and every line from here on in write order ("[Tag] text"), read at the
-- sink. `log.n(text)` counts the lines holding `text`; `log.wipe()` forgets the lines, not the gates.
local function trace(NS)
    local D, log = NS.DebugLog, {}
    D:Clear()
    NS.State.debug = true
    local add = D.Add
    function D.Add(self, tag, msg, ...)
        log[#log + 1] = "[" .. tostring(tag) .. "] " .. tostring(msg)
        return add(self, tag, msg, ...)
    end
    function log.n(text)
        local n = 0
        for _, line in ipairs(log) do if line:find(text, 1, true) then n = n + 1 end end
        return n
    end
    function log.wipe() for i = #log, 1, -1 do log[i] = nil end end
    function log.all() return table.concat(log, "\n") end
    return log
end

-- Exactly `n` (1 by default) lines hold `text`.
local function wrote(log, text, n)
    assertEqual(log.n(text), n or 1, "'" .. text .. "' in:\n" .. log.all())
end

test("debug trace: no debug call builds its text before the gate", function()
    -- red under: tostring, SafeToString, table.concat or :format on an NS.Debug line that no
    -- NS.State.debug guards, at eight sites (DC-1): built with logging off too
    local bad = {}
    for _, path in ipairs(T.loadedAddonFiles) do
        local f = path:find("^libs/") == nil and io.open(path)
        local n, guard = 0, -9   -- the last line that tests the flag: it guards its own line and the next two
        for line in (f and f:lines() or function() end) do
            n = n + 1
            if line:find("NS.State.debug", 1, true) then guard = n end
            local eager = line:find("tostring(", 1, true) or line:find("SafeToString(", 1, true)
                or line:find("concat(", 1, true) or line:find("format(", 1, true)
            if eager and line:find("NS%.Debug%a*%(") and n - guard > 2
                and not line:find("^function NS") and not line:find("^%s*%-%-") then
                bad[#bad + 1] = path .. ":" .. n
            end
        end
        if f then f:close() end
    end
    assertEqual(table.concat(bad, ", "), "")
end)

test("debug trace: a handler of a shared event that raises is named with its error", function()
    -- red under: the line gone, or an error value the sink cannot read (DC-1's raw values)
    local c = Core.new(T)
    local log = trace(c.NS)
    c.NS.addon.OnKnownRefresh = function() error("bad list") end
    pcall(c.m.__fireEvent, "TRADE_SKILL_DATA_SOURCE_CHANGED")
    wrote(log, "[Init] TRADE_SKILL_DATA_SOURCE_CHANGED: OnKnownRefresh raised: ")
    wrote(log, "bad list")
    c.fake.restore()
end)

-- ── the data core (DC-2, DC-5, DC-15) ─────────────────────────────────────────────────────────

test("debug trace: the learned recipes say how many changed, or why nothing was recorded", function()
    -- red under: "learned set replaced" with no count, and three silent refusals (DC-2)
    local c = Core.new(T)
    local NS, m = c.NS, c.m
    local ready, linked, parent, ids = true, false, 164, { 990001, 990002 }
    m.C_TradeSkillUI = {
        IsTradeSkillReady = function() return ready end, IsTradeSkillLinked = function() return linked end,
        IsTradeSkillGuild = function() return false end,
        GetChildProfessionInfo = function() return parent and { parentProfessionID = parent } or nil end,
        GetAllRecipeIDs = function() return ids end, GetRecipeInfo = function(id) return { recipeID = id, learned = true } end,
    }
    local log = trace(NS)
    NS.Known:Refresh()
    wrote(log, "[Known] profession 164: 2 learned (was none)")
    ids = { 990001, 990002, 990003 }
    NS.Known:Refresh()
    wrote(log, "[Known] profession 164: 3 learned (was 2)")
    log.wipe()
    for _ = 1, 100 do NS.Known:Refresh() end
    assertEqual(#log, 0, "100 unchanged updates: " .. log.all())
    linked = true
    for _ = 1, 3 do NS.Known:Refresh() end
    wrote(log, "[Known] not recorded: a linked or guild view")
    linked, ready = false, false
    for _ = 1, 3 do NS.Known:Refresh() end
    wrote(log, "[Known] not recorded: the list is not ready")
    ready, parent = true, nil
    for _ = 1, 3 do NS.Known:Refresh() end
    wrote(log, "[Known] not recorded: the profession cannot be read")
    assertEqual(#log, 3, log.all())
    c.fake.restore()
end)

test("debug trace: a ForeverDB ask, its wait, its answer and its withdrawal pair up", function()
    -- red under: only "ForeverDB base: true nil" at the end of a load (DC-5)
    local c = TreeEnv.setup(T)
    local log = trace(c.NS)
    c.NS.Classify:RequestSources()
    c.NS.Classify:RequestSources()
    wrote(log, "[Data] ForeverDB asked for: loads on a later frame")
    c.m.__fireTimers()
    c.m.__fireTimers()
    wrote(log, "[Data] ForeverDB loaded")
    assertEqual(log.n("[Data]"), 2, log.all())
    c.done()
    c = TreeEnv.setup(T, { inCombat = true })
    log = trace(c.NS)
    c.NS.Classify:RequestSources()
    wrote(log, "[Data] ForeverDB asked for: waits for combat to end")
    c.NS.SetByPath("enabled", false)
    wrote(log, "[Data] ForeverDB request withdrawn")
    c.done()
end)

test("debug trace: a ForeverDB that cannot be had writes one line for 100 asks", function()
    -- red under: no line at all without ForeverDB installed (DC-5)
    local c = TreeEnv.setup(T, { preset = "missing" })
    local log = trace(c.NS)
    for _ = 1, 100 do c.NS.Classify:RequestSources() end
    wrote(log, "[Data] ForeverDB not available: missing")
    assertEqual(log.n("[Data]"), 1, log.all())
    c.done()
    c = TreeEnv.setup(T, { full = "loadfails" })
    log = trace(c.NS)
    c.NS.Classify:RequestSources(true)
    for _ = 1, 4 do c.m.__now = (c.m.__now or 0) + 0.05; c.m.__fireTimers() end
    for _ = 1, 100 do c.NS.Classify:RequestSources(true) end
    wrote(log, "[Data] ForeverDB_Full load failed: ")
    wrote(log, "[Data] ForeverDB_Full", 2)   -- the ask and its answer, and none for the asks refused after
    c.done()
end)

test("debug trace: the bank-and-alts source, held from login, and each error of it once", function()
    -- red under: no [Holdings] line, and a source that raises on every read passing for an empty one (DC-15)
    local c = Core.new(T)
    local NS, m = c.NS, c.m
    NS.DebugLog:SetEnabled(true)
    assertTrue(NS.DebugLog:FindLine("no source: the bags alone count") ~= nil, "held from the stand-up")
    local log = trace(NS)
    m.LootHistory = { API = { v1 = { IsAvailable = function() return true end,
        ItemCount = function() error("reshaped") end, HolderInfo = function() error("bad holder") end,
        Holders = function() return { "Me" } end, Holdings = function() return {} end } } }
    for id = 990100, 990199 do NS.Holdings:Elsewhere(id) end
    wrote(log, "[Holdings] counting with loothistory")
    wrote(log, "[Holdings] loothistory ItemCount failed: ")
    wrote(log, "reshaped")
    NS.Holdings:AccountItems()
    wrote(log, "[Holdings] loothistory HolderInfo failed: ")
    m.LootHistory = nil
    NS.Holdings:Source()
    wrote(log, "[Holdings] no source: the bags alone count")
    assertEqual(log.n("[Holdings]"), 4, log.all())
    c.fake.restore()
end)
