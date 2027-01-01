-- tests/test_diagnostics.lua — this addon's sections of the diagnostics report (debug-logging-§14).
-- The dispatcher contract is the kit's test_diagnostics_contract.
local T = _G.TC_TEST
local NS = T.NS
local test, assertTrue, assertEqual, assertFalse = T.test, T.assertTrue, T.assertEqual, T.assertFalse

-- Each report line is { tag, text }.
local I_ORE = dofile("tests/_kit/mock_foreverdb.lua").IDS.ore

local function flat(report)
    local out = {}
    for i, line in ipairs(report.lines) do out[i] = tostring(line[1]) .. " " .. tostring(line[2]) end
    return table.concat(out, "\n")
end

test("diagnostics: the report carries this addon's sections and raises in none", function()
    local text = flat(NS.DebugLog:BuildDiagnostics())
    for _, needle in ipairs({ "schema stored=", "profile=", "enabled=", "tree shown=", "bar shown=", "foreverDB:", "probe:", "recipe list: attached=", "reagent badges: attached=", "skin engine=",
                              "rejected events" }) do
        assertTrue(text:find(needle, 1, true) ~= nil, "missing '" .. needle .. "' in:\n" .. text)
    end
    assertTrue(not text:find("raised", 1, true), "a section raised:\n" .. text)
end)

test("diagnostics: stood down, the state section says so and reads nothing else", function()
    NS.SetByPath("enabled", false)
    local text = flat(NS.DebugLog:BuildDiagnostics())
    NS.SetByPath("enabled", true)
    assertTrue(text:find("stood down: runtime state released", 1, true) ~= nil, text)
    assertTrue(text:find("tree shown=", 1, true) == nil, "the state section read the window while stood down")
end)

test("diagnostics: the data section reads ForeverDB's state without loading it", function()
    local FDB = dofile("tests/_kit/mock_foreverdb.lua")
    local fake
    local NS2 = T.enableAddon{ mock = function(mm) fake = FDB.install(mm, { preset = "present" }) end }
    local text = flat(NS2.DebugLog:BuildDiagnostics())
    assertTrue(text:find("foreverDB: present=", 1, true) ~= nil, text)
    assertTrue(text:find("fullDB=tree", 1, true) ~= nil, text)
    -- red under: a report that loads ForeverDB to describe it (clients-§11)
    assertTrue(fake.loads == 0, "the report loaded ForeverDB " .. tostring(fake.loads) .. " time(s)")
end)

test("diagnostics: each ForeverDB load's time and memory, and this addon's idle wish (performance-§14)", function()
    -- red under: no ScheduleLoad at the stand-up (the library prints no load line), or a load the
    -- report cannot account for (PL-R-TradeCraft SCHED)
    local FDB = dofile("tests/_kit/mock_foreverdb.lua")
    local fake
    local NS2, _, m = T.enableAddon{ mock = function(mm) fake = FDB.install(mm, { preset = "present", client = "forever" }) end }
    local text = flat(NS2.DebugLog:BuildDiagnostics())
    assertTrue(text:find("ForeverDB load: moment=idle", 1, true) ~= nil, text)
    NS2.Classify:RequestSources()
    m.__fireTimers()
    assertEqual(fake.loads, 1, "the scheduler loaded the base")
    text = flat(NS2.DebugLog:BuildDiagnostics())
    assertTrue(text:find("base [%d]+ ms %+[%d.]+ MB %(use%)") ~= nil or text:find("base %+[%d.]+ MB %(use, no clock%)") ~= nil,
        "the base load's time and memory:\n" .. text)
    fake.restore()
end)

test("diagnostics sections", function()
    -- red under: a report without the design's sections (ForeverDB status, the recipe table's build,
    -- cache sizes, hooks attached, coexisting addons detected), or with them out of order
    local names = {}
    for i, s in ipairs(NS.Diagnostics.Sections()) do names[i] = s[1] end
    assertEqual(table.concat(names, ","), "identity,settings,state,data,caches,integrations,coexisting,skin,timing,rejected")
    local text = flat(NS.DebugLog:BuildDiagnostics())
    for _, needle in ipairs({ "recipes: library=", "build=", "tooltipWarm=", "caches: known=", "tooltip memo=",
                              "shopping=", "tracked=", "tooltip hook=", "coexisting: ", "TomTom=", "Auctionator=",
                              "ForeverDB=", "SkillUpForever=", "LootHistory=", "Syndicator=",
                              "holdings: source=nil active=false" }) do
        assertTrue(text:find(needle, 1, true) ~= nil, "missing '" .. needle .. "' in:\n" .. text)
    end
    assertTrue(not text:find("raised", 1, true), "a section raised:\n" .. text)
end)

test("diagnostics: the caches and the recipe table are read, never built", function()
    -- red under: a report that builds the recipe index to count it (LibKa0s-Recipes builds on the
    -- first lookup), or one that loads ForeverDB
    local MR = dofile("tests/_kit/mock_recipes.lua")
    local NS2, _, m = T.enableAddon()
    local fake = MR.install(m)
    local text = flat(NS2.DebugLog:BuildDiagnostics())
    assertEqual(fake.builds, 0, "the report built the recipe index")
    assertTrue(text:find("tooltipWarm=false count=unknown", 1, true) ~= nil, text)
    m.__fireEvent("PLAYER_ENTERING_WORLD")   -- the idle slot: the tooltip warms the index out of combat
    m.__fireTimers()
    m.__fireTimers()
    text = flat(NS2.DebugLog:BuildDiagnostics())
    assertTrue(text:find("tooltipWarm=true count=7", 1, true) ~= nil, "once warm, the count is read: " .. text)
    fake.restore()
end)

test("diagnostics: an index another module built reads count=unknown, never 'not built'", function()
    -- red under: a line that claims the index is not built when the tree (or the badges, or the
    -- recipe list) built it through its first lookup while the tooltip had not warmed it
    local MR = dofile("tests/_kit/mock_recipes.lua")
    local NS2, _, m = T.enableAddon()
    local fake = MR.install(m)
    NS2.Recipes.Get(0)   -- a first lookup from outside the tooltip
    assertEqual(fake.builds, 1, "the index is built")
    assertFalse(NS2.Tooltip.Indexed(), "the tooltip has not warmed it")
    local text = flat(NS2.DebugLog:BuildDiagnostics())
    assertTrue(text:find("tooltipWarm=false count=unknown", 1, true) ~= nil, text)
    assertTrue(text:find("not built", 1, true) == nil, "no claim the index is not built: " .. text)
    fake.restore()
end)

test("diagnostics: the report reconciles no shopping entry, hooks no Holdings source and arms no timer", function()
    -- red under: the state section's #NS.Shopping:List() (a reconcile that drops a bags-covered
    -- entry with no SHOP_CHANGED) and the integrations section's H:Source() / H:Active() (a source
    -- that turned ready hooked and a debounced bump armed) (2026-12-08 TC-30)
    local E = dofile("tests/shopping_env.lua")
    local c = E.setup({})
    local NS2 = c.NS
    NS2.Shopping:Add(E.KIT, 1)
    local stored = #NS2.db.char.shopping
    assertTrue(stored > 0, "the kit's mats are listed")
    c.m.__fireTimers()
    -- the bags now cover the ore, read straight through (no bag event, so no surface refresh
    -- reconciles first): a reconcile in the report is the only thing that can drop the entry
    local have = NS2.Counts.Have
    NS2.Counts.Have = function(self, id) if id == I_ORE then return 3 end return have(self, id) end
    c.m.Syndicator = { API = { IsReady = function() return true end,
        GetCurrentCharacter = function() return "Me-Realm" end,
        GetInventoryInfoByItemID = function() return { characters = {}, guilds = {}, warband = { 0 } } end } }
    local text = flat(NS2.DebugLog:BuildDiagnostics())
    assertTrue(not text:find("raised", 1, true), "a section raised:\n" .. text)
    assertTrue(text:find("holdings: source=syndicator active=true", 1, true) ~= nil, text)
    assertEqual(#NS2.db.char.shopping, stored, "the report removed a stored shopping entry")
    assertEqual(#c.m.__timers(), 0, "the report armed a timer")
    NS2.Counts.Have = have
    c.done()
end)

test("debug console: titled TradeCraft - Debug (owner ruling 7); the report's markers keep the full brand", function()
    -- red under: the console titled "Ka0s TradeCraft — Debug" (C.BRAND and the library's own suffix)
    NS.DebugLog:Show()
    local f = NS.DebugLog._frameForTest
    assertTrue(f ~= nil, "the console was built")
    assertEqual(f.titleText, "TradeCraft - Debug")
    assertEqual(f.title:GetText(), "TradeCraft - Debug")
    NS.DebugLog:Hide()
    local text = flat(NS.DebugLog:BuildDiagnostics())
    assertTrue(text:find("Ka0s TradeCraft", 1, true) ~= nil,
        "the diagnostics markers are settings/system text: they keep C.BRAND:\n" .. text)
    assertTrue(text:find("TradeCraft - Debug", 1, true) == nil, "and never the window title")
end)

-- PL-R-TradeCraft MEASURE (performance-§13, LibKa0s#149): the Recipe tree's, the shopping list's and the
-- tracker's opens each write one TIMING line in the debug console, `(first)` on the first, and the
-- diagnostics' timing section counts them.
test("diagnostics: the tree, shopping list and tracker opens write TIMING lines and the timing section counts them", function()
    -- red under: an open with no timer (the owner cannot read its first-open ms in game), a bag
    -- change writing a line, or no timing section in the report
    local Env = dofile("tests/tree_env.lua")
    local c = Env.setup(T)
    local NS2 = c.NS
    NS2.State.debug = true
    local D = NS2.DebugLog
    NS2.RecipeTree.ShowRecipe(990001)
    assertTrue(D:FindLine("Recipe tree open (first): ") ~= nil, "the tree's first open")
    NS2.RecipeTree.Hide()
    NS2.RecipeTree.Show()
    assertTrue(D:FindLine("Recipe tree open: ") ~= nil, "a reopen, no longer first")
    NS2.ShoppingWindow.Show({})
    assertTrue(D:FindLine("Shopping list open (first): ") ~= nil, "the shopping list's open")
    NS2.db.char = NS2.db.char or { tracked = {} }
    NS2.Tracker:Add(990304, 1)
    assertTrue(D:FindLine("Tracker open (first): ") ~= nil, "the tracker's open")
    local n = #D.buffer
    c.bump()
    local wrote = false
    for i = n + 1, #D.buffer do
        if tostring(D.buffer[i]):find("Tracker open", 1, true) then wrote = true end
    end
    assertFalse(wrote, "a bag change repaints the tracker with no TIMING line")
    local text = flat(D:BuildDiagnostics())
    assertTrue(text:find("Recipe tree open: 2x", 1, true) ~= nil, "the timing section counts the tree's opens:\n" .. text)
    NS2.State.debug = false
    c.done()
end)

-- PL-R-TradeCraft review (performance-§13, "a long console report is written in steps"): a report
-- past REPORT_SYNC_LINES (100), such as a long /tc probe, fills a step a frame, and the stand-down
-- stops a fill still running. Since LibKa0s#154 (DebugLogDiagnostics 19) /tc diagnostics goes
-- through the same fill (the case after this one).
test("diagnostics: a long report fills a step a frame and the stand-down stops it", function()
    -- red under: no stepReports on the console (every line in the verb's frame), or no
    -- CancelReport at the stand-down
    local NS2, _, m = T.enableAddon{}
    local D = NS2.DebugLog
    local n = D:Report("Probe", "long", function(out)
        for i = 1, 150 do out(("line %d"):format(i)) end
    end)
    assertTrue(n > 100, "the report is long: " .. tostring(n))
    assertTrue(D.__reportPending() > 0, "the rest is still to write after the verb's frame")
    m.__fireTimers()
    NS2.SetByPath("enabled", false)
    assertEqual(D.__reportPending(), 0, "the stand-down stopped the fill")
    NS2.SetByPath("enabled", true)
end)

test("diagnostics: /tc diagnostics fills a step a frame on this stepReports console (LibKa0s#154)", function()
    -- red under: RunDiagnostics writing every line of a long report in the verb's frame (the S-1
    -- deviation docs/performance.md recorded until v1.138.0), or a fill that drops lines. A full list
    -- of each kind makes a real report long; a section of 100 lines stands in for one here.
    local NS2, _, m = T.enableAddon{}
    local D = NS2.DebugLog
    local sections = NS2.Diagnostics.Sections
    NS2.Diagnostics.Sections = function()
        local list = sections()
        list[#list + 1] = { "long", function(out) for i = 1, 100 do out:add("Diag", "line %s", i) end end }
        return list
    end
    D:Clear()
    local before = #m.__printed()
    local n = D:RunDiagnostics()
    assertTrue((n or 0) > 100, "the report is past REPORT_SYNC_LINES: " .. tostring(n))
    local pending = D.__reportPending()
    assertTrue(pending > 0, "lines queued after the verb's frame")
    local said = false
    for i = before + 1, #m.__printed() do
        if tostring(m.__printed()[i]):find("to come", 1, true) then said = true end
    end
    assertTrue(said, "chat says lines are still to come")
    local written = #D.buffer
    for _ = 1, 50 do
        if D.__reportPending() == 0 then break end
        m.__fireTimers()
    end
    assertEqual(D.__reportPending(), 0, "the fill finished")
    assertEqual(#D.buffer - written, pending, "every queued line written")
    D:Clear()
end)

test("diagnostics: a failed ForeverDB_Full load reads failed, with why and that it will not be asked again (LibKa0s#155)", function()
    -- red under: full=available after the failure (the tree offering it again), or no reason
    local FDB = dofile("tests/_kit/mock_foreverdb.lua")
    local fake
    local NS2, _, m = T.enableAddon{ mock = function(mm)
        fake = FDB.install(mm, { preset = "present", client = "forever", full = "loadfails" })
    end }
    NS2.Classify:RequestSources(true)
    for _ = 1, 4 do m.__now = (m.__now or 0) + 0.05; m.__fireTimers() end
    local text = flat(NS2.DebugLog:BuildDiagnostics())
    assertTrue(text:find("foreverDB: full=failed", 1, true) ~= nil, text)
    assertTrue(text:find("ForeverDB_Full failed to load this session (", 1, true) ~= nil, "the reason line:\n" .. text)
    fake.restore()
end)

test("diagnostics: the shopping entries, the tracked recipes, each profession and the row painter are listed", function()
    -- red under: sizes alone ("shopping stored=1"), so a report cannot say which item is wrong, and why
    -- the bar is hidden in no line (docs/debug-coverage/2026-12-30/ DC-20)
    local E = dofile("tests/shopping_env.lua")
    local c = E.setup({})
    local NS2 = c.NS
    NS2.db.char.known = { [164] = { [990001] = true, [990002] = true }, [186] = { [990003] = true } }
    NS2.Tracker:Add(E.CASING, 2)
    c.bags[I_ORE] = 4
    c.bump()   -- the tracked recipe becomes craftable
    NS2.db.char.shopping[1] = { itemID = I_ORE, need = 3, n = 3, bagsN = 3 }
    NS2.SetByPath("bar.enabled", false)
    local text = flat(NS2.DebugLog:BuildDiagnostics())
    for _, needle in ipairs({ "shopping: " .. I_ORE .. " need 3 left 3 in bags ", "tracked: 990952 x2 (craftable)",
                              "known: 164=2, 186=1", "rows drawn by tradecraft, choice ask", "bar hidden: turned off" }) do
        assertTrue(text:find(needle, 1, true) ~= nil, "missing '" .. needle .. "' in:\n" .. text)
    end
    NS2.SetByPath("enabled", false)
    text = flat(NS2.DebugLog:BuildDiagnostics())
    assertTrue(text:find("shopping: " .. I_ORE .. " need 3", 1, true) ~= nil, "stored lists read while disabled:\n" .. text)
    assertFalse(text:find("raised", 1, true) ~= nil, text)
    assertEqual(NS2.db.char.shopping[1].n, 3, "the read changed an entry")
    c.done()
end)

test("diagnostics: a list is cut at 40 entries, and the cut is said", function()
    -- red under: an uncapped list flooding the report (DC-20)
    local E = dofile("tests/shopping_env.lua")
    local c = E.setup({})
    for i = 1, 60 do c.NS.db.char.shopping[i] = { itemID = 990200 + i, need = 1, n = 1, bagsN = 1 } end
    local text = flat(c.NS.DebugLog:BuildDiagnostics())
    assertTrue(text:find("(+20 more)", 1, true) ~= nil, text)
    assertTrue(text:find("990241 need", 1, true) == nil, "the 41st entry is cut")
    c.done()
end)

test("diagnostics: the probe is one line that names the missing functions alone", function()
    -- red under: a line per client function, 63 of the report's 117 (DC-22)
    local c = dofile("tests/datacore_env.lua").new(T)
    local paths, real = c.NS.Probe.PATHS, c.NS.Compat.PathType
    local gone = { [paths[1][2]] = true, [paths[3][2]] = true }
    c.NS.Compat.PathType = function(p) return gone[p] and "missing" or "function" end
    local report = c.NS.DebugLog:BuildDiagnostics()
    c.NS.Compat.PathType = real
    local found = {}
    for _, line in ipairs(report.lines) do
        if tostring(line[2]):find("^probe:") then found[#found + 1] = line[2] end
    end
    assertEqual(#found, 1, table.concat(found, "\n"))
    assertEqual(found[1], ("probe: %d checked, missing: %s, %s"):format(#paths, paths[1][1], paths[3][1]))
    c.fake.restore()
end)
