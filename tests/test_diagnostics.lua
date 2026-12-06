-- tests/test_diagnostics.lua — this addon's sections of the diagnostics report (debug-logging-§14).
-- The dispatcher contract is the kit's test_diagnostics_contract.
local T = _G.TC_TEST
local NS = T.NS
local test, assertTrue, assertEqual, assertFalse = T.test, T.assertTrue, T.assertEqual, T.assertFalse

-- Each report line is { tag, text }.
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

test("diagnostics sections", function()
    -- red under: a report without the design's sections (ForeverDB status, the recipe table's build,
    -- cache sizes, hooks attached, coexisting addons detected), or with them out of order
    local names = {}
    for i, s in ipairs(NS.Diagnostics.Sections()) do names[i] = s[1] end
    assertEqual(table.concat(names, ","), "identity,settings,state,data,caches,integrations,coexisting,skin,rejected")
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
    m.__fireTimers()   -- the stand-up's next frame: the tooltip warms the index out of combat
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
