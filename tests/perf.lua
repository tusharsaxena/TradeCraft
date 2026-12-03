-- tests/perf.lua — offline perf scenarios (performance-§9). OUTSIDE the green gate: timings are for
-- orientation within one run, never across machines. Run: KA0S_KIT_CLIENT=forever lua tests/perf.lua
--   [--out path.json] [--label text]

local Loader     = dofile("tests/_kit/loader.lua")
dofile("tests/client_pin.lua")(Loader)   -- Forever-only: every run is the Forever profile (clients-§9)
local buildMocks = dofile("tests/wow_mock.lua")
Loader.addonName = "TradeCraft"

local opts = { out = nil, label = "offline" }
do
    local i = 1
    while arg and arg[i] do
        if arg[i] == "--out" then opts.out = arg[i + 1]; i = i + 2
        elseif arg[i] == "--label" then opts.label = arg[i + 1] or opts.label; i = i + 2
        else
            io.stderr:write("usage: lua tests/perf.lua [--out path] [--label text]\n")
            os.exit(2)
        end
    end
end

local mocks, NS = buildMocks(), {}
Loader.loadAll(Loader.xmlFiles("libs/LibKa0s/LibKa0s.xml"), NS, mocks)
Loader.loadAll(Loader.tocFiles("TradeCraft.toc"), NS, mocks)
NS.addon:OnInitialize()
NS.db.profile.skin.pickerSeen = true
NS.addon:OnEnable()
NS.SetByPath("locked", false)   -- an unlocked bar stays on screen with its drag strip
NS.TreeWindow.Show()

local apiCalls = 0
local function counted(fn) return function(...) apiCalls = apiCalls + 1 return fn(...) end end
for k, v in pairs(mocks) do
    if type(k) == "string" and k:sub(1, 2) ~= "__" and k ~= "LibStub" then
        if type(v) == "function" then
            mocks[k] = counted(v)
        elseif type(v) == "table" and k:sub(1, 2) == "C_" then
            for m, f in pairs(v) do if type(f) == "function" then v[m] = counted(f) end end
        end
    end
end

local function measure(name, iters, fn)
    collectgarbage("collect")
    local kb0, t0 = collectgarbage("count"), os.clock()
    apiCalls = 0
    for _ = 1, iters do fn() end
    local ms = (os.clock() - t0) * 1000 / iters
    local bytes = math.max(0, (collectgarbage("count") - kb0) * 1024 / iters)
    return { name = name, iters = iters, ms = ms, api = apiCalls / iters, bytes = bytes }
end

-- The scaffold's two brackets (core/PerfSetup.lua): one repaint of the Mats tree window and one
-- rebuild of the mats bar, each with the capture off and on, on test mode's sample. The plan's M8
-- adds the bag storm, the 4-level tree build and the 200-item bar refresh with the code they measure.
NS.ToggleTestMode()
local rows = {
    measure("treeRefreshOff", 1000, function() NS.Perf.on = false; NS.TreeWindow.Refresh() end),
    measure("treeRefreshOn", 1000, function() NS.Perf.on = true; NS.TreeWindow.Refresh() end),
    measure("barRefreshOff", 1000, function() NS.Perf.on = false; NS.MatsBar.Refresh() end),
    measure("barRefreshOn", 1000, function() NS.Perf.on = true; NS.MatsBar.Refresh() end),
    measure("settingsRead", 10000, function() return NS.GetSetting("scale") end),
}
NS.Perf.on = false
NS.ToggleTestMode()

print(("Ka0s TradeCraft — offline perf  (v%s, label '%s')"):format(NS.Version(), opts.label))
print("")
print(("%-22s %8s %12s %12s %12s"):format("scenario", "iters", "ms/iter", "api/iter", "bytes/iter"))
for _, r in ipairs(rows) do
    print(("%-22s %8d %12.5f %12.1f %12.1f"):format(r.name, r.iters, r.ms, r.api, r.bytes))
end
print("")
print("timings are for orientation only — compare scenarios within a run, never across machines")

if opts.out then
    local parts = {}
    for i, r in ipairs(rows) do
        parts[i] = ('{"scenario":"%s","iters":%d,"msPerIter":%.6f,"apiPerIter":%.1f,"bytesPerIter":%.1f}')
            :format(r.name, r.iters, r.ms, r.api, r.bytes)
    end
    local f = assert(io.open(opts.out, "w"))
    f:write('{"label":"' .. opts.label .. '","scenarios":[' .. table.concat(parts, ",") .. "]}\n")
    f:close()
end
