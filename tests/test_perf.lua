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

test("perf: the declared buckets are tree, bar, bags, known, rows, filter, badges, tooltip, tracker and shop", function()
    local keys = {}
    for _, b in ipairs(NS.Perf.descriptor.buckets) do keys[#keys + 1] = b.key end
    assertEqual(table.concat(keys, ","), "tree,bar,bags,known,rows,filter,badges,tooltip,tracker,shop")
end)

test("perf: tree and bar are noted while a capture is on, and nothing is noted while off", function()
    -- red under: a Refresh with no bracket, or a bracket that notes with capture off
    NS.ToggleTestMode()
    local function both()
        NS.RecipeTree.Refresh()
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
    NS.RecipeTree.Show()
    PP.key = "outer"
    notes(true, function() NS.RecipeTree.Refresh() end)
    local nested = PP.key
    PP.key = false
    local realSample = NS.TestMode.TreeRoot
    NS.State.testMode = true
    NS.TestMode.TreeRoot = function() error("paint failed", 0) end
    local ok, err
    notes(true, function() ok, err = pcall(NS.RecipeTree.Refresh) end)
    NS.TestMode.TreeRoot = realSample
    NS.State.testMode = false
    local after = PP.key
    NS.RecipeTree.Hide()
    assertEqual(nested, "outer", "the bracket put back the outer key")
    assertTrue(not ok and err == "paint failed", "the paint's error is raised again: " .. tostring(err))
    assertTrue(after == false, "a paint that raised left no key behind: " .. tostring(after))
end)

test("perf: the shopping list's bag reconcile and merchant pass sit in the shop bucket", function()
    -- red under: a BAGS_CHANGED reconcile or a merchant pass with no bracket (the shopping list was
    -- the one M2-M7 surface with a hot path outside every bucket)
    local I, _, m = T.enableAddon()
    local function capture(inst, fn)
        local P = inst.Perf
        local realNote, seen = P.Note, {}
        P.Note = function(key) seen[key] = (seen[key] or 0) + 1 end
        P.on = true
        local ok, err = pcall(fn)
        P.on = false
        P.Note = realNote
        if not ok then error(err, 0) end
        return seen
    end
    local seen = capture(I, function()
        I.bus:SendMessage(I.MSG.BAGS_CHANGED, 1)
        m.__fireEvent("MERCHANT_SHOW")
    end)
    assertTrue((seen.shop or 0) >= 2, "shop noted for the reconcile and the merchant pass: " .. tostring(seen.shop))
end)

test("perf: a bracket names the bucket it ran inside, or top level, as the observed parent", function()
    -- red under: PerfBracket calling Note(key, ms) with no parent, so the report cannot tell that the
    -- bar, the rows and the tracker run inside the `bags` bump (performance-§3: observed containment)
    local P, parents = NS.Perf, {}
    local realNote = P.Note
    P.Note = function(key, _, parent) parents[key] = parent end
    P.on = true
    NS.PerfBracket("bags", function() NS.PerfBracket("bar", function() end) end)
    P.on = false
    P.Note = realNote
    assertEqual(parents.bar, "bags", "bar observed inside bags")
    assertEqual(parents.bags, false, "bags observed at top level")
end)

test("perf: tests/perf.lua runs the plan's scenarios", function()
    -- red under: an offline runner without the plan's M8 scenarios (bag storm, a 4-level tree build, a
    -- 200-item bar refresh) and the run's own (a tooltip refill storm, a Have mats full pass), or one
    -- that fails its zero-overhead pin. One iteration each: a smoke of the runner, never a timing.
    local out = os.tmpname()
    local pipe = io.popen("KA0S_KIT_CLIENT=forever lua tests/perf.lua --iters 1 --out " .. out .. " 2>&1")
    local text = pipe:read("*a")
    local ok = pipe:close()
    local f = io.open(out, "r")
    local json = f and f:read("*a") or ""
    if f then f:close() end
    os.remove(out)
    assertTrue(ok == true or ok == 0, "tests/perf.lua failed:\n" .. text)
    for _, name in ipairs({ "bagStormOff", "bagStormOn", "treeBuild4Off", "treeBuild4On", "barRefresh200Off",
                            "barRefresh200On", "barRelayout200Off", "barRelayout200On", "tooltipRefillOff",
                            "tooltipRefillOn", "haveMatsPassOff",
                            "haveMatsPassOn", "bracketOff", "bracketAbsent" }) do
        assertTrue(json:find('"scenario":"' .. name .. '"', 1, true) ~= nil, "scenario " .. name .. " in:\n" .. text)
    end
    -- the frame budgets (performance-§13, tests/perf_budgets.lua): a check per window open,
    -- transition, repaint, report, test mode's start and stepped build, every one within its ceilings
    for _, name in ipairs({ "treeFirstOpen", "treeSelect", "treeUsedInTab", "treeQty", "treeFloat", "treeMatView",
                            "shopFirstOpen", "trackerRecheck11", "chooserFirstOpen", "flyoutFirstOpen",
                            "settingsItemsFirst", "reportDiagnostics", "testModeStart", "haveMatsPass" }) do
        assertTrue(text:find("budget: " .. name .. " %a+ ok ") ~= nil, "budget check " .. name .. " ok in:\n" .. text)
    end
    assertTrue(text:find("budget: %d+ checks, 0 over") ~= nil, "no budget check over in:\n" .. text)
end)

test("perf: the perf window reads TradeCraft - Perf (owner ruling 7)", function()
    -- red under: the panel titled "Ka0s TradeCraft — Perf Run" (C.BRAND and the library's own suffix)
    NS.Perf.ShowPanel()
    local panel = NS.Perf.__panel()
    assertTrue(panel ~= nil, "the panel was built")
    assertEqual(panel.title:GetText(), "TradeCraft - Perf")
    NS.Perf.HidePanel()
end)
