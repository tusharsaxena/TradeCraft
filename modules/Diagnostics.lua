local addonName, NS = ...
-- modules/Diagnostics.lua — this addon's sections of `/tc diagnostics` (debug-logging-§14). The
-- library writes the markers, the identity header, a pcall per section and the cap.
NS.Diagnostics = NS.Diagnostics or {}

local TAG = "Diag"

-- Read state, never act: no hold, no event, no timer, no reconcile, no hook. `out:add` formats %s
-- only, so raw values.
local function identity(out)
    local db, LC = NS.db, NS.Lifecycle
    out:add(TAG, "schema stored=%s code=%s", db.global.schemaVersion, NS.SCHEMA_VERSION)
    out:add(TAG, "profile=%s", db:GetCurrentProfile())
    out:add(TAG, "enabled=%s stoodDown=%s", NS.GetSetting("enabled"), NS.IsStoodDown())
    out:joined(TAG, "holds", LC:Holds())
end

local function settings(out)
    -- get(row) is handed the row: read its path.
    out:nonDefaults(NS.Schema, function(row) return NS.GetSetting(row.path) end,
        function(row) return row.default end, nil, { always = { "enabled", "skin.source", "skin.skin" } })
end

local function state(out)
    if NS.IsStoodDown() then out:add(TAG, "stood down: runtime state released") return end
    local RT = NS.RecipeTree
    out:add(TAG, "tree shown=%s placement=%s item=%s recipe=%s following=%s", RT.IsShown(), RT.Placement(),
        RT.ShownItem(), RT.Current(), RT.IsFollowing())
    out:add(TAG, "tree attached=%s offset=%s open=%s locked=%s loadPending=%s", RT.IsAttached(), RT.Offset(),
        NS.GetSetting("tree.open"), NS.GetSetting("tree.locked"), NS.TreeView.LoadPending())
    out:add(TAG, "bar shown=%s wanted=%s locked=%s testMode=%s layout=%s categories=%d buttons=%d slots=%d",
        NS.MatsBar.IsShown(), NS.MatsBar.Wanted(), NS.GetSetting("locked"), NS.IsTestMode(),
        NS.GetSetting("bar.layout"), NS.MatsBar.CategoryCount(), #NS.MatsBar.Icons(), #NS.MatsBar.Slots())
    local wanted, why = NS.MatsBar.Wanted()
    if not wanted then out:add(TAG, "bar hidden: %s", why) end
    -- the stored count, never SH:List (which reconciles and can drop an entry)
    out:add(TAG, "shopping stored=%d window=%s rows=%d", NS.Shopping:StoredCount(), NS.ShoppingWindow.IsShown(),
        #NS.ShoppingWindow.Rows())
    out:add(TAG, "tracker recipes=%d shown=%s lines=%d", #NS.Tracker:List(), NS.Tracker.IsShown(), #NS.Tracker.Rows())
    local hidden = NS.Tracker.HiddenWhy()
    if hidden then out:add(TAG, "tracker hidden: %s", hidden) end
end

local function skin(out)
    local lib = LibStub and LibStub("LibKa0s-Skin-1.0", true)
    out:add(TAG, "skin engine=%s", lib and lib.MINOR or "absent")
    if not lib then return end
    local source, key = NS.SkinChoice()
    local appliedSource, appliedKey = lib:GetChoice(addonName)
    out:add(TAG, "stored=%s:%s applied=%s:%s", source, key, appliedSource, appliedKey)
end

local function rejected(out)
    out:list(TAG, "rejected events", NS.rejectedEvents or {})
end

-- A read that never raises: its answer, "unreadable" on an error, "unavailable" with no function.
local function read(fn, ...)
    if type(fn) ~= "function" then return "unavailable" end
    local ok, v = pcall(fn, ...)
    if not ok then return "unreadable" end
    return v
end

-- The data TradeCraft reads: ForeverDB's state and ForeverDB_Full's (the library's FullStatus), the
-- Full policy, and the recipe table (its build, and its size once the tooltip has warmed it). Never a
-- load: Available() is the call that loads ForeverDB (some 12 MB), so the report reads IsLoaded and
-- Status alone (clients-§11); and the recipe index is built by its first lookup, so the count is
-- read only once the tooltip's warm (or a fill) is known to have built it. The library keeps its own
-- built state private, and the badges, the tree and the recipe list also build it through their
-- first lookup, so the line says what it knows: `tooltipWarm`, and `count=unknown` until then (the
-- index may well be built by then; the report just does not build it to find out).
local function data(out)
    local FDB = NS.ForeverDB
    local status = read(FDB.Status)
    status = type(status) == "table" and status or {}
    out:add(TAG, "foreverDB: present=%s loaded=%s", status.present, read(FDB.IsLoaded))
    out:add(TAG, "foreverDB: full=%s fullDB=%s", read(FDB.FullStatus), NS.GetSetting("tree.fullDB"))
    -- LibKa0s#155: a failed Full load is not offered again this session; say so, and why
    local okF, failed, reason = pcall(NS.Classify.FullFailed, NS.Classify)
    if okF and failed then
        out:add(TAG, "foreverDB: ForeverDB_Full failed to load this session (%s); the Recipe tree will not ask again",
            tostring(reason))
    end
    local recipes = LibStub and LibStub("LibKa0s-Recipes-1.0", true)
    local warm = NS.Tooltip.Indexed()
    out:add(TAG, "recipes: library=%s build=%s tooltipWarm=%s count=%s", recipes and "LibKa0s-Recipes-1.0" or "absent",
        read(NS.Recipes.Build), warm, warm and read(NS.Recipes.Count) or "unknown")
end

-- How many entries a two-level table holds (the known cache: skill line -> spell -> true).
local function count2(t)
    local n = 0
    for _, inner in pairs(type(t) == "table" and t or {}) do
        for _ in pairs(type(inner) == "table" and inner or {}) do n = n + 1 end
    end
    return n
end

-- The stored lists themselves, a line each, cut at the library's per-list cap (40): the shopping
-- entries as stored (never SH:List, which reconciles), the tracked recipes and the learned recipes per
-- profession.
local function lists(out, ch)
    local shopping, tracked, known = {}, {}, {}
    for i, e in ipairs(type(ch.shopping) == "table" and ch.shopping or {}) do
        shopping[i] = ("%s need %s left %s in bags %s"):format(tostring(e.itemID), tostring(e.need), tostring(e.n),
            tostring(read(NS.Counts.Have, NS.Counts, e.itemID)))
    end
    for i, e in ipairs(type(ch.tracked) == "table" and ch.tracked or {}) do
        tracked[i] = ("%s x%s%s"):format(tostring(e.recipeID), tostring(e.qty), e.done and " (craftable)" or "")
    end
    for line, set in pairs(type(ch.known) == "table" and ch.known or {}) do
        known[#known + 1] = ("%s=%d"):format(tostring(line), count2({ set }))
    end
    table.sort(known)
    out:list(TAG, "shopping:", shopping)
    out:list(TAG, "tracked:", tracked)
    out:list(TAG, "known:", known)
end

-- The caches and stored lists, by size: the learned recipes (per character), the tooltip's memo, the
-- shopping list and the tracked recipes. Stored data reads as normal while stood down.
local function caches(out)
    local ch = NS.db.char
    ch = type(ch) == "table" and ch or {}
    local lines = 0
    for _ in pairs(type(ch.known) == "table" and ch.known or {}) do lines = lines + 1 end
    out:add(TAG, "caches: known=%s lines=%s tooltip memo=%s shopping=%s tracked=%s", count2(ch.known), lines,
        NS.Tooltip.MemoSize(), #(type(ch.shopping) == "table" and ch.shopping or {}),
        #(type(ch.tracked) == "table" and ch.tracked or {}))
    lists(out, ch)
end

-- The addons TradeCraft sits beside or reads (the design's §8 "coexisting addons detected"): the
-- waypoint and auction addons, the ForeverDB data addons, the profession addons that draw on the
-- same window, and the UI suites whose skins it can follow. Loaded state only; nothing is loaded.
local COEXISTING = { "TomTom", "Auctionator", "ForeverDB", "ForeverDB_Full", "SkillUpForever", "ItemTree",
                     "TradeSkillMaster", "Skillet", "EllesmereUI", "ElvUI", "LootHistory", "Syndicator" }

local function coexisting(out)
    local parts = {}
    for i, name in ipairs(COEXISTING) do parts[i] = name .. "=" .. tostring(NS.Compat.AddOnLoaded(name)) end
    out:add(TAG, "coexisting: %s", table.concat(parts, " "))
end

-- The launcher, the recipe list's hook (the plan's M3), the reagent badges' hook (M4), the tooltip's
-- hook and the waypoint arrow (M7) and the probe's presence facts, each by presence alone.
local function integrations(out)
    local Lc = NS.Launcher
    out:add(TAG, "launcher: registered=%s shown=%s", Lc and read(Lc.IsRegistered, Lc), Lc and read(Lc.IsShown, Lc))
    local RL = NS.RecipeList
    out:add(TAG, "recipe list: attached=%s filter=%s passCount=%s", read(RL.IsAttached, RL),
        read(RL.IsFilterOn, RL), tostring(RL.Count()))
    local PC = NS.ProfessionChoice
    out:add(TAG, "rows drawn by %s, choice %s", read(PC.RowMode), read(PC.Owner))
    local RB = NS.ReagentBadges
    out:add(TAG, "reagent badges: attached=%s recipe=%s loadPending=%s", read(RB.IsAttached, RB),
        tostring(RB.Current()), tostring(RB.LoadPending()))
    local arrow = NS.Waypoint:Arrow()
    out:add(TAG, "tooltip hook=%s waypoint library=%s target=%s", NS.Tooltip.Mode(), NS.Waypoint.available,
        arrow and arrow:Target() ~= nil or false)
    -- CurrentSource, never H:Source / H:Active (which can hook a source and arm a bump)
    local H = NS.Holdings
    local source = H:CurrentSource()
    out:add(TAG, "holdings: source=%s active=%s generation=%s", tostring(source),
        tostring(NS.GetSetting("list.elsewhere") ~= false and source ~= nil), tostring(H:Generation()))
    -- the client functions TradeCraft can use, the missing ones named: /tc probe lists every one
    local missing = {}
    for _, fact in ipairs(NS.Probe.PATHS) do
        if NS.Compat.PathType(fact[2]) == "missing" then missing[#missing + 1] = fact[1] end
    end
    out:list(TAG, ("probe: %d checked, missing:"):format(#NS.Probe.PATHS), missing)
end

--- The sections, in report order (read at RUN time by core/DebugLogSetup.lua's descriptor).
function NS.Diagnostics.Sections()
    return {
        { "identity", identity },
        { "settings", settings },
        { "state", state },
        { "data", data },
        { "caches", caches },
        { "integrations", integrations },
        { "coexisting", coexisting },
        { "skin", skin },
        -- each timed open's count, first, last and largest ms (DebugLog 26; PL-R-TradeCraft MEASURE)
        { "timing", function(out)
            local fn = NS.DebugLog.TimingSection
            if type(fn) == "function" then return fn(out) end
        end },
        { "rejected", rejected },
    }
end
