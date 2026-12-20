-- tests/perf.lua — offline perf scenarios (performance-§9). OUTSIDE the green gate: timings are for
-- orientation within one run, never across machines. Run: KA0S_KIT_CLIENT=forever lua tests/perf.lua
--   [--out path.json] [--label text] [--iters n]
--
-- Each scenario runs with the capture off and on, on an instance of its own (tests/loader.lua over
-- tests/wow_mock.lua, the data core's fixture from tests/datacore_env.lua where it reads recipes), so
-- no scenario's state leaks into the next. Every id a scenario invents is in 990000..990999.
--
--   treeRefresh / barRefresh  one repaint of the Recipe tree window and of the mats bar on test mode's sample
--   bagStorm                  20 BAG_UPDATE_DELAYED, then the one debounced bump and every BAGS_CHANGED
--                             subscriber (the bar, the recipe list, the tracker, the shopping list)
--   treeBuild4                one rebuild of a Recipe tree four sub-recipe levels deep (the depth cap)
--   barRefresh200             one bag bump under the mats bar's grid over 200 held items in 14 categories
--                             (unchanged bags: the rescan, the relayout skipped since PF-TC-01)
--   barRelayout200            one full rebuild of that same grid (NS.MatsBar.Refresh: every slot laid and
--                             painted), the relayout barRefresh200 no longer reaches
--   tooltipRefill             five refills of one item tooltip (the client refills a hovered tooltip about
--                             five times a second): the block's memo, its mark and its rows
--   haveMatsPass              one Have mats full pass over 200 learned recipes (the filter's time-sliced
--                             pass, run to its end)
--   rows / rowsHoldings       one repaint of 200 recipe-list rows (the ScrollBox's initializer, pips on):
--                             rows with no data addon, rowsHoldings with a Loot History fake answering
--                             and every reagent also in the bank and with an alt, so each row's
--                             owned-crafts hint runs (RL.Owned, Craft:Owned, Holdings.Where) on a warm
--                             memo
--   rowsHoldingsMiss          rowsHoldings with one holdings bump before each repaint, so Craft:Owned
--                             misses its memo on every row (the bump's own HOLDINGS_CHANGED subscribers
--                             included)
--   rowsFdb / rowsFdbMiss     rows with the ForeverDB fake loaded and every reagent sold by its two
--                             vendors, so each row's profit (RC.Profit) prices its reagents through
--                             Classify:Sources and RankVendors: rowsFdb on RC.Profit's warm memo,
--                             rowsFdbMiss with the memo dropped before each repaint (every row re-prices)
--   recipeIndexBuild          LibKa0s-Recipes-1.0's lazy index build over WoW Forever's real recipe
--                             table (some 2,500 recipes): the one-time cost the tooltip's warm or the
--                             first ByMade / ByReagent pays. No bracket wraps it, so it runs once, not
--                             off and on.
--   bracketOff / bracketAbsent  the zero-overhead pin: an empty function through NS.PerfBracket with the
--                             capture off, against the same function called bare. The run FAILS (exit 1)
--                             when the bracket allocates more than the bare call.
--   settingsRead              one NS.GetSetting
--
-- `--iters n` runs every scenario n times (the gated smoke in tests/test_perf.lua passes 1).

local Loader     = dofile("tests/_kit/loader.lua")
dofile("tests/client_pin.lua")(Loader)   -- Forever-only: every run is the Forever profile (clients-§9)
local buildMocks = dofile("tests/wow_mock.lua")
Loader.addonName = "TradeCraft"

local opts = { out = nil, label = "offline", iters = nil }
do
    local i = 1
    while arg and arg[i] do
        if arg[i] == "--out" then opts.out = arg[i + 1]; i = i + 2
        elseif arg[i] == "--label" then opts.label = arg[i + 1] or opts.label; i = i + 2
        elseif arg[i] == "--iters" then opts.iters = tonumber(arg[i + 1]); i = i + 2
        else
            io.stderr:write("usage: lua tests/perf.lua [--out path] [--label text] [--iters n]\n")
            os.exit(2)
        end
    end
end

-- ── the instances ───────────────────────────────────────────────────────────────────────────

local loadAddon = dofile("tests/loader.lua")(".", buildMocks)

-- run.lua's enableAddon: every file loaded, OnInitialize, the skin library's login retry, OnEnable.
local function enableAddon(o)
    local NS, env, m = loadAddon(o)
    NS.addon:OnInitialize()
    local skin = m.LibStub("LibKa0s-Skin-1.0", true)
    local retry = skin and skin.__euiEventFrame
    if retry then retry:__fire("OnEvent", "PLAYER_LOGIN") end
    NS.db.profile.skin.pickerSeen = true
    NS.addon:OnEnable()
    return NS, env, m
end
local T = { enableAddon = enableAddon }
local Core = dofile("tests/datacore_env.lua")

-- Every client function a scenario's mock offers, counted (the api/iter column).
local apiCalls = 0
local function countApi(m)
    local function counted(fn) return function(...) apiCalls = apiCalls + 1 return fn(...) end end
    for k, v in pairs(m) do
        if type(k) == "string" and k:sub(1, 2) ~= "__" and k ~= "LibStub" then
            if type(v) == "function" then
                m[k] = counted(v)
            elseif type(v) == "table" and k:sub(1, 2) == "C_" then
                for name, f in pairs(v) do if type(f) == "function" then v[name] = counted(f) end end
            end
        end
    end
end

local function measure(name, iters, fn)
    iters = opts.iters or iters
    collectgarbage("collect")
    local kb0, t0 = collectgarbage("count"), os.clock()
    apiCalls = 0
    for _ = 1, iters do fn() end
    local ms = (os.clock() - t0) * 1000 / iters
    local bytes = math.max(0, (collectgarbage("count") - kb0) * 1024 / iters)
    return { name = name, iters = iters, ms = ms, api = apiCalls / iters, bytes = bytes }
end

local rows = {}
-- `fn` measured with the capture off and on, under `name`Off and `name`On. Each state gets one
-- untimed call first, so neither row pays the instance's one-time costs (frames and pools built,
-- item caches filled, the first bag scan), and the order alternates scenario by scenario (Off first,
-- then On first) so what is left of a warm-up skew does not always land on the same row.
local bothCount = 0
local function both(NS, name, iters, fn)
    bothCount = bothCount + 1
    local order = bothCount % 2 == 1 and { false, true } or { true, false }
    local got = {}
    for _, on in ipairs(order) do
        NS.Perf.on = on
        fn()                                    -- the warm-up, untimed
        got[on] = measure(name .. (on and "On" or "Off"), iters, fn)
    end
    rows[#rows + 1], rows[#rows + 2] = got[false], got[true]
    NS.Perf.on = false
end

-- ── fixtures ────────────────────────────────────────────────────────────────────────────────

-- 200 held mats, ids 990600..990799, spread over the fourteen categories, in bag 0.
local HELD = 200
local function bagFake(m, slots)
    m.C_Container = {
        GetContainerNumSlots = function(bag) return bag == 0 and #slots or 0 end,
        GetContainerItemInfo = function(bag, slot)
            local s = bag == 0 and slots[slot]
            if s then return { itemID = s[1], stackCount = s[2] } end
        end,
    }
end
local function heldSlots()
    local slots = {}
    for i = 1, HELD do slots[i] = { 990599 + i, 1 + (i % 20) } end
    return slots
end
local function categorize(NS)
    local cats = NS.Constants.CATEGORIES
    for i = 1, HELD do NS.MAT_CATEGORIES[990599 + i] = cats[1 + (i % #cats)] end
end

-- 200 recipes (spells 990100..990299), each two of the held mats: the Have mats pass's list.
local function passRecipes()
    local out = {}
    for i = 0, 199 do
        out[990100 + i] = { skillLine = 164, min = 1, yellow = 10, gray = 20, made = 990800 + (i % 100),
            madeMin = 1, madeMax = 1, name = "Perf Fixture " .. i,
            reagents = { [990600 + (i % HELD)] = 2, [990600 + ((i * 7) % HELD)] = 1 } }
    end
    return out
end

-- A chain five recipes long (spells 990900..990904): the tree's root and four sub-recipe levels.
local function chainRecipes()
    local out = {}
    for i = 0, 4 do
        out[990900 + i] = { skillLine = 186, made = 990850 + i, madeMin = 1, madeMax = 1, name = "Chain " .. i,
            reagents = { [990850 + i + 1] = 2, [990600 + i] = 1 } }
    end
    return out
end

-- The Professions window's recipe list, enough for the Have mats pass: the list and its ScrollBox
-- (no rows on screen), the Filter dropdown, the two hooks it attaches through, the trade-skill reads.
local function professions(m, ids, inits)
    local list = m.CreateFrame("Frame")
    local box = m.CreateFrame("Frame", nil, list)
    list.ScrollBox = box
    list.FilterDropdown = m.CreateFrame("Frame", nil, list)
    function box.ForEachFrame() end
    m.ProfessionsFrame = { CraftingPage = { RecipeList = list } }
    -- `inits`, when given, records the row initializers (the rows scenarios call them)
    m.ScrollUtil = { AddInitializedFrameCallback = function(_, cb, owner)
        if inits then inits[#inits + 1] = { cb = cb, owner = owner } end
    end }
    m.EventUtil = { ContinueOnAddOnLoaded = function(_, fn) return fn() end }
    m.C_TradeSkillUI = {
        IsTradeSkillReady  = function() return true end,
        IsTradeSkillLinked = function() return false end,
        IsTradeSkillGuild  = function() return false end,
        GetChildProfessionInfo = function() return { parentProfessionID = 164 } end,
        GetAllRecipeIDs    = function() return ids end,
        GetRecipeInfo      = function(id) return { recipeID = id, learned = true } end,
    }
end

local FDBK = dofile("tests/_kit/mock_foreverdb.lua")
local function vendorData()
    local D, F = FDBK.fixture(), FDBK.IDS
    for id = 990600, 990799 do
        D.vend[id] = { F.vendor, F.trainer }
        D.vp[F.vendor][id] = { 20 + (id % 7), 1 }
        D.vp[F.trainer] = D.vp[F.trainer] or {}
        D.vp[F.trainer][id] = { 25 + (id % 5), 1 }
    end
    return D
end
local function mapFake(m)
    m.CreateVector2D = function(x, y) return { x = x, y = y } end
    m.C_Map = {
        GetBestMapForUnit = function() return FDBK.IDS.mapA end,
        GetPlayerMapPosition = function() return { GetXY = function() return 0.3, 0.4 end } end,
        GetMapInfo = function(map) return { name = "Perf Map " .. map } end,
    }
end

-- ── the frame budgets (performance-§13): tests/perf_budgets.lua, one `budget:` line a check ──
-- First, and never shortened by --iters: a check's bytes depend on what the one Lua state ran before it
-- (compiled chunks and interned strings are shared by every instance), so the budgets run on a fresh
-- state in a fixed order and their deterministic figures are the same under every flag.

local overBudget = dofile("tests/perf_budgets.lua")({
    T = T, Core = Core, FDBK = FDBK, PB = dofile("tests/_kit/perf_budget.lua"), HELD = HELD,
    heldSlots = heldSlots, bagFake = bagFake, categorize = categorize, passRecipes = passRecipes,
    vendorData = vendorData, mapFake = mapFake, professions = professions,
})
print("")

-- ── the scenarios ───────────────────────────────────────────────────────────────────────────

-- The scaffold's two: the Recipe tree window and the mats bar on test mode's sample.
do
    local NS, _, m = enableAddon()
    NS.SetByPath("locked", false)   -- an unlocked bar stays on screen with its drag strip
    NS.ToggleTestMode()
    countApi(m)
    both(NS, "treeRefresh", 1000, function() NS.RecipeTree.Refresh() end)
    both(NS, "barRefresh", 1000, function() NS.MatsBar.Refresh() end)
    rows[#rows + 1] = measure("settingsRead", 10000, function() return NS.GetSetting("scale") end)
    NS.ToggleTestMode()
end

-- A bag storm: every subscriber of the one debounced bump live (the bar, a tracked recipe, a list).
do
    local slots = heldSlots()
    local c = Core.new(T, { recipes = passRecipes(), mock = function(m) bagFake(m, slots) end })
    local NS, m = c.NS, c.m
    categorize(NS)
    for i = 1, HELD do c.bags[990599 + i] = slots[i][2] end
    for id in pairs(passRecipes()) do c.learn(id) end
    NS.Tracker:Add(990100, 3)
    m.__fireTimers()
    countApi(m)
    both(NS, "bagStorm", 200, function()
        for _ = 1, 20 do m.__fireEvent("BAG_UPDATE_DELAYED") end
        m.__fireTimers()
    end)
    c.fake.restore()
end

-- A Recipe tree four sub-recipe levels deep, rebuilt by the window's repaint.
do
    local c = Core.new(T, { recipes = chainRecipes() })
    local NS, m = c.NS, c.m
    for i = 0, 4 do c.learn(990900 + i) end
    NS.RecipeTree.ShowRecipe(990900)
    countApi(m)
    both(NS, "treeBuild4", 500, function() NS.RecipeTree.Refresh() end)
    c.fake.restore()
end

-- The mats bar's grid over 200 held items: a bag bump with the relayout skipped, and a full rebuild.
do
    local slots = heldSlots()
    local NS, _, m = enableAddon({ mock = function(mm) bagFake(mm, slots) end })
    categorize(NS)
    NS.SetByPath("bar.layout", "grid")
    countApi(m)
    both(NS, "barRefresh200", 200, function()
        m.__fireEvent("BAG_UPDATE_DELAYED")
        m.__fireTimers()
    end)
    both(NS, "barRelayout200", 200, function() NS.MatsBar.Refresh() end)
end

-- One item tooltip refilled five times: the post call through LibKa0s-TooltipBlock-1.0.
do
    local posts = {}
    local c = Core.new(T, { mock = function(m)
        m.Enum = m.Enum or {}
        m.Enum.TooltipDataType = { Item = 0 }
        m.TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) posts[#posts + 1] = fn end }
        m.C_Item = m.C_Item or {}
        m.C_Item.GetItemNameByID = function(id) return "Fixture " .. tostring(id) end
    end })
    local NS, m = c.NS, c.m
    local herb = Core.IDS.herb
    NS.MAT_CATEGORIES[herb] = "Herb"
    c.learn(Core.IDS.potion, Core.IDS.dagger)
    m.__fireTimers()   -- the recipe index warmed out of combat
    local tip = m.__stubFrame()
    rawset(tip, "AddLine", function() end)
    rawset(tip, "AddDoubleLine", function() end)
    rawset(tip, "NumLines", function() return 0 end)
    rawset(tip, "IsForbidden", function() return false end)
    rawset(tip, "GetName", function() return "TradeCraftPerfTooltip" end)
    local data = { id = herb }
    countApi(m)
    both(NS, "tooltipRefill", 2000, function()
        for _ = 1, 5 do
            tip:__fire("OnTooltipCleared")
            for _, fn in ipairs(posts) do fn(tip, data) end
        end
    end)
    c.fake.restore()
end

-- The Have mats filter's full pass over 200 learned recipes, run to its end.
do
    local ids = {}
    for i = 0, 199 do ids[#ids + 1] = 990100 + i end
    local slots = heldSlots()
    local c = Core.new(T, { recipes = passRecipes(), mock = function(m)
        professions(m, ids)
        bagFake(m, slots)
    end })
    local NS, m = c.NS, c.m
    for i = 1, HELD do c.bags[990599 + i] = slots[i][2] end
    for _, id in ipairs(ids) do c.learn(id) end
    NS.RecipeList:SetFilter(true)
    countApi(m)
    both(NS, "haveMatsPass", 50, function()
        NS.RecipeList:SetFilter(false)
        NS.RecipeList:SetFilter(true)
        for _ = 1, 100 do
            m.__fireTimers()
            if NS.RecipeList.Count() ~= nil then break end
        end
    end)
    NS.RecipeList:SetFilter(false)
    c.fake.restore()
end

-- The recipe list's rows: 200 rows repainted through the ScrollBox's initializer, pips on, with no
-- data addon and then with a Loot History fake whose bank and alt hold every reagent (owned > bags,
-- so every row's owned-crafts hint is computed). `rowsHoldingsMiss` bumps the holdings generation
-- before each repaint, so Craft:Owned's memo misses on every row.
-- `fdb` ("warm" or "miss") installs the ForeverDB fake with every reagent sold by the fixture's two
-- vendors and loads it; "miss" drops RC.Profit's memo before each repaint.
local function rowsScenario(name, iters, withHoldings, miss, fdbMode)
    local ids = {}
    for i = 0, 199 do ids[#ids + 1] = 990100 + i end
    local slots = heldSlots()
    local inits = {}
    local c = Core.new(T, { recipes = passRecipes(), mock = function(m)
        professions(m, ids, inits)
        bagFake(m, slots)
    end })
    local NS, m = c.NS, c.m
    for i = 1, HELD do c.bags[990599 + i] = slots[i][2] end
    for _, id in ipairs(ids) do c.learn(id) end
    NS.SetByPath("list.pips", true)
    local fdb
    if fdbMode then
        mapFake(m)
        fdb = FDBK.install(m, { preset = "present", client = "forever", data = vendorData() })
        assert(NS.Classify:LoadSources(), name .. ": ForeverDB readable")
        NS.Compat.ItemSellPrice = function() return 75 end   -- the made items cached
        local src = NS.Classify:Sources(990600)
        assert(src and #src >= 2, name .. ": a reagent's two vendors")
    end
    if withHoldings then
        local per = { Me = { bank = 5 }, Alt = { bags = 3 } }
        m.LootHistory = { API = { v1 = {
            IsAvailable = function() return true end,
            HolderInfo = function(h) return { name = h, isCurrent = h == "Me" } end,
            ItemCount = function(id)
                if id >= 990600 and id <= 990799 then return 8, per end
                return 0, {}
            end,
            RegisterCallback = function() return true end,
            UnregisterCallback = function() end,
        } } }
        assert(NS.Holdings:Source() == "loothistory", name .. ": Loot History answers")
    end
    m.__fireTimers()
    local frames = {}
    for i, id in ipairs(ids) do
        local frame = m.CreateFrame("Button", nil, m.ProfessionsFrame.CraftingPage.RecipeList.ScrollBox)
        frame.Label = frame:CreateFontString(nil, "OVERLAY")
        local payload = { recipeInfo = { recipeID = id } }
        frames[i] = { frame = frame, data = { GetData = function() return payload end } }
    end
    local function repaint()
        for _, r in ipairs(frames) do
            for _, h in ipairs(inits) do h.cb(h.owner, r.frame, r.data) end
        end
    end
    repaint()
    if withHoldings then
        local d = NS.RecipeList.Deco(frames[1].frame)
        assert(d and d.hint:IsShown(), name .. ": the owned-crafts hint shows (owned > bags)")
    end
    countApi(m)
    both(NS, name, iters, function()
        if miss then
            NS.Holdings:Changed()
            m.__fireTimers()
        end
        if fdbMode == "miss" then NS.RecipeCard.ForgetProfits() end
        repaint()
    end)
    if fdb then fdb.restore() end
    c.fake.restore()
end
rowsScenario("rows", 50)
rowsScenario("rowsHoldings", 50, true)
rowsScenario("rowsHoldingsMiss", 20, true, true)
rowsScenario("rowsFdb", 50, false, false, "warm")
rowsScenario("rowsFdbMiss", 20, false, false, "miss")

-- The recipe table's index, built from scratch over the real WoW Forever table: the kit's fake
-- (tests/_kit/mock_recipes.lua) restored, then before each build lib.__built cleared and the data
-- file's builder (which the library lets go after its one build) put back, so every iteration pays
-- the first lookup's whole cost: the builder's rows and the two reverse indexes.
do
    local c = Core.new(T)
    c.fake.restore()                                   -- the generated WoW Forever table
    local R = c.NS.Recipes
    local data = rawget(R, "__data")
    local builder = type(data) == "table" and data.rows
    local count = 0
    rows[#rows + 1] = measure("recipeIndexBuild", 5, function()
        rawset(R, "__built", nil)
        data.rows = builder
        count = R.Count()
    end)
    if count < 1000 then
        io.stderr:write(("recipeIndexBuild: the real table answered %d recipes\n"):format(count))
    end
end

-- The zero-overhead pin (performance-§2, §9): the bracket with the capture off against the bare call.
local pinFailed
do
    local NS = enableAddon()
    local function noop() end
    NS.Perf.on = false
    local off = measure("bracketOff", 100000, function() NS.PerfBracket("bags", noop) end)
    local absent = measure("bracketAbsent", 100000, noop)
    rows[#rows + 1], rows[#rows + 2] = off, absent
    -- one byte per call of slack for the collector's own float rounding
    if off.bytes > absent.bytes + 1 then
        pinFailed = ("bracketOff allocates %.1f bytes per call, the bare call %.1f"):format(off.bytes, absent.bytes)
    end
end

-- ── the report ──────────────────────────────────────────────────────────────────────────────

local version = enableAddon().Version()
print(("Ka0s TradeCraft — offline perf  (v%s, label '%s')"):format(version, opts.label))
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

if pinFailed then
    io.stderr:write("zero-overhead pin FAILED: " .. pinFailed .. "\n")
    os.exit(1)
end
if overBudget > 0 then
    io.stderr:write(("frame budgets: %d check(s) over (see the budget: lines)\n"):format(overBudget))
    os.exit(1)
end
