-- tests/perf_budgets.lua — the frame-budget scenarios (performance-§13, LibKa0s#149), run by
-- tests/perf.lua after its orientation table: `dofile("tests/perf_budgets.lua")(ctx)` answers the
-- number of checks over budget. Every check goes through the kit's tests/_kit/perf_budget.lua, so each
-- prints one `budget:` line (the shape run-automated-tests.sh reads into its record).
--
-- WHAT IS JUDGED HOW. Wall clock (`ms`, the largest iteration; for stepped work the largest step) is
-- held to the owner's budgets times the kit's machine factor (2): a first open 50 ms, a transition or
-- a repaint 16 ms, any other frame 16 ms, one step 5 ms. The deterministic figures are held strictly
-- to CEIL below, the figures measured when the scenarios were added plus about 2%: bytes allocated
-- (gross, the collector stopped), client API calls (`api`, every function the mock publishes), frames
-- created (`frames`), and per check the rows painted (`rows`), ForeverDB loads (`fdbLoads`, the base's
-- and Full's LoadAddOn calls), AceGUI widgets (`widgets`) or report lines (`lines`). A figure that has
-- to grow moves its CEIL row in the same commit, and the commit says why.
--
-- WHAT IS COVERED (01_AUDIT / inputs/audit/TradeCraft.md, "Windows and transitions"):
--   Recipe tree   first open (frame, chrome, panes and the first root; `fdbLoads` = 0: since
--                 PL-R-TradeCraft SCHED it only asks, and the scheduler loads the base and Full on later
--                 frames, 2 in that frame before),
--                 full repaint, hide, reopen, row select (reagent and root in turn), the card's Used in
--                 tab over a reagent 150 recipes use and back to Sources, a node fold, a quantity change,
--                 the details fold, float, dock, minimize, the mat view (Used in, pinned) and the rebuild
--                 a bag change makes while it is open
--   Shopping      the first add (it asks and queues; the base loaded in its frame before SCHED), first open on
--                 MERCHANT_SHOW, repaint, reopen
--   Tracker       the first Track (the HUD's build), a Track, the recheck every bag change makes with 11
--                 recipes tracked, a full repaint, a band fold
--   Chooser       first open (two cards and their sample rows)
--   Mats bar      the full relayout over 200 held items (grid), the flyout's first open and a reopen,
--                 the header's Character | Account switch over that same grid
--   Settings      the Mats Bar page's two host-built tabs: Items on its first draw, then Order, then
--                 Items again (the schema-composed pages are the library's)
--   Reports       `/tc diagnostics` (walks the saved variables) and `/tc probe`
--   Test mode     its start (`/tc test`); TradeCraft ships no simulator
--   Stepped       the Have mats filter's full pass over 200 learned recipes, a slice a frame, on a
--                 deterministic clock (each client call reads 0.1 ms on, so SLICE_MS = 2 cuts a slice
--                 after a fixed count of recipes and `steps` is the same on every run)
--   Index         LibKa0s-Recipes-1.0's index build over the real WoW Forever table, one frame today
--                 (the tooltip's warm), as a frame check
-- Every id a fixture invents is in 990000..990999; no ForeverDB row is copied (the kit's mock and its
-- invented rows only).
--
-- `ctx` is perf.lua's: T (enableAddon), Core, FDBK, PB, and its
-- fixture helpers heldSlots, bagFake, categorize, passRecipes, vendorData, mapFake, professions, HELD.

-- THE CEILINGS, one row per check: the largest of fifteen runs (2026-12-20, KA0S_KIT_CLIENT=forever,
-- one of them with --iters 1) plus about 2%. Bytes round up to the next 100 and API calls up; the discrete counts (frames, rows,
-- fdbLoads, widgets, lines, steps) take the 2% rounded down, so a small count is held exactly (the
-- tree's first open loads ForeverDB in no frame of its own). Bytes take one of two values
-- run to run on a few checks (treeReopen and treeQty about 4% apart, trackerRecheck11 2%: an order
-- that depends on where the allocator put a table), so their row is the larger value plus 2%; every
-- other figure is exact.
local CEIL = {
    -- TC-144 (LibKa0s#144): the sources come from the library's DescribeSources, which describes and
    -- merges the rows in tables of its own before Classify:Sources makes this addon's. More bytes a
    -- build and fewer client calls: measured treeRepaint 135197, treeReopen 149737, treeQty 150532,
    -- treeFloat 133345, treeDock 133969 and treeBagRebuild 277676 bytes (ceilings were 130600 / 145000 /
    -- 143200 / 127100 / 128500 / 268700).
    treeFirstOpen      = { bytes = 1259800, api = 631, frames = 70, rows = 11, fdbLoads = 0 },
    treeRepaint        = { bytes = 137900, api = 189, frames = 0, rows = 11, fdbLoads = 0 },
    treeHide           = { bytes = 12200, api = 0, frames = 0, fdbLoads = 0 },
    treeReopen         = { bytes = 152800, api = 194, frames = 0, rows = 11, fdbLoads = 0 },
    -- IR-R-TradeCraft (icon crop, skinning-§11): every tree and shopping row's item icon now goes through
    -- the library's SetIcon / CropIcon (its IsIconArt and secret guards), which the bare SetTexture never
    -- paid; measured treeSelect 291490, treeNodeFold 42850, treeDetailsFold 50476, shopRepaint 12417 and
    -- shopReopen 9803 bytes (ceilings were 288100 / 40200 / 47900 / 12100 / 9400), the API counts unmoved.
    treeSelect         = { bytes = 297400, api = 227, frames = 12, fdbLoads = 0 },
    treeUsedInTab      = { bytes = 943200, api = 168, frames = 4, rows = 6, fdbLoads = 0 },
    treeSourcesTab     = { bytes = 24500, api = 23, frames = 0, rows = 3, fdbLoads = 0 },
    treeNodeFold       = { bytes = 43800, api = 92, frames = 0, rows = 11, fdbLoads = 0 },
    treeQty            = { bytes = 153600, api = 209, frames = 0, rows = 11, fdbLoads = 0 },
    -- 44300 -> 47900 and trackerRecheck11 121900 -> 125400 at the LibKa0s v1.138.0 re-vendor: ForeverDB 10
    -- (LibKa0s#157) builds ItemSources by kind, which a whole answer (modules/Classify.lua) pays for in
    -- bytes; measured 43404 -> 46956 and 119441 -> 122929, the API counts unmoved.
    treeDetailsFold    = { bytes = 51500, api = 96, frames = 0, fdbLoads = 0 },
    treeFloat          = { bytes = 136100, api = 190, frames = 0, fdbLoads = 0 },
    treeDock           = { bytes = 136700, api = 190, frames = 0, fdbLoads = 0 },
    treeMinimize       = { bytes = 16800, api = 3, frames = 0, fdbLoads = 0 },
    treeMatView        = { bytes = 340700, api = 140, frames = 0, rows = 1, fdbLoads = 0 },
    treeBagRebuild     = { bytes = 283300, api = 401, frames = 0, rows = 11, fdbLoads = 0 },
    -- 1500 -> 1700 at the LibKa0s v1.138.0 re-vendor: ForeverDBLoad 2 (LibKa0s#155) keeps each RequestLoad
    -- waiter with its host so WithdrawLoad can find it; measured 1476 -> 1620 bytes, the API count unmoved.
    shopAddFirst       = { bytes = 1700, api = 10, frames = 0, fdbLoads = 0 },
    shopFirstOpen      = { bytes = 461500, api = 164, frames = 29, rows = 2, fdbLoads = 0 },
    shopRepaint        = { bytes = 12700, api = 30, frames = 0, rows = 2, fdbLoads = 0 },
    shopReopen         = { bytes = 10000, api = 26, frames = 0, rows = 2, fdbLoads = 0 },
    -- MH-01 (TradeCraft#7): one more surface recorded with the skin library (the bar's header) moves a
    -- growth of its record table into this window, 3280 bytes once: measured 432495 -> 436047 (as the
    -- suite runs it), the frames and API calls unmoved.
    trackerFirstOpen   = { bytes = 444800, api = 207, frames = 27, rows = 7 },
    trackerAdd         = { bytes = 167000, api = 164, frames = 8, rows = 37 },
    -- MH-01 (TradeCraft#7): the bar's header asks which data addon answers on each holdings bump, to
    -- light its switch: four more client calls (the two addons' API lookups), measured 44 -> 48.
    trackerRecheck11   = { bytes = 125400, api = 49, frames = 0, rows = 37 },
    trackerRepaint     = { bytes = 4100, api = 0, frames = 0, rows = 37 },
    trackerBandFold    = { bytes = 50400, api = 110, frames = 0, rows = 37 },
    reportDiagnostics  = { bytes = 412300, api = 195, frames = 17, lines = 112 },
    reportProbe        = { bytes = 58800, api = 76, frames = 0, lines = 75 },
    chooserFirstOpen   = { bytes = 459600, api = 157, frames = 32 },
    -- 1354 -> 1497 API at MA-06 (the account-wide mats bar in test mode): the sample now carries account
    -- totals, so each of the 13 sample category buttons sets its total's face and corner the first time it
    -- shows one (MA-04 sets them only when shown); measured 1337 -> 1467, bytes and frames under their rows.
    -- The 2026-12-31 test-sim re-look's TS-1: the sample shopping list draws three rows, not one, each new
    -- row six frames the first time; measured 5825182 -> 6005304 bytes, 163 -> 175 frames and 1395 -> 1461
    -- API (its ceiling stands), the same in all fifteen runs.
    testModeStart      = { bytes = 6125500, api = 1497, frames = 179 },
    -- 834300 -> 856000 at MA-04 (the account-wide mats bar): every slot builds a second font string, the
    -- account total, so the flyout's 15 first-built slots pay for one more each; measured 821413 -> 839173
    -- bytes, the API count unmoved (the total's face, shade and gray are set only when shown).
    flyoutFirstOpen    = { bytes = 856000, api = 490, frames = 62, rows = 15 },
    flyoutReopen       = { bytes = 26900, api = 14, frames = 0, rows = 15 },
    barRelayout200     = { bytes = 340600, api = 156, frames = 0 },
    -- MA-05 (the account-wide mats bar's Locations list, first on the Items tab): the first render builds
    -- the list once, its host, the pool's frame and eight rows (each a frame, a handle and an AceGUI box),
    -- and draws the Locations heading, Count the whole account, the help and the holder. Measured
    -- 2017272 bytes, 183 API calls, 34 frames, 149 widgets (from 1460500 / 139 / 7 / 135).
    -- D-8 (docs/settings/2026-12-30/): the page's sixth tab, Counts and names, is one more tab button: 35.
    settingsItemsFirst = { bytes = 2057600, api = 186, frames = 35, widgets = 149 },
    -- IR-R-TradeCraft (LibKa0s#161): the Order tab on the library's ReorderPool, its rows made once;
    -- measured 798730 bytes (the ceiling was 1251800 on ReorderList, rebuilt every render) and 45 frames (the
    -- pool's own frame over the host's, then each row's frame, handle and box), API 134.
    settingsOrderTab   = { bytes = 814800, api = 135, frames = 45, widgets = 5 },
    -- MA-05: a repaint of the Items tab makes no list row (the pool is kept) but draws the Locations
    -- section's heading, switch, help and holder again; measured 1430680 bytes and 140 widgets.
    settingsItemsTab   = { bytes = 1459300, api = 124, frames = 0, widgets = 140 },
    -- LN-AD-TradeCraft (LibKa0s-Stepper-1.0 minor 2's Announce): TradeCraft is an Announce host from
    -- OnEnable, so the recipe index job these scenarios build (the pass's lookups reach it through the
    -- sync fallback) is announced as load-time work, as it is in the client once a login: the
    -- announcer's one event frame (made at its first job), its clock and combat reads and its
    -- next-frame timer. Measured: haveMatsPass 413448 bytes and 1 frame; recipeIndexWarm 6 API calls
    -- and 1 frame; recipeIndexSteps 2 API calls.
    -- RV-TC (LibKa0s v1.148.0, #165): the index moved onto LibKa0s-Stepper-1.0's shared store, one more
    -- client call a build. Measured: recipeIndexWarm 7 API calls.
    haveMatsPass       = { bytes = 421700, api = 865, frames = 1, steps = 10 },
    recipeIndexWarm    = { bytes = 3249100, api = 7, frames = 1, rows = 2543 },
    -- IR-R-TradeCraft (LibKa0s#158): the warm's stepped build on the wall clock, so its step count is
    -- the one figure here that is not exact: 2 or 3 steps measured (largest 5.05-5.14 ms, inside the
    -- 5 ms step budget's factor), held at 10 so a slower machine's extra steps pass; bytes 3124784
    -- measured.
    recipeIndexSteps   = { bytes = 3187300, api = 2, frames = 0, steps = 10 },
    -- TC-33 (performance-§13: a scenario for each transition): the header's switch, the setting's write and
    -- the grid's rebuild on the other side's counts, each way in turn. Measured 504012 bytes, 385 API calls.
    barAccountSwitch200 = { bytes = 514100, api = 392, frames = 0 },
}

-- ── the Mats bar settings page's host-built tabs ────────────────────────────────────────
-- Split out of the returned function to keep its CCN at or under 15 (automated-tests-§3).
local function settingsTabBudgets(B, spec, instrument)
    local ME = dofile("tests/matsbar_env.lua")
    local Bm = ME.bags(ME.HELD)
    local NS, m = Bm.NS, Bm.m
    local always = {}
    for _, id in ipairs(ME.HERBS) do always[id] = true end
    NS.SetByPath("bar.always", always)
    local AceGUI = m.LibStub("AceGUI-3.0")
    local widgets, create = 0, AceGUI.Create
    AceGUI.Create = function(self, ...) widgets = widgets + 1 return create(self, ...) end
    local k = instrument(m)
    k.widgets = function() return widgets end
    local L = NS.L
    B:open("settingsItemsFirst", function() ME.renderTab(Bm, L["Items"]) end,
        spec("settingsItemsFirst", { counters = k }))
    B:transition("settingsOrderTab", function() ME.renderTab(Bm, L["Order"]) end,
        spec("settingsOrderTab", { iters = 10, counters = k }))
    -- LibKa0s#161: the Order tab's ReorderPool made its rows on the first render only; a repaint
    -- builds no row and binds every category's row once (the migration guide's step 7)
    local pool = Bm.NS.Helpers.__panelFor("bar").tcOrder.list
    local st0 = pool:Stats()
    ME.renderTab(Bm, L["Order"])
    local st1 = pool:Stats()
    assert(st1.built == st0.built and st1.binds - st0.binds == st1.count and st1.count > 0,
        ("the Order tab's repaint built %d rows and bound %d of %d"):format(st1.built - st0.built,
            st1.binds - st0.binds, st1.count))
    B:transition("settingsItemsTab", function() ME.renderTab(Bm, L["Items"]) end,
        spec("settingsItemsTab", { iters = 10, counters = k }))
    AceGUI.Create = create
end

-- ── stepped: the Have mats pass, a slice a frame on a deterministic clock ───────────────
-- Split out of the returned function to keep its CCN at or under 15 (automated-tests-§3).
local function haveMatsBudget(T, ctx, Core, HELD, B, spec, instrument)
    local ids = {}
    for i = 0, 199 do ids[#ids + 1] = 990100 + i end
    local slots = ctx.heldSlots()
    local c = Core.new(T, { recipes = ctx.passRecipes(), mock = function(m)
        ctx.professions(m, ids)
        ctx.bagFake(m, slots)
    end })
    local NS, m = c.NS, c.m
    for i = 1, HELD do c.bags[990599 + i] = slots[i][2] end
    for _, id in ipairs(ids) do c.learn(id) end
    local tick = 0
    m.debugprofilestop = function() tick = tick + 0.1 return tick end
    local k = instrument(m)
    local RL = NS.RecipeList
    B:stepped("haveMatsPass", function()
        m.__fireTimers()
        return RL.Count() ~= nil
    end, spec("haveMatsPass", { counters = k, start = function()
        RL:SetFilter(false)
        RL:SetFilter(true)
    end }))
    assert(RL.Count() ~= nil, "the pass ran to its end")
    RL:SetFilter(false)
    c.fake.restore()
end

-- ── the mats bar header's Character | Account switch over 200 held items ────────────────
-- The transition a click makes: bar.account written, the panel told, and the grid rebuilt on the other
-- side's counts (MH.Pick). Every bag item is also with an alt, so the account side draws 200 totals.
local function accountSwitchBudget(T, ctx, HELD, B, spec, instrument)
    local slots = ctx.heldSlots()
    local withAlt = {}
    for i = 1, HELD do withAlt[990599 + i] = { bags = 3 } end
    local NS, _, m = T.enableAddon({ mock = function(mm)
        ctx.bagFake(mm, slots)
        mm.LootHistory = { API = { v1 = {
            Version = function() return 1 end,
            IsAvailable = function() return true end,
            ItemCount = function() return 0, {} end,
            Holders = function() return { "Alt", "Me" } end,
            HolderInfo = function(h) return { name = h, isCurrent = h == "Me", isWarband = false } end,
            Holdings = function(h) return { items = h == "Alt" and withAlt or {}, meta = {} } end,
            RegisterCallback = function() return true end,
            UnregisterCallback = function() end,
        } } }
    end })
    ctx.categorize(NS)
    m.__fireEvent("BAG_UPDATE_DELAYED")
    m.__fireTimers()
    NS.SetByPath("bar.layout", "grid")
    local MH = NS.MatsBarHeader
    assert(#NS.MatsBar.Slots() == HELD, "the grid shows every held item")
    assert(MH.State() == "account" and select(2, MH.State()), "the account side is lit")
    local n, k = 0, instrument(m)
    B:transition("barAccountSwitch200", function()
        n = n + 1
        assert(MH.Pick(n % 2 == 1 and "character" or "account"), "the pick wrote")
    end, spec("barAccountSwitch200", { iters = 10, counters = k }))
end

return function(ctx)
    local T, Core, FDBK, PB = ctx.T, ctx.Core, ctx.FDBK, ctx.PB
    local HELD = ctx.HELD
    local B = PB.new()
    -- tests/shopping_env.lua and tests/matsbar_env.lua read the suite's T from _G at load
    _G.TC_TEST = _G.TC_TEST or T

    local function spec(name, extra)
        local s = extra or {}
        s.ceilings = CEIL[name]
        return s
    end

    -- Count frames and client calls on an instance's mock (after every fake that replaces a client
    -- table is in, so the counting wraps the live one). Answers the counters a check samples.
    local function instrument(m, fdb)
        local made = 0
        local create = m.CreateFrame
        m.CreateFrame = function(...) made = made + 1 return create(...) end
        local api = PB.countCalls(m)
        local k = { api = api.count, frames = function() return made end }
        if fdb then k.fdbLoads = function() return fdb.loads + fdb.fullLoads end end
        return k
    end

    -- ── fixtures ────────────────────────────────────────────────────────────────────────────
    -- A chain five recipes deep (spells 990900..990904, each making 990850+i from two of the next
    -- level's item and one held mat), and 150 recipes (spells 990100..990249) that each use the hub
    -- mat 990600: the Used in tab's and the mat view's worst case in the audit.
    local ROOT, HUB, CRAFTED = 990900, 990600, 990851
    local function treeRecipes()
        local out = {}
        for i = 0, 4 do
            out[990900 + i] = { skillLine = 186, made = 990850 + i, madeMin = 1, madeMax = 1, name = "Chain " .. i,
                reagents = { [990850 + i + 1] = 2, [990600 + i] = 1 } }
        end
        for i = 0, 149 do
            out[990100 + i] = { skillLine = 186, min = 1, yellow = 10, gray = 20, made = 990800 + (i % 50),
                madeMin = 1, madeMax = 1, name = "Hub User " .. i,
                reagents = { [HUB] = 2, [990601 + (i % 50)] = 1 } }
        end
        return out
    end
    local function learnAll(c)
        for i = 0, 4 do c.learn(990900 + i) end
        for i = 0, 149 do c.learn(990100 + i) end
    end
    local function holdAll(c)
        for i = 1, HELD do c.bags[990599 + i] = 1 + (i % 20) end
    end

    -- ── the Recipe tree ─────────────────────────────────────────────────────────────────────
    do
        local Env = dofile("tests/tree_env.lua")
        local c = Env.setup(T, { recipes = treeRecipes(), full = "present" })
        c.fdb.restore()
        c.fdb = FDBK.install(c.m, { preset = "present", client = "forever", full = "present",
            data = ctx.vendorData() })
        ctx.mapFake(c.m)
        learnAll(c)
        holdAll(c)
        -- after the loading screen, before the first open: the idle slot warms the recipe index and
        -- the scheduler's idle load brings in the base (PL-R-TradeCraft SCHED, STEP + IDLE), so the
        -- first open asks only for Full
        c.m.__fireEvent("PLAYER_ENTERING_WORLD")
        for _ = 1, 3 do c.m.__now = c.m.__now + 0.05; c.m.__fireTimers() end
        -- the warm's stepped build (LibKa0s#158) takes frames of its own
        for _ = 1, 20 do
            if c.NS.Tooltip.Indexed() then break end
            c.m.__now = c.m.__now + 0.05; c.m.__fireTimers()
        end
        assert(c.fdb.loads == 1 and c.NS.Tooltip.Indexed(), "the idle work ran before the first open")
        local NS = c.NS
        local RT, Card = NS.RecipeTree, NS.TreeCard
        local k = instrument(c.m, c.fdb)
        local function rows() return #RT.View():Rows() end

        B:open("treeFirstOpen", function() RT.ShowRecipe(ROOT); return rows() end,
            spec("treeFirstOpen", { counters = k }))
        -- the open only asked (PL-R-TradeCraft SCHED): the scheduler loads the base, then Full, on
        -- frames of their own, and FDB_LOADED redraws the tree a frame after each
        for _ = 1, 4 do c.m.__now = c.m.__now + 0.05; c.m.__fireTimers() end
        assert(c.fdb.loads == 1 and c.fdb.fullLoads == 1, "the scheduler loaded the base and Full after the open")
        local view = RT.View()
        assert(Env.rowFor(view, HUB) and Env.rowFor(view, CRAFTED), "the tree lists the hub and the crafted reagent")
        B:repaint("treeRepaint", function() RT.Refresh(); return rows() end,
            spec("treeRepaint", { iters = 10, counters = k }))
        B:frame("treeHide", function() RT.Hide() end, spec("treeHide", { iters = 10, counters = k,
            setup = function() if not RT.IsShown() then RT.Show() end end }))
        B:frame("treeReopen", function() RT.Show(); return rows() end, spec("treeReopen", { iters = 10,
            counters = k, setup = function() if RT.IsShown() then RT.Hide() end end }))
        if not RT.IsShown() then RT.Show() end

        local n = 0
        B:transition("treeSelect", function()
            n = n + 1
            local row = n % 2 == 1 and Env.rowFor(view, HUB) or view:Rows()[1]
            row.select:__fire("OnClick")
        end, spec("treeSelect", { iters = 10, counters = k }))

        local function cardRows() return #NS.TreeCardList.Rows(view.cardList) end
        B:transition("treeUsedInTab", function() Card.SetTab(view, "usedIn"); return cardRows() end,
            spec("treeUsedInTab", { iters = 10, counters = k, setup = function()
                Card.SetTab(view, "sources")
                view:Rows()[1].select:__fire("OnClick")
                Env.rowFor(view, HUB).select:__fire("OnClick")   -- a fresh select drops the card's cache
            end }))
        B:transition("treeSourcesTab", function() Card.SetTab(view, "sources"); return cardRows() end,
            spec("treeSourcesTab", { iters = 10, counters = k,
                setup = function() Card.SetTab(view, "usedIn") end }))

        B:transition("treeNodeFold", function()
            view:Toggle(Env.rowFor(view, CRAFTED).node.key)
            return rows()
        end, spec("treeNodeFold", { iters = 10, counters = k }))
        n = 0
        B:transition("treeQty", function()
            n = n + 1
            view:SetQty(n % 2 == 1 and 5 or 1)
            return rows()
        end, spec("treeQty", { iters = 10, counters = k }))
        view:SetQty(1)

        B:transition("treeDetailsFold", function() RT.Fold() end, spec("treeDetailsFold", { iters = 10, counters = k }))
        RT.Fold(false)
        B:transition("treeFloat", function() RT.Float() end, spec("treeFloat", { iters = 10, counters = k,
            setup = function() RT.Dock() end }))
        B:transition("treeDock", function() RT.Dock() end, spec("treeDock", { iters = 10, counters = k,
            setup = function() RT.Float() end }))
        RT.Float()
        B:transition("treeMinimize", function() RT.Minimize() end, spec("treeMinimize", { iters = 10, counters = k }))
        RT.Minimize(false)
        RT.Dock()

        B:transition("treeMatView", function() RT.ShowUsedIn(HUB); return rows() end,
            spec("treeMatView", { iters = 10, counters = k, setup = function() RT.ShowRecipe(ROOT) end }))
        RT.ShowRecipe(ROOT)
        B:frame("treeBagRebuild", function() c.bump(); return rows() end,
            spec("treeBagRebuild", { iters = 10, counters = k }))
        c.done()
    end

    -- ── the shopping list ───────────────────────────────────────────────────────────────────
    do
        local SE = dofile("tests/shopping_env.lua")
        local F = FDBK.IDS
        -- The first add, before ForeverDB is loaded: since PL-R-TradeCraft SCHED it only asks and
        -- queues (no load in its frame); the base loads on the next frame and the add lands on the
        -- one after. Its own instance, so the window's first open below is still a first open.
        do
            local a = SE.setup({ load = false, items = { { id = F.ore } } })
            local ka = instrument(a.m, a.fdb)
            B:frame("shopAddFirst", function() a.NS.Shopping:Add(SE.KIT, 2) end, spec("shopAddFirst", { counters = ka }))
            a.m.__fireTimers()
            a.m.__fireTimers()
            assert(a.fdb.loads == 1 and #a.NS.Shopping:List() > 0, "the queued add landed after the scheduler's load")
            a.done()
        end
        -- The window, with ForeverDB loaded as the scheduler's idle load leaves it.
        local c = SE.setup({ items = { { id = F.ore }, { id = F.blade, price = 500 } } })
        local NS, SW = c.NS, c.NS.ShoppingWindow
        local k = instrument(c.m, c.fdb)
        NS.Shopping:Add(SE.KIT, 2)
        NS.Shopping:Add(SE.BLADE_KIT, 3)
        NS.Shopping:Add(SE.CRATE, 4)
        local function rows() return #SW.Rows() end
        B:open("shopFirstOpen", function() c.M.open(); return rows() end, spec("shopFirstOpen", { counters = k }))
        assert(SW.IsShown(), "the shopping list opens at the vendor")
        B:repaint("shopRepaint", function() SW.Refresh(); return rows() end,
            spec("shopRepaint", { iters = 10, counters = k }))
        B:frame("shopReopen", function() SW.Show(); return rows() end, spec("shopReopen", { iters = 10,
            counters = k, setup = function() SW.Hide() end }))
        c.done()
    end

    -- ── the tracker ─────────────────────────────────────────────────────────────────────────
    -- 11 recipes tracked (the audit's count): the chain's root and ten hub users. The same instance
    -- then serves the reports, since it carries the most saved state.
    do
        local c = Core.new(T, { recipes = treeRecipes() })
        local NS, TR = c.NS, c.NS.Tracker
        learnAll(c)
        holdAll(c)
        c.m.__fireEvent("PLAYER_ENTERING_WORLD")   -- the idle slot warms the recipe index first
        c.m.__fireTimers()
        c.m.__fireTimers()
        local k = instrument(c.m)
        local function rows() return #TR.Rows() end
        B:open("trackerFirstOpen", function() TR:Add(ROOT, 2); return rows() end,
            spec("trackerFirstOpen", { counters = k }))
        for i = 0, 8 do TR:Add(990100 + i, 1 + (i % 3)) end
        B:frame("trackerAdd", function() TR:Add(990109, 2); return rows() end, spec("trackerAdd", { iters = 10,
            counters = k, setup = function() TR:Remove(990109) end }))
        assert(#TR:List() == 11, "eleven recipes tracked")
        B:frame("trackerRecheck11", function() c.bump(); return rows() end,
            spec("trackerRecheck11", { iters = 10, counters = k }))
        B:repaint("trackerRepaint", function() TR.Refresh(); return rows() end,
            spec("trackerRepaint", { iters = 10, counters = k }))
        local function firstBand()
            for _, line in ipairs(TR.Rows()) do
                local info = TR.Info(line)
                if info and info.kind == "header" then return line end
            end
        end
        B:transition("trackerBandFold", function() firstBand():__fire("OnClick", "LeftButton"); return rows() end,
            spec("trackerBandFold", { iters = 10, counters = k }))

        -- The reports: their line counts, from the verbs' own answers.
        local lines = 0
        local kr = { api = k.api, frames = k.frames, lines = function() return lines end }
        B:frame("reportDiagnostics", function() lines = lines + (NS.DebugLog:RunDiagnostics() or 0) end,
            spec("reportDiagnostics", { counters = kr }))
        B:frame("reportProbe", function() lines = lines + (NS.Probe.Run() or 0) end,
            spec("reportProbe", { counters = kr }))
        c.fake.restore()
    end

    -- ── the profession window chooser and test mode's start ─────────────────────────────────
    do
        local NS, _, m = T.enableAddon()
        local k = instrument(m)
        B:open("chooserFirstOpen", function() NS.ProfessionChooser.Show() end, spec("chooserFirstOpen", { counters = k }))
        NS.ProfessionChooser.Hide(true)
    end
    do
        local NS, _, m = T.enableAddon()
        local k = instrument(m)
        B:frame("testModeStart", function() NS.ToggleTestMode() end, spec("testModeStart", { counters = k }))
        assert(NS.IsTestMode(), "test mode is on")
        NS.ToggleTestMode()
    end

    -- ── the mats bar: the grid's full relayout, the flyout ──────────────────────────────────
    do
        local slots = ctx.heldSlots()
        local NS, _, m = T.enableAddon({ mock = function(mm) ctx.bagFake(mm, slots) end })
        ctx.categorize(NS)
        m.__fireEvent("BAG_UPDATE_DELAYED")
        m.__fireTimers()
        local k = instrument(m)
        local BL = NS.MatsBarBar
        local function slotsShown() return #BL.FlyoutSlots() end
        local n = 0
        local function enter()
            n = n + 1
            local icons = NS.MatsBar.Icons()
            icons[1 + (n % 2)]:__fire("OnEnter")
            return slotsShown()
        end
        B:open("flyoutFirstOpen", enter, spec("flyoutFirstOpen", { counters = k }))
        assert(BL.Flyout() and BL.Flyout():IsShown(), "hover opens the flyout")
        B:transition("flyoutReopen", enter, spec("flyoutReopen", { iters = 10, counters = k,
            setup = function() BL.Close() end }))
        BL.Close()
        NS.SetByPath("bar.layout", "grid")
        B:repaint("barRelayout200", function() NS.MatsBar.Refresh() end,
            spec("barRelayout200", { iters = 10, counters = k }))
    end

    settingsTabBudgets(B, spec, instrument)

    haveMatsBudget(T, ctx, Core, HELD, B, spec, instrument)

    -- ── the recipe index: the one-call build (a lookup's sync fallback, out of combat) and, since
    -- LibKa0s#158 (IR-R-TradeCraft), the tooltip's idle warm, stepped (Recipes 3's IndexStep, each step
    -- within the 5 ms step budget) ─────────────────────────────────────────────────────────────────
    do
        local c = Core.new(T)
        c.fake.restore()
        local R = c.NS.Recipes
        local data = rawget(R, "__data")
        local builder = type(data) == "table" and data.rows
        local k = instrument(c.m)
        B:frame("recipeIndexWarm", function()
            rawset(R, "__built", nil)
            data.rows = builder
            return R.Count()
        end, spec("recipeIndexWarm", { counters = k }))
        -- the library's step clock is the client's debugprofilestop: here the wall clock, so a step
        -- yields at its budget as it does in the client (the mock's own answers no time passing)
        local realClock = c.m.debugprofilestop
        c.m.debugprofilestop = function() return os.clock() * 1000 end
        B:stepped("recipeIndexSteps", function(budget)
            return (R.IndexStep(budget))
        end, spec("recipeIndexSteps", { counters = k, start = function()
            rawset(R, "__built", nil)
            rawset(R, "__job", nil)
            data.rows = builder
        end }))
        c.m.debugprofilestop = realClock
        assert(R.IndexReady(), "the stepped build ran to its end")
    end

    accountSwitchBudget(T, ctx, HELD, B, spec, instrument)   -- last, so no earlier check's bytes move

    return B:finish(true)
end
