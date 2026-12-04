-- tests/test_perf.lua — every declared perf bucket is reached by a real bracket (performance), and a
-- bracket puts back the parent it found (performance-§3).
local T = _G.TC_TEST
local NS = T.NS
local test, assertTrue, assertEqual = T.test, T.assertTrue, T.assertEqual

-- Every note made while `fn` runs with the capture `on`, by key.
local function notes(on, fn)
    local P = NS.Perf
    local realNote, seen = P.Note, {}
    P.Note = function(key) seen[key] = (seen[key] or 0) + 1 end
    P.on = on
    local ok, err = pcall(fn)
    P.on = false
    P.Note = realNote
    if not ok then error(err, 0) end
    return seen
end

test("perf: the declared buckets are tree, bar, bags, known, rows, filter, badges, tooltip and tracker", function()
    local keys = {}
    for _, b in ipairs(NS.Perf.descriptor.buckets) do keys[#keys + 1] = b.key end
    assertEqual(table.concat(keys, ","), "tree,bar,bags,known,rows,filter,badges,tooltip,tracker")
end)

test("perf: tree and bar are noted while a capture is on, and nothing is noted while off", function()
    -- red under: a Refresh with no bracket, or a bracket that notes with capture off
    NS.ToggleTestMode()
    local function both()
        NS.TreeWindow.Refresh()
        NS.MatsBar.Refresh()
    end
    local off = notes(false, both)
    local on = notes(true, both)
    NS.ToggleTestMode()
    assertTrue(next(off) == nil, "a bracket noted with capture off")
    assertTrue((on.tree or 0) >= 1, "tree was never reached")
    assertTrue((on.bar or 0) >= 1, "bar was never reached")
end)

test("perf: a bracket puts back the parent it found, and on an error", function()
    -- red under: a bracket that sets its key to false on exit, or a Refresh with no pcall
    local PP = NS.PerfParent
    NS.TreeWindow.Show()
    PP.key = "outer"
    notes(true, function() NS.TreeWindow.Refresh() end)
    local nested = PP.key
    PP.key = false
    local realSample = NS.TestMode.TreeRoot
    NS.State.testMode = true
    NS.TestMode.TreeRoot = function() error("paint failed", 0) end
    local ok, err
    notes(true, function() ok, err = pcall(NS.TreeWindow.Refresh) end)
    NS.TestMode.TreeRoot = realSample
    NS.State.testMode = false
    local after = PP.key
    NS.TreeWindow.Hide()
    assertEqual(nested, "outer", "the bracket put back the outer key")
    assertTrue(not ok and err == "paint failed", "the paint's error is raised again: " .. tostring(err))
    assertTrue(after == false, "a paint that raised left no key behind: " .. tostring(after))
end)
