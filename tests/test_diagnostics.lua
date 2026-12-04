-- tests/test_diagnostics.lua — this addon's sections of the diagnostics report (debug-logging-§14).
-- The dispatcher contract is the kit's test_diagnostics_contract.
local T = _G.TC_TEST
local NS = T.NS
local test, assertTrue = T.test, T.assertTrue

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
